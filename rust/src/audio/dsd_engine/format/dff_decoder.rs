use super::dsdiff::{self, DsdiffAudio, DsdiffInfo};
use super::{DsdBitOrder, DsdChannelLayout, DsdFormatDecoder};
use anyhow::{anyhow, Result};
use std::fs::File;
use std::io::{Read, Seek, SeekFrom};
use std::path::Path;

pub struct DffDecoder {
    file: File,
    sample_rate: u32,
    channels: u16,
    total_samples: u64,
    data_offset: u64,
    current_position: u64,
    finished: bool,
}

impl DffDecoder {
    pub fn open(path: &Path) -> Result<Self> {
        let (file, info) = dsdiff::open_and_parse(path)?;
        Self::open_with_info(file, info)
    }

    /// Build a decoder from a container that `dsdiff` already parsed.
    ///
    /// Taking the open handle avoids parsing or reopening the header a second
    /// time on the playback path.
    pub(super) fn open_with_info(mut file: File, info: DsdiffInfo) -> Result<Self> {
        let DsdiffAudio::Dsd { data_offset, .. } = info.audio else {
            return Err(anyhow!("DFF file is not raw DSD"));
        };
        file.seek(SeekFrom::Start(data_offset))?;

        Ok(Self {
            file,
            sample_rate: info.sample_rate,
            channels: info.channels,
            total_samples: info.total_samples,
            data_offset,
            current_position: 0,
            finished: info.total_samples == 0,
        })
    }
}

impl DsdFormatDecoder for DffDecoder {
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
        if self.sample_rate == 0 {
            return 0.0;
        }
        self.total_samples as f64 / self.sample_rate as f64
    }

    fn seek(&mut self, sample: u64) -> Result<()> {
        let sample = sample.min(self.total_samples) / 8 * 8;
        let byte_offset = (sample / 8) * self.channels as u64;
        self.file
            .seek(SeekFrom::Start(self.data_offset + byte_offset))?;
        self.current_position = sample;
        self.finished = sample == self.total_samples;
        Ok(())
    }

    fn read_dsd_bytes(&mut self, buf: &mut [u8]) -> Result<usize> {
        if self.finished {
            return Ok(0);
        }

        let channels = self.channels as usize;
        let remaining_frames = (self.total_samples - self.current_position) / 8;
        let frames = ((buf.len() / channels) as u64).min(remaining_frames);
        let bytes_read = frames as usize * channels;
        if bytes_read == 0 {
            return Ok(0);
        }
        // read_exact handles short/interrupted FUSE reads. Stop at the declared
        // DSD chunk, never at the physical EOF after trailing metadata.
        self.file.read_exact(&mut buf[..bytes_read])?;
        let samples_consumed = frames * 8;
        self.current_position += samples_consumed;

        if self.current_position >= self.total_samples {
            self.finished = true;
        }

        Ok(bytes_read)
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

#[cfg(test)]
mod tests {
    use super::*;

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

    fn raw_dff(rate: u32, payload: &[u8], trailing_metadata: &[u8]) -> Vec<u8> {
        let mut prop = b"SND ".to_vec();
        prop.extend_from_slice(&chunk(b"FS  ", &rate.to_be_bytes()));
        prop.extend_from_slice(&chunk(
            b"CHNL",
            &[0, 2, b'S', b'L', b'F', b'T', b'S', b'R', b'G', b'T'],
        ));

        // Real DSDIFF files carry an odd-sized CMPR body: a four-byte type,
        // a one-byte name length, and an odd-length compression name. The
        // pad byte after the body must be consumed before the next chunk.
        let mut cmpr = b"DSD ".to_vec();
        cmpr.push(14);
        cmpr.extend_from_slice(b"not compressed");
        prop.extend_from_slice(&chunk(b"CMPR", &cmpr));

        let mut bytes = b"FRM8".to_vec();
        bytes.extend_from_slice(&[0u8; 8]);
        bytes.extend_from_slice(b"DSD ");
        bytes.extend_from_slice(&chunk(b"FVER", &[1, 5, 0, 0]));
        bytes.extend_from_slice(&chunk(b"PROP", &prop));
        bytes.extend_from_slice(&chunk(b"DSD ", payload));
        if !trailing_metadata.is_empty() {
            bytes.extend_from_slice(&chunk(b"ID3 ", trailing_metadata));
        }
        let size = bytes.len() as u64 - 12;
        bytes[4..12].copy_from_slice(&size.to_be_bytes());
        bytes
    }

    fn temp_path(name: &str) -> std::path::PathBuf {
        std::env::temp_dir().join(format!("flick_dff_{name}_{}.dff", std::process::id()))
    }

    #[test]
    fn playback_opener_handles_odd_compression_chunk_and_trailing_metadata() {
        let payload = [0x16, 0x83, 0x24, 0x91, 0x42, 0x11, 0x7e, 0x00];
        let path = temp_path("odd_cmpr");
        std::fs::write(&path, raw_dff(11_289_600, &payload, b"tag")).unwrap();

        let mut decoder = crate::audio::dsd_engine::format::open_dsd_decoder(&path)
            .expect("open raw DFF with an odd CMPR chunk");
        assert_eq!(decoder.sample_rate(), 11_289_600);
        assert_eq!(decoder.channels(), 2);
        assert_eq!(decoder.total_samples(), 32);
        assert_eq!(decoder.duration_secs(), 32.0 / 11_289_600.0);
        assert_eq!(decoder.bit_order(), DsdBitOrder::MsbFirst);

        let mut output = [0u8; 32];
        let read = decoder
            .read_dsd_bytes(&mut output)
            .expect("read DSD payload");
        assert_eq!(read, payload.len());
        assert_eq!(&output[..read], &payload);
        assert_eq!(decoder.read_dsd_bytes(&mut output).unwrap(), 0);

        decoder.seek(16).expect("seek to second frame");
        let read = decoder
            .read_dsd_bytes(&mut output)
            .expect("read after seek");
        assert_eq!(&output[..read], &payload[4..]);
        assert_eq!(decoder.read_dsd_bytes(&mut output).unwrap(), 0);
        assert!(decoder.is_finished());

        std::fs::remove_file(&path).unwrap();
    }

    #[test]
    fn playback_opener_rejects_truncated_raw_audio() {
        let payload = [0u8; 8];
        let mut bytes = raw_dff(11_289_600, &payload, &[]);
        bytes.truncate(bytes.len() - 3);
        let path = temp_path("truncated");
        std::fs::write(&path, bytes).unwrap();

        let err = match crate::audio::dsd_engine::format::open_dsd_decoder(&path) {
            Ok(_) => panic!("truncated DFF audio must not open"),
            Err(err) => err.to_string(),
        };
        assert!(err.contains("DSD "), "{err}");
        assert!(err.contains("extends past the container end"), "{err}");
        std::fs::remove_file(&path).unwrap();
    }

    #[test]
    fn reads_and_seeks_do_not_include_trailing_metadata() {
        let path = std::env::temp_dir().join(format!("flick_dff_bounds_{}", std::process::id()));
        std::fs::write(&path, [1, 11, 2, 12, 3, 13, 0xff, 0xff]).unwrap();
        let mut decoder = DffDecoder {
            file: File::open(&path).unwrap(),
            sample_rate: 2_822_400,
            channels: 2,
            total_samples: 24,
            data_offset: 0,
            current_position: 0,
            finished: false,
        };
        let mut output = [0u8; 16];
        assert_eq!(decoder.read_dsd_bytes(&mut output).unwrap(), 6);
        assert_eq!(&output[..6], &[1, 11, 2, 12, 3, 13]);
        decoder.seek(9).unwrap();
        assert_eq!(decoder.read_dsd_bytes(&mut output).unwrap(), 4);
        assert_eq!(&output[..4], &[2, 12, 3, 13]);
        decoder.seek(u64::MAX).unwrap();
        assert!(decoder.is_finished());
        drop(decoder);
        std::fs::remove_file(path).unwrap();
    }
}
