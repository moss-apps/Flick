//! Read-only DSDIFF (DFF) container probing.
//!
//! `dff-meta` is still used for ordinary DSD DFF files. This parser exists so
//! Flick can identify and describe DST-compressed DFF files, which `dff-meta`
//! deliberately rejects, without relying on the order of chunks in the file.

use std::fs::File;
use std::io::{Read, Seek, SeekFrom};
use std::path::Path;

use anyhow::{bail, Context, Result};

/// Flick's playback path can only route up to six DSD channels.
pub const MAX_DFF_CHANNELS: u16 = 6;
/// A generous upper bound for one DST frame's worth of bytes per channel.
pub const MAX_DST_FRAME_LENGTH: u32 = 196_608;
/// Bound the lazy seek index and reject hostile frame counts.
pub const MAX_DST_FRAMES: u32 = 4_000_000;

const FRM8_HEADER_SIZE: u64 = 16;
const CHUNK_HEADER_SIZE: u64 = 12;
const FORM_TYPE: &[u8; 4] = b"DSD ";

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct DstContainerInfo {
    pub frame_rate: u16,
    pub num_frames: u32,
    pub frame_length: u32,
    /// File offset of the first `DSTF` chunk header.
    pub first_frame_offset: u64,
    /// End of the top-level `DST ` chunk body.
    pub dst_chunk_end: u64,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DsdiffAudio {
    Dsd { data_offset: u64, data_len: u64 },
    Dst(DstContainerInfo),
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct DsdiffInfo {
    pub sample_rate: u32,
    pub channels: u16,
    pub total_samples: u64,
    pub file_len: u64,
    pub audio: DsdiffAudio,
}

impl DsdiffInfo {
    pub fn duration_secs(&self) -> f64 {
        self.total_samples as f64 / self.sample_rate as f64
    }

    pub fn is_dst(&self) -> bool {
        matches!(self.audio, DsdiffAudio::Dst(_))
    }
}

/// Open and parse a DSDIFF file, returning the same handle to the caller.
///
/// Playback uses this so the container is parsed once and the decoder can
/// continue reading the audio payload from the already-open file.
pub fn open_and_parse(path: &Path) -> Result<(File, DsdiffInfo)> {
    let mut file =
        File::open(path).with_context(|| format!("opening DFF container {}", path.display()))?;
    let file_len = file
        .metadata()
        .with_context(|| format!("reading DFF file size {}", path.display()))?
        .len();
    let info = parse(&mut file, file_len)?;
    Ok((file, info))
}

/// Probe a DSDIFF file without reading its audio payload.
pub fn probe(path: &Path) -> Result<DsdiffInfo> {
    open_and_parse(path).map(|(_, info)| info)
}

/// Parse a DSDIFF container that is already open.
///
/// The parser intentionally tolerates chunk order and over-declared FRM8
/// sizes, both of which occur in SACD extraction tools.
pub fn parse(file: &mut File, file_len: u64) -> Result<DsdiffInfo> {
    if file_len < FRM8_HEADER_SIZE {
        bail!("DFF file is too small to contain an FRM8 header");
    }

    let mut header = [0u8; FRM8_HEADER_SIZE as usize];
    read_exact_at(file, 0, &mut header)?;
    if &header[0..4] != b"FRM8" {
        bail!("DFF file does not start with an FRM8 chunk");
    }
    if &header[12..16] != FORM_TYPE {
        bail!("DFF form type is not 'DSD '");
    }

    let form_size = be_u64(&header[4..12]);
    if form_size == 0 {
        bail!("DFF FRM8 chunk has an empty form size");
    }
    let declared_end = CHUNK_HEADER_SIZE
        .checked_add(form_size)
        .context("DFF FRM8 size overflows")?;
    // sacd_extract has been observed to over-declare the form size by a small
    // amount. Never walk past the physical end of the file.
    let form_end = declared_end.min(file_len);

    let mut sample_rate = None;
    let mut channels = None;
    let mut raw_dsd = None;
    let mut dst_chunk = None;
    let mut compression = None;

    let mut pos = FRM8_HEADER_SIZE;
    while pos
        .checked_add(CHUNK_HEADER_SIZE)
        .map_or(false, |end| end <= form_end)
    {
        let chunk_header = read_chunk_header(file, pos)?;
        let body_offset = pos + CHUNK_HEADER_SIZE;
        let body_end = body_offset
            .checked_add(chunk_header.size)
            .context("DFF chunk size overflows")?;
        if body_end > form_end {
            bail!(
                "DFF chunk {} at offset {} extends past the container end \
                 (chunk end {}, container end {}, file length {})",
                chunk_header.id_string(),
                pos,
                body_end,
                form_end,
                file_len
            );
        }

        match &chunk_header.id {
            b"PROP" => {
                parse_prop(
                    file,
                    body_offset,
                    chunk_header.size,
                    &mut sample_rate,
                    &mut channels,
                    &mut compression,
                )?;
            }
            b"DSD " => {
                if raw_dsd.is_some() {
                    bail!("DFF file contains more than one DSD audio chunk");
                }
                raw_dsd = Some((body_offset, chunk_header.size));
            }
            b"DST " => {
                if dst_chunk.is_some() {
                    bail!("DFF file contains more than one DST audio chunk");
                }
                dst_chunk = Some(parse_dst_chunk(file, body_offset, chunk_header.size)?);
            }
            _ => {
                // FVER, ID3, DIIN, COMT, DSTI and unknown chunks are not
                // needed for container admission. ID3 is read separately by
                // the scanner's tolerant tag walker.
            }
        }

        pos = body_end
            .checked_add(chunk_header.size & 1)
            .context("DFF chunk padding overflows")?;
    }

    let sample_rate = sample_rate.context("DFF file is missing the FS sample-rate chunk")?;
    let channels = channels.context("DFF file is missing the CHNL channel chunk")?;
    if sample_rate == 0 {
        bail!("DFF sample rate is zero");
    }
    if channels == 0 || channels > MAX_DFF_CHANNELS {
        bail!(
            "DFF channel count {} is not supported (maximum {})",
            channels,
            MAX_DFF_CHANNELS
        );
    }

    let audio = match (raw_dsd, dst_chunk) {
        (Some(_), Some(_)) => {
            bail!("DFF file contains both DSD and DST audio chunks");
        }
        (Some((data_offset, data_len)), None) => {
            if compression.is_some_and(|kind| kind != *b"DSD ") {
                bail!("DFF file declares non-DSD compression but has a DSD audio chunk");
            }
            DsdiffAudio::Dsd {
                data_offset,
                data_len,
            }
        }
        (None, Some(mut dst)) => {
            if compression.is_some_and(|kind| kind != *b"DST ") {
                bail!("DFF file declares non-DST compression but has a DST audio chunk");
            }
            let frame_length = (sample_rate as u64) / (dst.frame_rate as u64 * 8);
            if (sample_rate as u64) % (dst.frame_rate as u64 * 8) != 0 {
                bail!(
                    "DFF DST sample rate {} is not an integer multiple of frame rate {}",
                    sample_rate,
                    dst.frame_rate
                );
            }
            if frame_length == 0 || frame_length > MAX_DST_FRAME_LENGTH as u64 {
                bail!(
                    "DFF DST frame length {} bytes per channel is outside the supported range",
                    frame_length
                );
            }
            dst.frame_length = frame_length as u32;
            DsdiffAudio::Dst(dst)
        }
        (None, None) => bail!("DFF file contains no DSD or DST audio chunk"),
    };

    let total_samples = match audio {
        DsdiffAudio::Dsd { data_len, .. } => {
            let channels = channels as u64;
            if data_len % channels != 0 {
                bail!(
                    "DFF DSD audio length {} is not a multiple of {} channels",
                    data_len,
                    channels
                );
            }
            let bytes_per_channel = data_len / channels;
            let total = bytes_per_channel
                .checked_mul(8)
                .context("DFF sample count overflows")?;
            if total == 0 {
                bail!("DFF DSD audio chunk is empty");
            }
            total
        }
        DsdiffAudio::Dst(dst) => {
            if dst.num_frames == 0 {
                bail!("DFF DST frame count is zero");
            }
            if dst.num_frames > MAX_DST_FRAMES {
                bail!(
                    "DFF DST frame count {} exceeds the supported limit",
                    dst.num_frames
                );
            }
            if dst.frame_length == 0 || dst.frame_length > MAX_DST_FRAME_LENGTH {
                bail!(
                    "DFF DST frame length {} is outside the supported range",
                    dst.frame_length
                );
            }
            (dst.num_frames as u64)
                .checked_mul(dst.frame_length as u64)
                .and_then(|bytes| bytes.checked_mul(8))
                .context("DFF DST sample count overflows")?
        }
    };

    Ok(DsdiffInfo {
        sample_rate,
        channels,
        total_samples,
        file_len,
        audio,
    })
}

fn parse_prop(
    file: &mut File,
    body_offset: u64,
    size: u64,
    sample_rate: &mut Option<u32>,
    channels: &mut Option<u16>,
    compression: &mut Option<[u8; 4]>,
) -> Result<()> {
    if size < 4 {
        bail!("DFF PROP chunk is too small");
    }
    let mut prop_type = [0u8; 4];
    read_exact_at(file, body_offset, &mut prop_type)?;
    if &prop_type != b"SND " {
        bail!("DFF PROP chunk is not an SND property chunk");
    }

    let mut pos = body_offset + 4;
    let prop_end = body_offset + size;
    while pos
        .checked_add(CHUNK_HEADER_SIZE)
        .map_or(false, |end| end <= prop_end)
    {
        let chunk_header = read_chunk_header(file, pos)?;
        let body_offset = pos + CHUNK_HEADER_SIZE;
        let body_end = body_offset
            .checked_add(chunk_header.size)
            .context("DFF property chunk size overflows")?;
        if body_end > prop_end {
            bail!(
                "DFF property chunk {} at offset {} extends past the PROP chunk end",
                chunk_header.id_string(),
                pos
            );
        }

        match &chunk_header.id {
            b"FS  " => {
                if chunk_header.size < 4 {
                    bail!("DFF FS chunk is too small");
                }
                let mut buf = [0u8; 4];
                read_exact_at(file, body_offset, &mut buf)?;
                let rate = u32::from_be_bytes(buf);
                *sample_rate = Some(rate);
            }
            b"CHNL" => {
                if chunk_header.size < 2 {
                    bail!("DFF CHNL chunk is too small");
                }
                let mut buf = [0u8; 2];
                read_exact_at(file, body_offset, &mut buf)?;
                let count = u16::from_be_bytes(buf);
                *channels = Some(count);
            }
            b"CMPR" => {
                if chunk_header.size >= 4 {
                    let mut buf = [0u8; 4];
                    read_exact_at(file, body_offset, &mut buf)?;
                    *compression = Some(buf);
                }
            }
            _ => {}
        }

        pos = body_end
            .checked_add(chunk_header.size & 1)
            .context("DFF property chunk padding overflows")?;
    }

    Ok(())
}

fn parse_dst_chunk(file: &mut File, body_offset: u64, size: u64) -> Result<DstContainerInfo> {
    if size < 18 {
        bail!("DFF DST chunk is too small for an FRTE subchunk");
    }
    let mut frte = [0u8; 18];
    read_exact_at(file, body_offset, &mut frte)?;
    if &frte[0..4] != b"FRTE" {
        bail!("DFF DST chunk does not start with FRTE");
    }
    if be_u64(&frte[4..12]) != 6 {
        bail!("DFF FRTE subchunk size must be 6");
    }
    let num_frames = u32::from_be_bytes(frte[12..16].try_into().unwrap());
    let frame_rate = u16::from_be_bytes(frte[16..18].try_into().unwrap());
    if num_frames == 0 {
        bail!("DFF DST FRTE frame count is zero");
    }
    if frame_rate == 0 {
        bail!("DFF DST FRTE frame rate is zero");
    }

    Ok(DstContainerInfo {
        frame_rate,
        num_frames,
        frame_length: 0,
        first_frame_offset: body_offset + 18,
        dst_chunk_end: body_offset + size,
    })
}

struct ChunkHeader {
    id: [u8; 4],
    size: u64,
}

impl ChunkHeader {
    fn id_string(&self) -> String {
        String::from_utf8_lossy(&self.id).to_string()
    }
}

fn read_chunk_header(file: &mut File, offset: u64) -> Result<ChunkHeader> {
    let mut buf = [0u8; CHUNK_HEADER_SIZE as usize];
    read_exact_at(file, offset, &mut buf)?;
    Ok(ChunkHeader {
        id: buf[0..4].try_into().unwrap(),
        size: be_u64(&buf[4..12]),
    })
}

fn read_exact_at(file: &mut File, offset: u64, buf: &mut [u8]) -> Result<()> {
    file.seek(SeekFrom::Start(offset))
        .with_context(|| format!("seeking to DFF offset {offset}"))?;
    file.read_exact(buf)
        .with_context(|| format!("reading DFF bytes at offset {offset}"))?;
    Ok(())
}

fn be_u64(bytes: &[u8]) -> u64 {
    u64::from_be_bytes(bytes.try_into().expect("u64 slice length"))
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;

    fn chunk(id: &[u8; 4], body: &[u8]) -> Vec<u8> {
        let mut out = Vec::with_capacity(12 + body.len() + 1);
        out.extend_from_slice(id);
        out.extend_from_slice(&(body.len() as u64).to_be_bytes());
        out.extend_from_slice(body);
        if body.len() & 1 != 0 {
            out.push(0);
        }
        out
    }

    fn prop(rate: u32, channels: u16) -> Vec<u8> {
        let mut body = b"SND ".to_vec();
        body.extend_from_slice(&chunk(b"FS  ", &rate.to_be_bytes()));
        body.extend_from_slice(&chunk(b"CHNL", &channels.to_be_bytes()));
        chunk(b"PROP", &body)
    }

    fn dst_chunk(num_frames: u32, frame_rate: u16, frames: &[Vec<u8>]) -> Vec<u8> {
        let mut frte = Vec::new();
        frte.extend_from_slice(&num_frames.to_be_bytes());
        frte.extend_from_slice(&frame_rate.to_be_bytes());
        let mut body = chunk(b"FRTE", &frte);
        for frame in frames {
            body.extend_from_slice(&chunk(b"DSTF", frame));
        }
        chunk(b"DST ", &body)
    }

    fn container(form_size_delta: i64, rate: u32, channels: u16, frames: &[Vec<u8>]) -> Vec<u8> {
        let mut file = b"FRM8".to_vec();
        file.extend_from_slice(&[0u8; 8]);
        file.extend_from_slice(b"DSD ");
        file.extend_from_slice(&prop(rate, channels));
        file.extend_from_slice(&dst_chunk(frames.len() as u32, 75, frames));
        let size = (file.len() as i64 - 12 + form_size_delta) as u64;
        file[4..12].copy_from_slice(&size.to_be_bytes());
        file
    }

    fn uncoded_frame(frame_length: u32, channels: u16) -> Vec<u8> {
        let mut frame = vec![0u8];
        let count = frame_length as usize * channels as usize;
        frame.extend((0..count).map(|index| (index.wrapping_mul(37) & 0xff) as u8));
        frame
    }

    fn write_temp(name: &str, bytes: &[u8]) -> std::path::PathBuf {
        let path =
            std::env::temp_dir().join(format!("flick_dsdiff_{name}_{}.dff", std::process::id()));
        fs::write(&path, bytes).expect("write temporary DFF");
        path
    }

    #[test]
    fn parses_dst_container_with_prop_before_dst() {
        let frames = vec![uncoded_frame(4704, 2), uncoded_frame(4704, 2)];
        let bytes = container(0, 2_822_400, 2, &frames);
        let path = write_temp("dst", &bytes);
        let info = probe(&path).expect("probe DST DFF");
        let _ = fs::remove_file(&path);

        assert_eq!(info.sample_rate, 2_822_400);
        assert_eq!(info.channels, 2);
        assert_eq!(info.total_samples, 2 * 4704 * 8);
        let DsdiffAudio::Dst(dst) = info.audio else {
            panic!("expected DST audio");
        };
        assert_eq!(dst.num_frames, 2);
        assert_eq!(dst.frame_rate, 75);
        assert_eq!(dst.frame_length, 4704);
    }

    #[test]
    fn clamps_overdeclared_form_size() {
        let frames = vec![uncoded_frame(4704, 2)];
        let bytes = container(1024, 2_822_400, 2, &frames);
        let path = write_temp("overdeclared", &bytes);
        let info = probe(&path).expect("probe overdeclared DFF");
        let _ = fs::remove_file(&path);
        assert!(info.is_dst());
    }

    #[test]
    fn rejects_both_audio_chunk_kinds() {
        let frames = vec![uncoded_frame(4704, 2)];
        let mut bytes = container(0, 2_822_400, 2, &frames);
        bytes.extend_from_slice(&chunk(b"DSD ", &[0u8; 16]));
        let size = bytes.len() as u64 - 12;
        bytes[4..12].copy_from_slice(&size.to_be_bytes());
        let path = write_temp("both", &bytes);
        assert!(probe(&path).is_err());
        let _ = fs::remove_file(&path);
    }
}
