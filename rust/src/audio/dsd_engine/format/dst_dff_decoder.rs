//! `DsdFormatDecoder` adapter for DST-compressed DSDIFF files.

use std::fs::File;
use std::io::{Read, Seek, SeekFrom};
use std::path::Path;

use anyhow::{bail, Context, Result};

use super::dsdiff::{open_and_parse, DsdiffAudio, DsdiffInfo};
use super::dst::DstFrameDecoder;
use super::{DsdBitOrder, DsdChannelLayout, DsdFormatDecoder};

#[derive(Clone, Copy)]
struct FrameLocation {
    header_offset: u64,
    size: u32,
}

pub struct DstDffDecoder {
    file: File,
    sample_rate: u32,
    channels: u16,
    total_samples: u64,
    frame_length: u32,
    num_frames: u32,
    first_frame_offset: u64,
    dst_chunk_end: u64,
    frame_locations: Vec<FrameLocation>,
    compressed: Vec<u8>,
    decoded: Vec<u8>,
    decoded_pos: usize,
    next_frame: u32,
    position_samples: u64,
    finished: bool,
    frame_decoder: DstFrameDecoder,
}

impl DstDffDecoder {
    pub fn open(path: &Path) -> Result<Self> {
        let (file, info) = open_and_parse(path)?;
        Self::open_with_info(file, info)
    }

    /// Build a decoder from a container that `dsdiff` already parsed.
    ///
    /// Taking the open handle avoids parsing or reopening the header a second
    /// time on the playback path.
    pub(super) fn open_with_info(file: File, info: DsdiffInfo) -> Result<Self> {
        let DsdiffAudio::Dst(dst) = info.audio else {
            bail!("DFF file is not DST-compressed");
        };
        if info.channels == 0 || info.channels > super::dsdiff::MAX_DFF_CHANNELS {
            bail!("DST channel count {} is not supported", info.channels);
        }

        let frame_bytes = (dst.frame_length as usize)
            .checked_mul(info.channels as usize)
            .ok_or_else(|| anyhow::anyhow!("DST frame buffer size overflows"))?;
        if frame_bytes == 0 {
            bail!("DST frame output size is zero");
        }

        Ok(Self {
            file,
            sample_rate: info.sample_rate,
            channels: info.channels,
            total_samples: info.total_samples,
            frame_length: dst.frame_length,
            num_frames: dst.num_frames,
            first_frame_offset: dst.first_frame_offset,
            dst_chunk_end: dst.dst_chunk_end,
            frame_locations: Vec::new(),
            compressed: Vec::new(),
            decoded: vec![0; frame_bytes],
            decoded_pos: frame_bytes,
            next_frame: 0,
            position_samples: 0,
            finished: false,
            frame_decoder: DstFrameDecoder::new(),
        })
    }

    fn ensure_frame_location(&mut self, frame: u32) -> Result<FrameLocation> {
        if frame >= self.num_frames {
            bail!("DST frame index {frame} is past the end of the stream");
        }
        while self.frame_locations.len() <= frame as usize {
            let pos = match self.frame_locations.last() {
                Some(last) => last
                    .header_offset
                    .checked_add(12)
                    .and_then(|value| value.checked_add(last.size as u64))
                    .and_then(|value| value.checked_add((last.size & 1) as u64))
                    .ok_or_else(|| anyhow::anyhow!("DST frame offset overflows"))?,
                None => self.first_frame_offset,
            };
            let location = self.scan_next_frame(pos)?;
            self.frame_locations.push(location);
        }
        Ok(self.frame_locations[frame as usize])
    }

    fn scan_next_frame(&mut self, mut pos: u64) -> Result<FrameLocation> {
        loop {
            if pos
                .checked_add(12)
                .map_or(true, |end| end > self.dst_chunk_end)
            {
                bail!("DST stream ended before all declared frames were found");
            }

            let mut header = [0u8; 12];
            read_exact_at(&mut self.file, pos, &mut header)?;
            let id = &header[0..4];
            let size = u64::from_be_bytes(header[4..12].try_into().unwrap());

            let body_end = pos
                .checked_add(12)
                .and_then(|value| value.checked_add(size))
                .ok_or_else(|| anyhow::anyhow!("DST chunk size overflows"))?;
            if body_end > self.dst_chunk_end {
                bail!("DST chunk extends past the end of the DST chunk");
            }

            if id == b"DSTF" {
                if size == 0 {
                    bail!("DSTF chunk has an empty payload");
                }
                let max_size = (self.frame_length as u64)
                    .checked_mul(self.channels as u64)
                    .and_then(|value| value.checked_mul(2))
                    .and_then(|value| value.checked_add(4096))
                    .ok_or_else(|| anyhow::anyhow!("DST compressed frame size overflows"))?;
                if size > max_size {
                    bail!(
                        "DSTF chunk payload {} exceeds the supported frame size",
                        size
                    );
                }
                return Ok(FrameLocation {
                    header_offset: pos,
                    size: size as u32,
                });
            }

            // DSTC CRC chunks, DSTI index chunks, and unknown subchunks are
            // skipped. Odd-sized bodies have an IFF pad byte.
            pos = body_end
                .checked_add(size & 1)
                .ok_or_else(|| anyhow::anyhow!("DST chunk padding overflows"))?;
        }
    }

    fn load_frame(&mut self, frame: u32) -> Result<()> {
        let location = self.ensure_frame_location(frame)?;
        let size = location.size as usize;
        self.compressed.resize(size, 0);
        read_exact_at(
            &mut self.file,
            location.header_offset + 12,
            &mut self.compressed,
        )?;
        self.frame_decoder.decode(
            &self.compressed,
            self.channels as usize,
            self.frame_length,
            &mut self.decoded,
        )?;
        self.decoded_pos = 0;
        Ok(())
    }
}

impl DsdFormatDecoder for DstDffDecoder {
    fn sample_rate(&self) -> u32 {
        self.sample_rate
    }

    fn channels(&self) -> u16 {
        self.channels
    }

    fn total_samples(&self) -> u64 {
        self.total_samples
    }

    fn duration_secs(&self) -> f64 {
        self.total_samples as f64 / self.sample_rate as f64
    }

    fn seek(&mut self, sample: u64) -> Result<()> {
        let sample = sample.min(self.total_samples) / 8 * 8;
        let byte_index = sample / 8;
        let frame_length = self.frame_length as u64;
        let target_frame = byte_index / frame_length;
        let byte_in_frame = byte_index % frame_length;

        if target_frame >= self.num_frames as u64 {
            self.next_frame = self.num_frames;
            self.decoded_pos = self.decoded.len();
            self.position_samples = self.total_samples;
            self.finished = true;
            return Ok(());
        }

        let target_frame = target_frame as u32;
        self.load_frame(target_frame)?;
        self.next_frame = target_frame + 1;
        self.decoded_pos = byte_in_frame as usize * self.channels as usize;
        self.position_samples = sample;
        self.finished = false;
        Ok(())
    }

    fn read_dsd_bytes(&mut self, buf: &mut [u8]) -> Result<usize> {
        if self.finished {
            return Ok(0);
        }

        let usable = buf.len() - buf.len() % self.channels as usize;
        if usable == 0 {
            return Ok(0);
        }

        let mut written = 0usize;
        while written < usable {
            if self.decoded_pos < self.decoded.len() {
                let available = self.decoded.len() - self.decoded_pos;
                let remaining = usable - written;
                let count = available.min(remaining);
                buf[written..written + count]
                    .copy_from_slice(&self.decoded[self.decoded_pos..self.decoded_pos + count]);
                written += count;
                self.decoded_pos += count;
                continue;
            }

            if self.next_frame >= self.num_frames {
                self.finished = true;
                break;
            }

            self.load_frame(self.next_frame)?;
            self.next_frame += 1;
        }

        self.position_samples = self
            .position_samples
            .checked_add((written / self.channels as usize) as u64 * 8)
            .ok_or_else(|| anyhow::anyhow!("DST position overflows"))?;
        if self.position_samples >= self.total_samples {
            self.finished = true;
        }
        Ok(written)
    }

    fn is_finished(&self) -> bool {
        self.finished
    }

    fn channel_layout(&self) -> DsdChannelLayout {
        DsdChannelLayout::Interleaved
    }

    fn bit_order(&self) -> DsdBitOrder {
        DsdBitOrder::MsbFirst
    }
}

fn read_exact_at(file: &mut File, offset: u64, buf: &mut [u8]) -> Result<()> {
    file.seek(SeekFrom::Start(offset))
        .with_context(|| format!("seeking to DST offset {offset}"))?;
    file.read_exact(buf)
        .with_context(|| format!("reading DST bytes at offset {offset}"))?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::audio::dsd_engine::format::DsdFormatDecoder;
    use std::fs;

    const RATE: u32 = 2_822_400;
    const CHANNELS: u16 = 2;
    const FRAME_LENGTH: u32 = 4704;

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

    fn frame(seed: u8) -> Vec<u8> {
        let mut frame = vec![0u8];
        frame.extend(
            (0..FRAME_LENGTH as usize * CHANNELS as usize)
                .map(|index| (index as u8).wrapping_mul(37).wrapping_add(seed)),
        );
        frame
    }

    fn file(num_frames: u32, frames: &[Vec<u8>], insert_crc: bool) -> Vec<u8> {
        let mut prop = b"SND ".to_vec();
        prop.extend_from_slice(&chunk(b"FS  ", &RATE.to_be_bytes()));
        prop.extend_from_slice(&chunk(b"CHNL", &CHANNELS.to_be_bytes()));

        let mut frte = Vec::new();
        frte.extend_from_slice(&num_frames.to_be_bytes());
        frte.extend_from_slice(&75u16.to_be_bytes());
        let mut dst = chunk(b"FRTE", &frte);
        for (index, payload) in frames.iter().enumerate() {
            if insert_crc && index > 0 {
                dst.extend_from_slice(&chunk(b"DSTC", &[0u8; 4]));
            }
            dst.extend_from_slice(&chunk(b"DSTF", payload));
        }

        let mut bytes = b"FRM8".to_vec();
        bytes.extend_from_slice(&[0u8; 8]);
        bytes.extend_from_slice(b"DSD ");
        bytes.extend_from_slice(&chunk(b"PROP", &prop));
        bytes.extend_from_slice(&chunk(b"DST ", &dst));
        let size = bytes.len() as u64 - 12;
        bytes[4..12].copy_from_slice(&size.to_be_bytes());
        bytes
    }

    fn write_temp(name: &str, bytes: &[u8]) -> std::path::PathBuf {
        let path = std::env::temp_dir().join(format!(
            "flick_dst_decoder_{name}_{}.dff",
            std::process::id()
        ));
        fs::write(&path, bytes).expect("write temporary DST DFF");
        path
    }

    fn expected(frames: &[Vec<u8>]) -> Vec<u8> {
        let mut out = Vec::new();
        for frame in frames {
            out.extend_from_slice(&frame[1..]);
        }
        out
    }

    #[test]
    fn reads_all_frames_across_arbitrary_buffer_sizes() {
        let frames = vec![frame(3), frame(11)];
        let path = write_temp("read", &file(2, &frames, true));
        let mut decoder = DstDffDecoder::open(&path).expect("open DST DFF");
        assert_eq!(decoder.sample_rate(), RATE);
        assert_eq!(decoder.channels(), CHANNELS);
        assert_eq!(decoder.total_samples(), 2 * FRAME_LENGTH as u64 * 8);

        let mut out = Vec::new();
        loop {
            let mut buf = vec![0u8; 10_000];
            let read = decoder.read_dsd_bytes(&mut buf).expect("read DST bytes");
            if read == 0 {
                break;
            }
            out.extend_from_slice(&buf[..read]);
        }
        assert_eq!(out, expected(&frames));
        assert!(decoder.is_finished());
        let _ = fs::remove_file(&path);
    }

    #[test]
    fn seek_is_byte_exact_and_can_move_backwards() {
        let frames = vec![frame(5), frame(9), frame(13)];
        let path = write_temp("seek", &file(3, &frames, false));
        let mut decoder = DstDffDecoder::open(&path).expect("open DST DFF");
        let all = expected(&frames);

        let sample = FRAME_LENGTH as u64 * 8 + 8;
        decoder.seek(sample).expect("seek");
        let mut buf = vec![0u8; 10_000];
        let read = decoder.read_dsd_bytes(&mut buf).expect("read after seek");
        assert_eq!(&buf[..read], &all[FRAME_LENGTH as usize * 2 + 2..][..read]);

        decoder.seek(0).expect("seek back");
        let mut buf = vec![0u8; 10_000];
        let read = decoder
            .read_dsd_bytes(&mut buf)
            .expect("read after seek back");
        assert_eq!(&buf[..read], &all[..read]);

        decoder.seek(decoder.total_samples()).expect("seek to EOF");
        assert!(decoder.is_finished());
        assert_eq!(decoder.read_dsd_bytes(&mut buf).expect("read at EOF"), 0);
        let _ = fs::remove_file(&path);
    }

    #[test]
    fn reports_truncated_declared_frames() {
        let frames = vec![frame(1)];
        let path = write_temp("truncated", &file(2, &frames, false));
        let mut decoder = DstDffDecoder::open(&path).expect("open truncated DST DFF");
        let mut buf = vec![0u8; 10_000];
        assert!(decoder.read_dsd_bytes(&mut buf).is_err());
        let _ = fs::remove_file(&path);
    }

    #[test]
    fn routing_uses_dst_decoder_for_dst_container() {
        let frames = vec![frame(7)];
        let path = write_temp("routing", &file(1, &frames, false));
        let mut decoder =
            crate::audio::dsd_engine::format::open_dsd_decoder(&path).expect("route DST DFF");
        assert_eq!(decoder.channels(), CHANNELS);
        assert_eq!(decoder.total_samples(), FRAME_LENGTH as u64 * 8);
        let mut buf = vec![0u8; 10_000];
        let read = decoder.read_dsd_bytes(&mut buf).expect("read routed DST");
        assert_eq!(&buf[..read], &expected(&frames));
        let _ = fs::remove_file(&path);
    }
}
