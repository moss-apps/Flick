//! Listening Lab: offline, controlled A/B/X comparisons.
//!
//! Two versions of an excerpt are decoded, brought to the same output rate
//! and channel layout, loudness-matched by attenuation only, and held in
//! memory. Switching between versions happens inside the audio callback at
//! the same sample position with a short ramp, so the comparison does not
//! depend on player seek latency or buffer alignment.

use std::path::Path;
use std::sync::atomic::{AtomicU8, Ordering};
use std::sync::Arc;

use crate::audio::alac_converter::ConversionSession;
use crate::audio::decoder::remix_interleaved_channels;
use crate::audio::resampler::AudioResampler;

const LAB_CHANNELS: usize = 2;
const DECODE_CHUNK_FRAMES: u64 = 65_536;
const RESAMPLE_CHUNK_FRAMES: usize = 1024;
/// ~1.3 ms at 48 kHz. Short enough to feel instant, long enough to avoid a
/// click when the selected version changes at an arbitrary sample.
pub const LAB_RAMP_FRAMES: u32 = 64;

pub struct LabDecoded {
    pub samples: Vec<f32>,
    pub sample_rate: u32,
    pub channels: usize,
}

/// Decode a short excerpt from a standard Symphonia-supported file.
pub fn decode_excerpt(
    path: &Path,
    start_secs: f64,
    duration_secs: f64,
) -> Result<LabDecoded, String> {
    let ext = path
        .extension()
        .and_then(|e| e.to_str())
        .map(|e| e.to_ascii_lowercase())
        .unwrap_or_default();
    if matches!(ext.as_str(), "dsf" | "dff" | "wv") {
        return Err("unsupported_format".to_string());
    }

    let mut session = ConversionSession::new_from_path(path)
        .map_err(|e| format!("decode_failed: {e}"))?;
    let metadata = session.metadata().clone();
    let channels = metadata.channels as usize;
    let sample_rate = metadata.sample_rate;
    let bit_depth = metadata.bit_depth;
    if channels == 0 || sample_rate == 0 {
        return Err("invalid_audio_layout".to_string());
    }
    if !matches!(bit_depth, 16 | 24 | 32) {
        return Err("unsupported_bit_depth".to_string());
    }

    let start_frame = (start_secs.max(0.0) * sample_rate as f64).round() as u64;
    let requested_frames = (duration_secs.max(0.0) * sample_rate as f64).ceil() as u64;
    if requested_frames == 0 {
        return Err("invalid_duration".to_string());
    }
    session
        .seek_frame(start_frame)
        .map_err(|e| format!("decode_failed: {e}"))?;

    let bytes_per_sample = (bit_depth / 8) as usize;
    let mut samples: Vec<f32> = Vec::with_capacity(
        requested_frames
            .min(10_000_000)
            .saturating_mul(channels as u64) as usize,
    );
    let mut decoded_frames = 0u64;
    while decoded_frames < requested_frames {
        let want = (requested_frames - decoded_frames).min(DECODE_CHUNK_FRAMES);
        let raw = session
            .read_pcm(start_frame + decoded_frames, want)
            .map_err(|e| format!("decode_failed: {e}"))?;
        if raw.is_empty() {
            break;
        }
        let chunk_frames = raw.len() / (bytes_per_sample * channels);
        if chunk_frames == 0 {
            break;
        }
        let before = samples.len();
        decode_pcm_bytes(
            &raw[..chunk_frames * channels * bytes_per_sample],
            bit_depth,
            metadata.is_float,
            &mut samples,
        );
        let got_frames = ((samples.len() - before) / channels) as u64;
        decoded_frames += got_frames;
        if got_frames < want {
            break;
        }
    }
    if samples.is_empty() {
        return Err("empty_excerpt".to_string());
    }
    Ok(LabDecoded {
        samples,
        sample_rate,
        channels,
    })
}

fn decode_pcm_bytes(raw: &[u8], bit_depth: u16, is_float: bool, out: &mut Vec<f32>) {
    match (bit_depth, is_float) {
        (16, _) => {
            for bytes in raw.chunks_exact(2) {
                let v = i16::from_le_bytes([bytes[0], bytes[1]]);
                out.push(v as f32 / 32768.0);
            }
        }
        (24, _) => {
            for bytes in raw.chunks_exact(3) {
                let sign = if bytes[2] & 0x80 != 0 { 0xFF } else { 0x00 };
                let v = i32::from_le_bytes([bytes[0], bytes[1], bytes[2], sign]);
                out.push(v as f32 / 8_388_608.0);
            }
        }
        (32, true) => {
            for bytes in raw.chunks_exact(4) {
                out.push(f32::from_le_bytes([bytes[0], bytes[1], bytes[2], bytes[3]]));
            }
        }
        (32, false) => {
            for bytes in raw.chunks_exact(4) {
                let v = i32::from_le_bytes([bytes[0], bytes[1], bytes[2], bytes[3]]);
                out.push((v as f64 / 2_147_483_648.0) as f32);
            }
        }
        _ => {}
    }
}

/// Convert decoded samples to stereo at `target_rate` and trim to `duration`.
pub fn prepare_version(
    decoded: &LabDecoded,
    target_rate: u32,
    duration_secs: f64,
) -> Result<Vec<f32>, String> {
    let frames = decoded.samples.len() / decoded.channels.max(1);
    let interleaved: Vec<f32> = if decoded.channels == LAB_CHANNELS {
        decoded.samples.clone()
    } else {
        let mut remixed = vec![0.0f32; frames * LAB_CHANNELS];
        remix_interleaved_channels(
            &decoded.samples,
            decoded.channels,
            LAB_CHANNELS,
            &mut remixed,
        );
        remixed
    };

    let output = if decoded.sample_rate == target_rate {
        interleaved
    } else {
        resample_stereo(&interleaved, decoded.sample_rate, target_rate)?
    };

    let target_frames = (duration_secs.max(0.0) * target_rate as f64).round() as usize;
    let available_frames = output.len() / LAB_CHANNELS;
    let frames_to_keep = available_frames.min(target_frames);
    if frames_to_keep == 0 {
        return Err("empty_excerpt".to_string());
    }
    Ok(output[..frames_to_keep * LAB_CHANNELS].to_vec())
}

fn resample_stereo(
    input: &[f32],
    input_rate: u32,
    output_rate: u32,
) -> Result<Vec<f32>, String> {
    let mut resampler =
        AudioResampler::new(input_rate, output_rate, LAB_CHANNELS, RESAMPLE_CHUNK_FRAMES)?;
    let mut output = Vec::with_capacity(
        (input.len() as f64 * output_rate as f64 / input_rate as f64) as usize + 4096,
    );
    let mut scratch = vec![0.0f32; RESAMPLE_CHUNK_FRAMES * LAB_CHANNELS * 4];
    let input_chunk_samples = RESAMPLE_CHUNK_FRAMES * LAB_CHANNELS;
    for chunk in input.chunks(input_chunk_samples) {
        let written = resampler.process_interleaved(chunk, &mut scratch)?;
        output.extend_from_slice(&scratch[..written]);
        // Drain any internally queued output until process returns nothing.
        loop {
            let more = resampler.process_interleaved(&[], &mut scratch)?;
            if more == 0 {
                break;
            }
            output.extend_from_slice(&scratch[..more]);
        }
    }
    loop {
        let written = resampler.flush(&mut scratch)?;
        if written == 0 {
            break;
        }
        output.extend_from_slice(&scratch[..written]);
    }
    Ok(output)
}

// ---------------------------------------------------------------------------
// BS.1770-style loudness matching
// ---------------------------------------------------------------------------

struct Biquad {
    b0: f64,
    b1: f64,
    b2: f64,
    a1: f64,
    a2: f64,
    z1: f64,
    z2: f64,
}

impl Biquad {
    fn new(b: [f64; 3], a: [f64; 2]) -> Self {
        Self {
            b0: b[0],
            b1: b[1],
            b2: b[2],
            a1: a[0],
            a2: a[1],
            z1: 0.0,
            z2: 0.0,
        }
    }

    #[inline]
    fn process(&mut self, x: f64) -> f64 {
        let y = self.b0 * x + self.z1;
        self.z1 = self.b1 * x - self.a1 * y + self.z2;
        self.z2 = self.b2 * x - self.a2 * y;
        y
    }
}

// BS.1770-4 K-filter coefficients (designed at 48 kHz; close enough at the
// other engine rates for relative matching between two versions of the same
// excerpt).
const K_S1_B: [f64; 3] = [1.53512485958697, -2.69169618940638, 1.19839281085285];
const K_S1_A: [f64; 2] = [-1.69065929318241, 0.73248077421585];
const K_S2_B: [f64; 3] = [1.0, -2.0, 1.0];
const K_S2_A: [f64; 2] = [-1.99004745483398, 0.990072250366629];

/// Integrated loudness of an interleaved excerpt, in LUFS.
pub fn integrated_lufs(samples: &[f32], channels: usize, sample_rate: u32) -> Option<f64> {
    if channels == 0 || sample_rate == 0 {
        return None;
    }
    let total_frames = samples.len() / channels;
    if total_frames == 0 {
        return None;
    }

    // K-weight each channel once, then measure gated 400 ms blocks.
    let mut filtered: Vec<Vec<f32>> = Vec::with_capacity(channels);
    for ch in 0..channels {
        let mut s1 = Biquad::new(K_S1_B, K_S1_A);
        let mut s2 = Biquad::new(K_S2_B, K_S2_A);
        let mut plane = Vec::with_capacity(total_frames);
        for frame in 0..total_frames {
            let x = samples[frame * channels + ch] as f64;
            plane.push(s2.process(s1.process(x)) as f32);
        }
        filtered.push(plane);
    }

    let block_frames = ((sample_rate as f64 * 0.4).round() as usize).max(1);
    let hop_frames = ((sample_rate as f64 * 0.1).round() as usize).max(1);
    if total_frames < block_frames {
        return None;
    }
    let mut block_msqs: Vec<f64> = Vec::new();
    let mut start = 0usize;
    while start + block_frames <= total_frames {
        let mut sum = 0.0f64;
        for plane in &filtered {
            let mut energy = 0.0f64;
            for &v in &plane[start..start + block_frames] {
                let s = v as f64;
                energy += s * s;
            }
            sum += energy / block_frames as f64;
        }
        block_msqs.push(sum);
        start += hop_frames;
    }
    if block_msqs.is_empty() {
        return None;
    }
    let abs_gate = 10f64.powf((-70.0 + 0.691) / 10.0);
    let gated: Vec<f64> = block_msqs
        .iter()
        .filter(|&&m| m > abs_gate)
        .copied()
        .collect();
    if gated.is_empty() {
        return None;
    }
    let mean = gated.iter().sum::<f64>() / gated.len() as f64;
    let rel_gate = mean * 0.1;
    let rel_gated: Vec<f64> = gated.iter().filter(|&&m| m > rel_gate).copied().collect();
    if rel_gated.is_empty() {
        return None;
    }
    let final_mean = rel_gated.iter().sum::<f64>() / rel_gated.len() as f64;
    Some(-0.691 + 10.0 * final_mean.log10())
}

/// Attenuate the louder version to match the quieter one. Both buffers must
/// have the same length and channel layout. Boosts are never applied.
pub fn match_loudness(
    a: &mut [f32],
    b: &mut [f32],
    channels: usize,
    sample_rate: u32,
) -> (Option<f64>, f64, f64) {
    let lufs_a = integrated_lufs(a, channels, sample_rate);
    let lufs_b = integrated_lufs(b, channels, sample_rate);
    let mut gain_a_db = 0.0f64;
    let mut gain_b_db = 0.0f64;
    let mut target_lufs = None;
    if let (Some(la), Some(lb)) = (lufs_a, lufs_b) {
        let target = la.min(lb);
        gain_a_db = target - la;
        gain_b_db = target - lb;
        target_lufs = Some(target);
    }
    if gain_a_db != 0.0 {
        apply_gain(a, 10f64.powf(gain_a_db / 20.0) as f32);
    }
    if gain_b_db != 0.0 {
        apply_gain(b, 10f64.powf(gain_b_db / 20.0) as f32);
    }

    // Keep both versions under full scale; equal scaling preserves the match.
    let peak_a = peak_abs(a);
    let peak_b = peak_abs(b);
    let peak = peak_a.max(peak_b);
    if peak > 0.99 {
        let trim_db = 20.0 * (0.99f64 / peak as f64).log10();
        let trim = 10f64.powf(trim_db / 20.0) as f32;
        apply_gain(a, trim);
        apply_gain(b, trim);
        gain_a_db += trim_db;
        gain_b_db += trim_db;
        if let Some(t) = target_lufs {
            target_lufs = Some(t + trim_db);
        }
    }
    (target_lufs, gain_a_db, gain_b_db)
}

// ---------------------------------------------------------------------------
// Guided experiment transforms (prepared offline, before playback)
// ---------------------------------------------------------------------------

/// Quantize stereo samples to `bits` with deterministic TPDF dither.
pub fn quantize_tpdf(samples: &mut [f32], bits: u32) -> Result<(), String> {
    if !(4..=24).contains(&bits) {
        return Err("invalid_parameter".to_string());
    }
    let levels = (1i64 << (bits - 1)) - 1;
    let step = 1.0 / levels as f64;
    let mut rng = 0x9e3779b97f4a7c15u64;
    let mut next = || {
        rng ^= rng << 13;
        rng ^= rng >> 7;
        rng ^= rng << 17;
        ((rng >> 11) as f64) / ((1u64 << 53) as f64)
    };
    for s in samples {
        let dither = (next() - next()) * step;
        let v = ((*s as f64 + dither) / step).round() * step;
        *s = v.clamp(-1.0, 1.0) as f32;
    }
    Ok(())
}

/// Reduce a stereo excerpt to `target_rate` and back, preserving frame count.
pub fn reduce_sample_rate(
    samples: &[f32],
    engine_rate: u32,
    target_rate: u32,
) -> Result<Vec<f32>, String> {
    if target_rate == 0 || target_rate >= engine_rate {
        return Err("invalid_parameter".to_string());
    }
    let down = resample_stereo(samples, engine_rate, target_rate)?;
    let up = resample_stereo(&down, target_rate, engine_rate)?;
    Ok(fit_length(up, samples.len()))
}

/// Apply a subtle low-shelf EQ boost (parameter is gain in dB) at the engine rate.
pub fn apply_lab_eq(samples: &mut [f32], sample_rate: u32, gain_db: f32) -> Result<(), String> {
    if !gain_db.is_finite() || gain_db.abs() > 12.0 {
        return Err("invalid_parameter".to_string());
    }
    use crate::audio::equalizer::{EqBandSpec, EqBandType, Equalizer};
    let mut eq = Equalizer::new();
    let specs = [EqBandSpec {
        band_type: EqBandType::LowShelf,
        freq_hz: 120.0,
        gain_db,
        q: 0.707,
    }];
    eq.set(true, 0.0, &specs, sample_rate);
    eq.process(samples, LAB_CHANNELS);
    Ok(())
}

/// Encode and decode a stereo excerpt through Opus at 48 kHz. `bitrate_kbps`
/// is the encoder target; the returned buffer keeps the original frame count.
#[cfg(feature = "native_audio")]
pub fn opus_roundtrip(samples: &[f32], engine_rate: u32, bitrate_kbps: u32) -> Result<Vec<f32>, String> {
    use opus_sys::{Channels, Decoder, Encoder};
    const OPUS_RATE: u32 = 48_000;
    const OPUS_APPLICATION_AUDIO: i32 = 2049;
    const FRAME_FRAMES: usize = 960; // 20 ms at 48 kHz
    if !(8..=512).contains(&bitrate_kbps) {
        return Err("invalid_parameter".to_string());
    }
    let source = if engine_rate == OPUS_RATE {
        samples.to_vec()
    } else {
        resample_stereo(samples, engine_rate, OPUS_RATE)?
    };
    let source_frames = source.len() / LAB_CHANNELS;
    let padded_frames = ((source_frames + FRAME_FRAMES - 1) / FRAME_FRAMES) * FRAME_FRAMES;
    if padded_frames == 0 {
        return Err("empty_excerpt".to_string());
    }
    let mut padded = vec![0.0f32; padded_frames * LAB_CHANNELS];
    padded[..source.len()].copy_from_slice(&source);

    let mut encoder = Encoder::new(OPUS_RATE, Channels::Stereo, OPUS_APPLICATION_AUDIO)
        .map_err(|_| "opus_encoder_failed".to_string())?;
    encoder
        .set_bitrate((bitrate_kbps * 1000) as i32)
        .map_err(|_| "opus_encoder_failed".to_string())?;
    let _ = encoder.set_complexity(10);
    let lookahead = encoder.lookahead().unwrap_or(0).max(0) as usize;

    let mut decoder =
        Decoder::new(OPUS_RATE, Channels::Stereo).map_err(|_| "opus_decoder_failed".to_string())?;
    let mut packets: Vec<Vec<u8>> = Vec::with_capacity(padded_frames / FRAME_FRAMES);
    let mut packet = vec![0u8; 4000];
    for frame in 0..padded_frames / FRAME_FRAMES {
        let start = frame * FRAME_FRAMES * LAB_CHANNELS;
        let input = &padded[start..start + FRAME_FRAMES * LAB_CHANNELS];
        let len = encoder
            .encode_float(input, FRAME_FRAMES, &mut packet)
            .map_err(|_| "opus_encode_failed".to_string())?;
        packets.push(packet[..len].to_vec());
    }
    drop(encoder);

    let mut decoded = vec![0.0f32; padded_frames * LAB_CHANNELS];
    let mut decoded_frames = 0usize;
    for pkt in &packets {
        let start = decoded_frames * LAB_CHANNELS;
        let out = &mut decoded[start..];
        let written = decoder
            .decode_float(pkt, out, false)
            .map_err(|_| "opus_decode_failed".to_string())?;
        decoded_frames += written / LAB_CHANNELS;
    }
    let start = lookahead * LAB_CHANNELS;
    let end = (start + source.len()).min(decoded.len());
    let trimmed = decoded[start..end].to_vec();
    let result = if engine_rate == OPUS_RATE {
        trimmed
    } else {
        resample_stereo(&trimmed, OPUS_RATE, engine_rate)?
    };
    Ok(fit_length(result, samples.len()))
}

fn fit_length(mut samples: Vec<f32>, target_len: usize) -> Vec<f32> {
    if samples.len() >= target_len {
        samples.truncate(target_len);
    } else {
        samples.resize(target_len, 0.0);
    }
    samples
}

/// Attenuate B by a fixed amount without matching loudness. Callers apply
/// shared peak protection afterwards.
pub fn bias_loudness(b: &mut [f32], attenuation_db: f32) -> Result<f64, String> {
    if !attenuation_db.is_finite() || !(0.0..=12.0).contains(&attenuation_db) {
        return Err("invalid_parameter".to_string());
    }
    let gain_b = -attenuation_db as f64;
    apply_gain(b, 10f64.powf(gain_b / 20.0) as f32);
    Ok(gain_b)
}

/// Simple shared peak trim for prepared buffers (used by loudness bias).
pub fn protect_peak(a: &mut [f32], b: &mut [f32]) -> f64 {
    let peak = peak_abs(a).max(peak_abs(b));
    if peak > 0.99 {
        let trim_db = 20.0 * (0.99f64 / peak as f64).log10();
        let trim = 10f64.powf(trim_db / 20.0) as f32;
        apply_gain(a, trim);
        apply_gain(b, trim);
        trim_db
    } else {
        0.0
    }
}

fn apply_gain(samples: &mut [f32], gain: f32) {
    if gain == 1.0 {
        return;
    }
    for s in samples {
        *s *= gain;
    }
}

fn peak_abs(samples: &[f32]) -> f32 {
    samples
        .iter()
        .fold(0.0f32, |peak, &s| if s.abs() > peak { s.abs() } else { peak })
}

// ---------------------------------------------------------------------------
// Sample-accurate playback source
// ---------------------------------------------------------------------------

pub struct LabPlayback {
    versions: [Arc<Vec<f32>>; 2],
    selector: Arc<AtomicU8>,
    channels: usize,
    total_frames: u64,
    position_frames: u64,
    active_version: usize,
    previous_version: usize,
    ramp_pos: u32,
}

impl LabPlayback {
    pub fn new(
        versions: [Arc<Vec<f32>>; 2],
        selector: Arc<AtomicU8>,
        channels: usize,
    ) -> Self {
        let active = selector.load(Ordering::Relaxed).min(1) as usize;
        let frames_a = versions[0].len() / channels.max(1);
        let frames_b = versions[1].len() / channels.max(1);
        Self {
            versions,
            selector,
            channels,
            total_frames: frames_a.min(frames_b) as u64,
            position_frames: 0,
            active_version: active,
            previous_version: active,
            ramp_pos: LAB_RAMP_FRAMES,
        }
    }

    pub fn total_frames(&self) -> u64 {
        self.total_frames
    }

    pub fn is_finished(&self) -> bool {
        self.position_frames >= self.total_frames
    }

    /// Render interleaved stereo frames into `out`. Real-time safe: no
    /// allocation, no locking.
    pub fn read_into(&mut self, out: &mut [f32]) -> usize {
        if self.is_finished() || self.channels == 0 {
            return 0;
        }
        let frames_capacity = out.len() / self.channels;
        let mut written_frames = 0usize;
        while written_frames < frames_capacity && self.position_frames < self.total_frames {
            let selected = self.selector.load(Ordering::Relaxed).min(1) as usize;
            if selected != self.active_version {
                self.previous_version = self.active_version;
                self.active_version = selected;
                self.ramp_pos = 0;
            }
            let sample_index = (self.position_frames as usize) * self.channels;
            let out_index = written_frames * self.channels;
            if self.previous_version != self.active_version
                && self.ramp_pos < LAB_RAMP_FRAMES
            {
                let t = (self.ramp_pos as f32 + 1.0) / (LAB_RAMP_FRAMES as f32 + 1.0);
                let old = &self.versions[self.previous_version];
                let new = &self.versions[self.active_version];
                for ch in 0..self.channels {
                    let a = old[sample_index + ch];
                    let b = new[sample_index + ch];
                    out[out_index + ch] = a + (b - a) * t;
                }
                self.ramp_pos += 1;
            } else {
                let active = &self.versions[self.active_version];
                out[out_index..out_index + self.channels]
                    .copy_from_slice(&active[sample_index..sample_index + self.channels]);
            }
            self.position_frames += 1;
            written_frames += 1;
        }
        written_frames * self.channels
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn mono_tone(rate: u32, freq: f32, amp: f32, frames: usize) -> Vec<f32> {
        (0..frames)
            .flat_map(|i| {
                let v = (2.0 * std::f32::consts::PI * freq * i as f32 / rate as f32).sin() * amp;
                [v, v]
            })
            .collect()
    }

    #[test]
    fn loudness_match_attenuates_louder_version_only() {
        let rate = 48_000;
        let mut a = mono_tone(rate, 1000.0, 0.5, rate as usize);
        let mut b = mono_tone(rate, 1000.0, 0.25, rate as usize);
        let (target, gain_a, gain_b) = match_loudness(&mut a, &mut b, 2, rate);
        assert!(target.is_some());
        assert!(gain_a < -5.5 && gain_a > -6.5, "gain_a={gain_a}");
        assert!(gain_b.abs() < 0.001, "gain_b={gain_b}");
        assert!((peak_abs(&a) - peak_abs(&b)).abs() < 0.01);
    }

    #[test]
    fn lab_playback_switches_versions_at_same_position_with_ramp() {
        let a = Arc::new(vec![0.25f32; 400]);
        let b = Arc::new(vec![-0.25f32; 400]);
        let selector = Arc::new(AtomicU8::new(0));
        let mut playback = LabPlayback::new([a, b], selector.clone(), 2);
        let mut out = [0.0f32; 8];
        assert_eq!(playback.read_into(&mut out), 8);
        assert!(out.iter().all(|&v| v == 0.25));

        selector.store(1, Ordering::Relaxed);
        let mut ramp_out = [0.0f32; 16];
        assert_eq!(playback.read_into(&mut ramp_out), 16);
        assert!(ramp_out[0] < 0.25 && ramp_out[0] > ramp_out[14]);

        let mut rest = vec![0.0f32; 512];
        let written = playback.read_into(&mut rest);
        assert_eq!(written, 376);
        assert!(rest[112..376].iter().all(|&v| v == -0.25));
        assert!(playback.is_finished());
    }

    #[test]
    fn dither_quantize_stays_in_range_and_validates_bits() {
        let mut samples = mono_tone(48_000, 440.0, 0.8, 4_800);
        quantize_tpdf(&mut samples, 16).unwrap();
        assert!(samples.iter().all(|s| s.is_finite() && s.abs() <= 1.0));
        assert!(quantize_tpdf(&mut samples, 2).is_err());
        assert!(quantize_tpdf(&mut samples, 32).is_err());
    }

    #[test]
    fn sample_rate_reduction_keeps_length_and_rejects_bad_targets() {
        let samples = mono_tone(96_000, 1_000.0, 0.5, 9_600);
        assert!(reduce_sample_rate(&samples, 96_000, 96_000).is_err());
        assert!(reduce_sample_rate(&samples, 96_000, 0).is_err());
        let reduced = reduce_sample_rate(&samples, 96_000, 48_000).unwrap();
        assert_eq!(reduced.len(), samples.len());
        assert!(reduced.iter().all(|s| s.is_finite()));
    }

    #[test]
    fn lab_eq_boosts_low_shelf_and_validates_gain() {
        let rate = 48_000;
        let original = mono_tone(rate, 60.0, 0.2, 4_800);
        let mut boosted = original.clone();
        apply_lab_eq(&mut boosted, rate, 6.0).unwrap();
        let peak = |v: &[f32]| v.iter().fold(0.0f32, |m, x| m.max(x.abs()));
        assert!(peak(&boosted) > peak(&original));
        assert!(apply_lab_eq(&mut boosted, rate, 30.0).is_err());
    }

    #[test]
    fn loudness_bias_attenuates_b_and_peak_protection_trims_both() {
        let mut b = mono_tone(48_000, 1_000.0, 0.5, 1_000);
        let original_peak = b.iter().fold(0.0f32, |m, x| m.max(x.abs()));
        let gain = bias_loudness(&mut b, 6.0).unwrap();
        assert!((gain + 6.0).abs() < 1e-6);
        assert!(b.iter().fold(0.0f32, |m, x| m.max(x.abs())) < original_peak);

        let mut a = vec![1.0f32; 8];
        let mut b = vec![-1.0f32; 8];
        let trim = protect_peak(&mut a, &mut b);
        assert!(trim < 0.0);
        assert!(a.iter().all(|s| s.abs() <= 0.99));
        assert!(b.iter().all(|s| s.abs() <= 0.99));
    }

    #[cfg(feature = "native_audio")]
    #[test]
    fn opus_roundtrip_keeps_length_and_signal_finite() {
        let samples = mono_tone(96_000, 1_000.0, 0.3, 19_200);
        assert!(opus_roundtrip(&samples, 96_000, 4).is_err());
        let encoded = opus_roundtrip(&samples, 96_000, 128).unwrap();
        assert_eq!(encoded.len(), samples.len());
        assert!(encoded.iter().all(|s| s.is_finite()));
        let peak = encoded.iter().fold(0.0f32, |m, x| m.max(x.abs()));
        assert!(peak > 0.05, "peak={peak}");
    }

    #[test]
    fn lab_playback_stops_at_exact_frame_count() {
        let a = Arc::new(vec![0.1f32; 12]);
        let b = Arc::new(vec![0.2f32; 12]);
        let mut playback = LabPlayback::new([a, b], Arc::new(AtomicU8::new(0)), 2);
        assert_eq!(playback.total_frames(), 6);
        let mut out = [1.0f32; 32];
        assert_eq!(playback.read_into(&mut out), 12);
        assert!(playback.is_finished());
        assert_eq!(playback.read_into(&mut out), 0);
    }
}
