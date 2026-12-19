//! ALAC/M4A/AIFF to WAV/PCM real-time converter
//!
//! This module provides lossless conversion of ALAC, M4A, and AIFF files to WAV/PCM format
//! while preserving the original ALAC bit depth (16/20/24/32-bit).
//!
//! # Architecture
//!
//! - Uses Symphonia for pure-Rust ALAC decoding (no system dependencies)
//! - Preserves bit depth without re-quantization
//! - Supports streaming conversion for memory efficiency
//! - Thread-safe session management

use anyhow::{Context, Result};
use std::fs::File;
use std::io::Cursor;
use std::path::Path;
use symphonia::core::audio::{Audio, AudioBuffer, GenericAudioBufferRef};
use symphonia::core::codecs::audio::{
    well_known, AudioDecoder, AudioDecoderOptions, CODEC_ID_NULL_AUDIO,
};
use symphonia::core::codecs::CodecParameters;
use symphonia::core::formats::probe::Hint;
use symphonia::core::formats::{FormatOptions, FormatReader, SeekMode, SeekTo};
use symphonia::core::io::{MediaSource, MediaSourceStream};
use symphonia::core::meta::MetadataOptions;
use symphonia::core::units::TimeBase;
use symphonia::default::get_probe;

/// Audio format metadata
#[derive(Debug, Clone)]
pub struct AudioMetadata {
    pub sample_rate: u32,
    pub channels: u16,
    pub bit_depth: u16,
    pub duration_samples: u64,
    pub duration_seconds: f64,
    /// true → WAV format code 3 (IEEE float); false → 1 (PCM int)
    pub is_float: bool,
}

/// Conversion session for streaming decode
pub struct ConversionSession {
    format_reader: Box<dyn FormatReader>,
    decoder: Box<dyn AudioDecoder>,
    track_id: u32,
    metadata: AudioMetadata,
    /// Original ALAC precision when the decoder returns left-aligned S32 samples.
    alac_bit_depth: Option<u16>,
    /// Track time base, used to map container timestamps back to PCM frames.
    time_base: Option<TimeBase>,
    /// Index of the next frame that [`Self::decode_next_chunk`] will emit.
    current_frame: u64,
    /// Decoded PCM bytes left over from a partially consumed packet.
    pending: Vec<u8>,
}

impl ConversionSession {
    /// Create a new conversion session from file bytes
    pub fn new(file_bytes: Vec<u8>) -> Result<Self> {
        let format_reader =
            probe_format_reader(|| Ok(Box::new(Cursor::new(file_bytes.clone()))))?;
        Self::from_format_reader(format_reader)
    }

    /// Create a new conversion session straight from a file path.
    ///
    /// Avoids copying the whole file through the FFI boundary; the OS page
    /// cache serves the reads.
    pub fn new_from_path(path: &Path) -> Result<Self> {
        let format_reader = probe_format_reader(|| Ok(Box::new(File::open(path)?)))?;
        Self::from_format_reader(format_reader)
    }

    fn from_format_reader(mut format_reader: Box<dyn FormatReader>) -> Result<Self> {
        let mut decoder;
        let track_id;
        let sample_rate_hint;
        let duration_samples;
        let time_base;
        let alac_bit_depth;
        {
            // Find the first audio track
            let track = format_reader
                .tracks()
                .iter()
                .find(|t| {
                    matches!(
                        &t.codec_params,
                        Some(CodecParameters::Audio(p)) if p.codec != CODEC_ID_NULL_AUDIO
                    )
                })
                .context("No audio track found")?;

            track_id = track.id;
            time_base = track.time_base;

            let codec_params = match &track.codec_params {
                Some(CodecParameters::Audio(p)) => p,
                _ => return Err(anyhow::anyhow!("No audio track found")),
            };

            // codec_params often lies for ALAC/AAC-in-M4A: channels may be None, and
            // bits_per_sample rarely matches the decoder's actual buffer type (e.g.
            // 24-bit ALAC → S32, AAC → F32). Peek one packet for the real layout.
            sample_rate_hint = codec_params.sample_rate.context("No sample rate")?;
            duration_samples = track.num_frames.unwrap_or(0);

            alac_bit_depth = if codec_params.codec == well_known::CODEC_ID_ALAC {
                validate_alac_extra_data(codec_params.extra_data.as_deref())?
            } else {
                None
            };

            decoder = symphonia::default::get_codecs()
                .make_audio_decoder(codec_params, &AudioDecoderOptions::default())
                .context("Failed to create decoder")?;
        }

        // ponytail: always peek first packet for rate/channels/bit_depth/is_float, then rewind.
        let packet = format_reader
            .next_packet()
            .context("No first packet for format peek")?
            .context("No first packet for format peek")?;
        let decoded = decoder
            .decode(&packet)
            .context("Failed to decode peek packet")?;
        let sample_rate = if decoded.spec().rate() > 0 {
            decoded.spec().rate()
        } else {
            sample_rate_hint
        };
        let channels = decoded.spec().channels().count() as u16;
        let (decoded_bit_depth, decoded_is_float) = sample_format_from_buffer(&decoded);
        let (bit_depth, is_float, alac_bit_depth) = match (alac_bit_depth, &decoded) {
            (Some(source_bits), GenericAudioBufferRef::S32(_)) => {
                (alac_output_bit_depth(source_bits), false, Some(source_bits))
            }
            _ => (decoded_bit_depth, decoded_is_float, None),
        };
        decoder.reset();
        format_reader
            .seek(
                SeekMode::Accurate,
                SeekTo::Time {
                    time: symphonia::core::units::Time::ZERO,
                    track_id: Some(track_id),
                },
            )
            .context("Rewind after format peek failed")?;
        decoder.reset();

        let duration_seconds = if sample_rate > 0 {
            duration_samples as f64 / sample_rate as f64
        } else {
            0.0
        };

        let metadata = AudioMetadata {
            sample_rate,
            channels,
            bit_depth,
            duration_samples,
            duration_seconds,
            is_float,
        };

        Ok(Self {
            format_reader,
            decoder,
            track_id,
            metadata,
            alac_bit_depth,
            time_base,
            current_frame: 0,
            pending: Vec::new(),
        })
    }

    /// Get audio metadata
    pub fn metadata(&self) -> &AudioMetadata {
        &self.metadata
    }

    /// Generate WAV header for the audio stream
    pub fn wav_header(&self) -> Vec<u8> {
        generate_wav_header(&self.metadata)
    }

    /// Bytes per PCM frame (all channels for one sample).
    pub fn block_align(&self) -> u16 {
        let bytes_per_sample = (self.metadata.bit_depth / 8).max(1);
        self.metadata.channels * bytes_per_sample
    }

    /// Index of the next frame the session will emit.
    pub fn current_frame(&self) -> u64 {
        self.current_frame
    }

    fn frames_in_bytes(&self, len: usize) -> u64 {
        let block_align = self.block_align().max(1) as usize;
        (len / block_align) as u64
    }

    /// Decode the next chunk of PCM data
    ///
    /// Returns None when end of stream is reached
    pub fn decode_next_chunk(&mut self) -> Result<Option<Vec<u8>>> {
        let chunk = if self.pending.is_empty() {
            self.decode_packet()?
        } else {
            Some(std::mem::take(&mut self.pending))
        };

        if let Some(ref bytes) = chunk {
            self.current_frame += self.frames_in_bytes(bytes.len());
        }

        Ok(chunk)
    }

    fn decode_packet(&mut self) -> Result<Option<Vec<u8>>> {
        // Get the next packet
        let packet = match self.format_reader.next_packet() {
            Ok(Some(packet)) => packet,
            Ok(None) => return Ok(None),
            Err(symphonia::core::errors::Error::IoError(e))
                if e.kind() == std::io::ErrorKind::UnexpectedEof =>
            {
                return Ok(None);
            }
            Err(e) => return Err(anyhow::anyhow!("Failed to read packet: {}", e)),
        };

        // Only decode packets for our track
        if packet.track_id != self.track_id {
            return self.decode_packet();
        }

        // Decode the packet
        let decoded = self
            .decoder
            .decode(&packet)
            .context("Failed to decode packet")?;

        // Convert to interleaved PCM bytes
        let pcm_bytes =
            audio_buffer_to_pcm_bytes(decoded, self.metadata.bit_depth, self.alac_bit_depth)?;

        Ok(Some(pcm_bytes))
    }

    /// Seek to a specific time position
    pub fn seek(&mut self, time_seconds: f64) -> Result<()> {
        let sr = self.metadata.sample_rate as u64;
        if sr == 0 {
            return Err(anyhow::anyhow!("No sample rate"));
        }
        let frame = (time_seconds.max(0.0) * sr as f64).round() as u64;
        self.seek_frame(frame)?;
        Ok(())
    }

    /// Reposition the decoder on a frame boundary.
    ///
    /// Containers seek on packet boundaries, so the reader may land before the
    /// requested frame; frames are then decoded and discarded until the exact
    /// frame is reached. Returns the frame the session is positioned at.
    pub fn seek_frame(&mut self, frame: u64) -> Result<u64> {
        self.seek_raw(frame)?;
        if self.current_frame < frame {
            self.read_pcm(frame, 0)?;
        }
        Ok(self.current_frame)
    }

    fn seek_raw(&mut self, frame: u64) -> Result<u64> {
        let sr = self.metadata.sample_rate as u64;
        if sr == 0 {
            return Err(anyhow::anyhow!("No sample rate"));
        }

        let secs = frame / sr;
        let nanos = ((frame % sr) * 1_000_000_000 / sr) as u32;
        let seek_time = symphonia::core::units::Time::try_new(secs as i64, nanos)
            .ok_or_else(|| anyhow::anyhow!("Invalid seek time"))?;
        let seek_to = SeekTo::Time {
            time: seek_time,
            track_id: Some(self.track_id),
        };

        let seeked = self
            .format_reader
            .seek(SeekMode::Accurate, seek_to)
            .context("Seek failed")?;

        self.decoder.reset();
        self.pending.clear();
        self.current_frame = match self.time_base {
            Some(tb) if tb.numer.get() > 0 && tb.denom.get() > 0 => {
                // Sample-accurate integer conversion; f64 seconds can floor a
                // whole sample low (e.g. 217088 -> 217087 with 1/44100).
                let scaled =
                    seeked.actual_ts.get() as u128 * tb.numer.get() as u128 * sr as u128;
                let denom = tb.denom.get() as u128;
                if scaled % denom == 0 {
                    (scaled / denom) as u64
                } else {
                    let secs = tb
                        .calc_time(seeked.actual_ts)
                        .map(|t| t.as_secs_f64())
                        .unwrap_or(0.0);
                    (secs * sr as f64).floor().max(0.0) as u64
                }
            }
            _ => seeked.actual_ts.get().max(0) as u64,
        };

        Ok(self.current_frame)
    }

    /// Read exactly `frame_count` PCM frames starting at `start_frame`.
    ///
    /// Returns fewer bytes at end of stream. The session keeps any partially
    /// consumed packet so consecutive reads stay gapless.
    pub fn read_pcm(&mut self, start_frame: u64, frame_count: u64) -> Result<Vec<u8>> {
        let block_align = self.block_align() as usize;
        if block_align == 0 {
            return Err(anyhow::anyhow!("Invalid audio layout"));
        }

        if self.metadata.duration_samples > 0
            && start_frame >= self.metadata.duration_samples
        {
            return Ok(Vec::new());
        }

        // Sequential reads (start == current) keep decoding without a seek;
        // any jump, forward or backward, is served by an exact seek instead of
        // decoding through everything in between.
        if start_frame != self.current_frame {
            self.seek_raw(start_frame)?;
        }

        let capacity = (frame_count as usize)
            .saturating_mul(block_align)
            .min(8 * 1024 * 1024);
        let mut out = Vec::with_capacity(capacity);
        let mut remaining = frame_count;

        loop {
            let chunk = if self.pending.is_empty() {
                match self.decode_packet()? {
                    Some(chunk) => chunk,
                    None => break,
                }
            } else {
                std::mem::take(&mut self.pending)
            };

            if chunk.is_empty() {
                continue;
            }
            let chunk_frames = self.frames_in_bytes(chunk.len());
            if chunk_frames == 0 {
                continue;
            }

            let chunk_start = self.current_frame;
            let chunk_end = chunk_start + chunk_frames;

            if chunk_end <= start_frame {
                self.current_frame = chunk_end;
                continue;
            }

            let trim_frames = start_frame.saturating_sub(chunk_start);
            let usable_frames = chunk_frames - trim_frames;
            let take_frames = if remaining == 0 {
                0
            } else {
                remaining.min(usable_frames)
            };

            if take_frames > 0 {
                let start = trim_frames as usize * block_align;
                let end = start + take_frames as usize * block_align;
                out.extend_from_slice(&chunk[start..end]);
                remaining -= take_frames;
            }

            let consumed_frames = trim_frames + take_frames;
            self.current_frame = chunk_start + consumed_frames;

            let consumed_bytes = consumed_frames as usize * block_align;
            if consumed_bytes < chunk.len() {
                self.pending = chunk[consumed_bytes..].to_vec();
            }

            if remaining == 0 {
                break;
            }
        }

        Ok(out)
    }

    /// Convert entire file to WAV in memory
    pub fn convert_to_wav(&mut self) -> Result<Vec<u8>> {
        let mut wav_data = self.wav_header();

        while let Some(chunk) = self.decode_next_chunk()? {
            wav_data.extend_from_slice(&chunk);
        }

        // Update WAV header with actual data size
        update_wav_header_sizes(&mut wav_data);

        Ok(wav_data)
    }
}

fn probe_format_reader<F>(make_source: F) -> Result<Box<dyn FormatReader>>
where
    F: Fn() -> Result<Box<dyn MediaSource>>,
{
    let format_opts = FormatOptions::default();
    let metadata_opts = MetadataOptions::default();
    let probe = get_probe();
    let mut last_error: Option<anyhow::Error> = None;

    // Try content-based probing first, then a few known extensions for
    // containers that can benefit from a stronger hint.
    for extension_hint in [None, Some("m4a"), Some("alac"), Some("aiff"), Some("aif")] {
        let media_source = MediaSourceStream::new(make_source()?, Default::default());
        let mut hint = Hint::new();
        if let Some(extension_hint) = extension_hint {
            hint.with_extension(extension_hint);
        }

        match probe.probe(&hint, media_source, format_opts.clone(), metadata_opts) {
            Ok(format_reader) => return Ok(format_reader),
            Err(error) => last_error = Some(anyhow::Error::new(error)),
        }
    }

    Err(last_error.unwrap_or_else(|| anyhow::anyhow!("Failed to probe audio format")))
}

/// ALAC magic-cookie fields are trusted verbatim by the decoder (including a
/// `frameLength`-sized allocation), so reject implausible values before the
/// codec is constructed. A bad cookie would otherwise abort the process on
/// allocation failure, which `catch_unwind` cannot recover from.
fn validate_alac_extra_data(extra_data: Option<&[u8]>) -> Result<Option<u16>> {
    let Some(data) = extra_data else {
        return Ok(None);
    };
    if data.len() < 24 {
        return Ok(None);
    }

    let frame_length = u32::from_be_bytes([data[0], data[1], data[2], data[3]]);
    let bit_depth = data[5];
    let num_channels = data[9];
    let sample_rate = u32::from_be_bytes([data[20], data[21], data[22], data[23]]);

    anyhow::ensure!(
        (1..=16_384).contains(&frame_length),
        "implausible ALAC frame length {}",
        frame_length
    );
    anyhow::ensure!(
        matches!(bit_depth, 16 | 20 | 24 | 32),
        "implausible ALAC bit depth {}",
        bit_depth
    );
    anyhow::ensure!(
        (1..=8).contains(&num_channels),
        "implausible ALAC channel count {}",
        num_channels
    );
    anyhow::ensure!(
        (1..=768_000).contains(&sample_rate),
        "implausible ALAC sample rate {}",
        sample_rate
    );

    Ok(Some(u16::from(bit_depth)))
}

/// WAV container width for a decoded ALAC source. Symphonia returns left-aligned
/// S32 samples, so 20-bit ALAC fits in a 24-bit container with four zero LSBs.
fn alac_output_bit_depth(source_bits: u16) -> u16 {
    match source_bits {
        16 => 16,
        20 | 24 => 24,
        32 => 32,
        _ => unreachable!("ALAC bit depth validated before decoding"),
    }
}

/// Bit depth + float flag matching how we pack samples into the WAV body.
fn sample_format_from_buffer(buffer: &GenericAudioBufferRef<'_>) -> (u16, bool) {
    match buffer {
        GenericAudioBufferRef::S8(_) | GenericAudioBufferRef::U8(_) => (8, false),
        GenericAudioBufferRef::S16(_) | GenericAudioBufferRef::U16(_) => (16, false),
        GenericAudioBufferRef::S24(_) | GenericAudioBufferRef::U24(_) => (24, false),
        GenericAudioBufferRef::S32(_) | GenericAudioBufferRef::U32(_) => (32, false),
        GenericAudioBufferRef::F32(_) => (32, true),
        GenericAudioBufferRef::F64(_) => (64, true),
    }
}

/// Convert GenericAudioBufferRef to interleaved PCM bytes preserving bit depth.
///
/// ALAC is the only path with a source-precision override: its decoder always
/// returns full-scale-left-aligned S32, which must be narrowed back to the
/// container width recorded in the magic cookie.
fn audio_buffer_to_pcm_bytes(
    buffer: GenericAudioBufferRef,
    output_bit_depth: u16,
    alac_bit_depth: Option<u16>,
) -> Result<Vec<u8>> {
    if let (Some(_), GenericAudioBufferRef::S32(buf)) = (alac_bit_depth, &buffer) {
        return Ok(pack_alac_samples(buf, output_bit_depth));
    }

    match buffer {
        // 8-bit signed integer
        GenericAudioBufferRef::S8(buf) => {
            let mut output = Vec::with_capacity(buf.frames() * buf.spec().channels().count());
            let channels = buf.spec().channels().count();

            for frame_idx in 0..buf.frames() {
                for ch_idx in 0..channels {
                    let sample = buf.plane(ch_idx).expect("audio plane")[frame_idx];
                    output.push(sample as u8);
                }
            }
            Ok(output)
        }

        // 16-bit signed integer
        GenericAudioBufferRef::S16(buf) => {
            let mut output = Vec::with_capacity(buf.frames() * buf.spec().channels().count() * 2);
            let channels = buf.spec().channels().count();

            for frame_idx in 0..buf.frames() {
                for ch_idx in 0..channels {
                    let sample = buf.plane(ch_idx).expect("audio plane")[frame_idx];
                    output.extend_from_slice(&sample.to_le_bytes());
                }
            }
            Ok(output)
        }

        // 24-bit signed integer (stored as i32)
        GenericAudioBufferRef::S24(buf) => {
            let mut output = Vec::with_capacity(buf.frames() * buf.spec().channels().count() * 3);
            let channels = buf.spec().channels().count();

            for frame_idx in 0..buf.frames() {
                for ch_idx in 0..channels {
                    let sample = buf.plane(ch_idx).expect("audio plane")[frame_idx];
                    // i24 is a 3-byte type, convert to i32 for byte extraction
                    let sample_i32 = sample.inner();
                    let bytes = sample_i32.to_le_bytes();
                    // Write only the lower 3 bytes for 24-bit
                    output.extend_from_slice(&bytes[0..3]);
                }
            }
            Ok(output)
        }

        // 32-bit signed integer
        GenericAudioBufferRef::S32(buf) => {
            let mut output = Vec::with_capacity(buf.frames() * buf.spec().channels().count() * 4);
            let channels = buf.spec().channels().count();

            for frame_idx in 0..buf.frames() {
                for ch_idx in 0..channels {
                    let sample = buf.plane(ch_idx).expect("audio plane")[frame_idx];
                    output.extend_from_slice(&sample.to_le_bytes());
                }
            }
            Ok(output)
        }

        // 32-bit float
        GenericAudioBufferRef::F32(buf) => {
            let mut output = Vec::with_capacity(buf.frames() * buf.spec().channels().count() * 4);
            let channels = buf.spec().channels().count();

            for frame_idx in 0..buf.frames() {
                for ch_idx in 0..channels {
                    let sample = buf.plane(ch_idx).expect("audio plane")[frame_idx];
                    output.extend_from_slice(&sample.to_le_bytes());
                }
            }
            Ok(output)
        }

        // 64-bit float
        GenericAudioBufferRef::F64(buf) => {
            let mut output = Vec::with_capacity(buf.frames() * buf.spec().channels().count() * 8);
            let channels = buf.spec().channels().count();

            for frame_idx in 0..buf.frames() {
                for ch_idx in 0..channels {
                    let sample = buf.plane(ch_idx).expect("audio plane")[frame_idx];
                    output.extend_from_slice(&sample.to_le_bytes());
                }
            }
            Ok(output)
        }

        // Unsigned 8-bit
        GenericAudioBufferRef::U8(buf) => {
            let mut output = Vec::with_capacity(buf.frames() * buf.spec().channels().count());
            let channels = buf.spec().channels().count();

            for frame_idx in 0..buf.frames() {
                for ch_idx in 0..channels {
                    let sample = buf.plane(ch_idx).expect("audio plane")[frame_idx];
                    output.push(sample);
                }
            }
            Ok(output)
        }

        // Unsigned 16-bit
        GenericAudioBufferRef::U16(buf) => {
            let mut output = Vec::with_capacity(buf.frames() * buf.spec().channels().count() * 2);
            let channels = buf.spec().channels().count();

            for frame_idx in 0..buf.frames() {
                for ch_idx in 0..channels {
                    let sample = buf.plane(ch_idx).expect("audio plane")[frame_idx];
                    output.extend_from_slice(&sample.to_le_bytes());
                }
            }
            Ok(output)
        }

        // Unsigned 24-bit
        GenericAudioBufferRef::U24(buf) => {
            let mut output = Vec::with_capacity(buf.frames() * buf.spec().channels().count() * 3);
            let channels = buf.spec().channels().count();

            for frame_idx in 0..buf.frames() {
                for ch_idx in 0..channels {
                    let sample = buf.plane(ch_idx).expect("audio plane")[frame_idx];
                    // u24 is a 3-byte type, convert to u32 for byte extraction
                    let sample_u32 = sample.inner();
                    let bytes = sample_u32.to_le_bytes();
                    output.extend_from_slice(&bytes[0..3]);
                }
            }
            Ok(output)
        }

        // Unsigned 32-bit
        GenericAudioBufferRef::U32(buf) => {
            let mut output = Vec::with_capacity(buf.frames() * buf.spec().channels().count() * 4);
            let channels = buf.spec().channels().count();

            for frame_idx in 0..buf.frames() {
                for ch_idx in 0..channels {
                    let sample = buf.plane(ch_idx).expect("audio plane")[frame_idx];
                    output.extend_from_slice(&sample.to_le_bytes());
                }
            }
            Ok(output)
        }
    }
}

/// Narrow left-aligned ALAC S32 samples to the WAV container width.
///
/// Symphonia shifts the decoder's native integers up by `32 - source_bits`.
/// Shifting down by `32 - output_bits` keeps the meaningful MSBs aligned while
/// preserving 20-bit ALAC as 24-bit PCM with four zero LSBs.
fn pack_alac_samples(buf: &AudioBuffer<i32>, output_bit_depth: u16) -> Vec<u8> {
    let channels = buf.spec().channels().count();
    let bytes_per_sample = (output_bit_depth / 8) as usize;
    let shift = 32 - u32::from(output_bit_depth);
    let mut output = Vec::with_capacity(buf.frames() * channels * bytes_per_sample);

    for frame_idx in 0..buf.frames() {
        for ch_idx in 0..channels {
            let sample = buf.plane(ch_idx).expect("audio plane")[frame_idx] >> shift;
            let bytes = sample.to_le_bytes();
            output.extend_from_slice(&bytes[..bytes_per_sample]);
        }
    }
    output
}

/// Generate WAV file header
fn generate_wav_header(metadata: &AudioMetadata) -> Vec<u8> {
    let mut header = Vec::with_capacity(44);

    let byte_rate =
        metadata.sample_rate * metadata.channels as u32 * (metadata.bit_depth / 8) as u32;
    let block_align = metadata.channels * (metadata.bit_depth / 8);
    let data_size = metadata.duration_samples * block_align as u64;
    // 1 = PCM integer, 3 = IEEE float
    let audio_format: u16 = if metadata.is_float { 3 } else { 1 };

    // RIFF header
    header.extend_from_slice(b"RIFF");
    header.extend_from_slice(&((36 + data_size) as u32).to_le_bytes()); // File size - 8
    header.extend_from_slice(b"WAVE");

    // fmt chunk
    header.extend_from_slice(b"fmt ");
    header.extend_from_slice(&16u32.to_le_bytes()); // fmt chunk size
    header.extend_from_slice(&audio_format.to_le_bytes());
    header.extend_from_slice(&metadata.channels.to_le_bytes());
    header.extend_from_slice(&metadata.sample_rate.to_le_bytes());
    header.extend_from_slice(&byte_rate.to_le_bytes());
    header.extend_from_slice(&block_align.to_le_bytes());
    header.extend_from_slice(&metadata.bit_depth.to_le_bytes());

    // data chunk header
    header.extend_from_slice(b"data");
    header.extend_from_slice(&(data_size as u32).to_le_bytes());

    header
}

/// Update WAV header with actual data size after conversion
fn update_wav_header_sizes(wav_data: &mut [u8]) {
    if wav_data.len() < 44 {
        return;
    }

    let data_size = (wav_data.len() - 44) as u32;
    let file_size = (wav_data.len() - 8) as u32;

    // Update RIFF chunk size (bytes 4-7)
    wav_data[4..8].copy_from_slice(&file_size.to_le_bytes());

    // Update data chunk size (bytes 40-43)
    wav_data[40..44].copy_from_slice(&data_size.to_le_bytes());
}

#[cfg(test)]
mod tests {
    use super::*;
    use symphonia::core::audio::{layouts, AudioSpec};

    const FIXTURE_FRAMES: u64 = 512;

    fn decode_hex(hex: &str) -> Vec<u8> {
        let hex: String = hex.split_whitespace().collect();
        (0..hex.len())
            .step_by(2)
            .map(|i| u8::from_str_radix(&hex[i..i + 2], 16).unwrap())
            .collect()
    }

    fn expected_pcm(bits: u16) -> Vec<u8> {
        let mut out = Vec::new();
        for frame in 0..FIXTURE_FRAMES {
            let value: i32 = if bits == 16 {
                ((frame * 197) % 60_000) as i32 - 30_000
            } else {
                ((frame * 1739) % 16_000_000) as i32 - 8_000_000
            };
            for sample in [value, -value - 1] {
                let bytes = sample.to_le_bytes();
                out.extend_from_slice(&bytes[..(bits / 8) as usize]);
            }
        }
        out
    }

    fn alac_session(bits: u16) -> ConversionSession {
        let bytes = if bits == 16 {
            decode_hex(include_str!("../../test_fixtures/alac_ramp_16bit.m4a.hex"))
        } else {
            decode_hex(include_str!("../../test_fixtures/alac_ramp_24bit.m4a.hex"))
        };
        ConversionSession::new(bytes).unwrap()
    }

    #[test]
    fn test_wav_header_generation() {
        let metadata = AudioMetadata {
            sample_rate: 44100,
            channels: 2,
            bit_depth: 16,
            duration_samples: 44100,
            duration_seconds: 1.0,
            is_float: false,
        };

        let header = generate_wav_header(&metadata);
        assert_eq!(header.len(), 44);
        assert_eq!(&header[0..4], b"RIFF");
        assert_eq!(&header[8..12], b"WAVE");
        assert_eq!(&header[12..16], b"fmt ");
    }

    #[test]
    fn alac_preserves_16_bit_samples() {
        let mut session = alac_session(16);
        assert_eq!(session.metadata().bit_depth, 16);
        assert!(!session.metadata().is_float);
        assert_eq!(session.block_align(), 4);
        let header = session.wav_header();
        assert_eq!(u16::from_le_bytes([header[32], header[33]]), 4);
        assert_eq!(u16::from_le_bytes([header[34], header[35]]), 16);

        let pcm = session.read_pcm(0, FIXTURE_FRAMES).unwrap();
        assert_eq!(pcm, expected_pcm(16));
    }

    #[test]
    fn alac_preserves_24_bit_samples_in_converted_wav() {
        let mut session = alac_session(24);
        assert_eq!(session.metadata().bit_depth, 24);
        assert!(!session.metadata().is_float);
        assert_eq!(session.block_align(), 6);
        let header = session.wav_header();
        assert_eq!(u16::from_le_bytes([header[32], header[33]]), 6);
        assert_eq!(u16::from_le_bytes([header[34], header[35]]), 24);

        let wav = session.convert_to_wav().unwrap();
        assert_eq!(&wav[44..], expected_pcm(24));
    }

    #[test]
    fn alac_20_bit_samples_are_padded_to_24_bit_left_aligned() {
        let source = [-524_288, -1, 0, 1, 524_287, -262_144];
        let mut buffer = AudioBuffer::<i32>::new(
            AudioSpec::new(44_100, layouts::CHANNEL_LAYOUT_MONO),
            source.len(),
        );
        for &sample in &source {
            buffer.render(Some(1), &[sample << 12]);
        }

        let packed = pack_alac_samples(&buffer, 24);
        let expected: Vec<u8> = source
            .iter()
            .flat_map(|sample| {
                let padded = sample << 4;
                let bytes = padded.to_le_bytes();
                [bytes[0], bytes[1], bytes[2]]
            })
            .collect();
        assert_eq!(packed, expected);
    }
}
