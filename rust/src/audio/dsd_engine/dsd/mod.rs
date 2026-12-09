pub mod coefficients;
pub mod dop;

use anyhow::{bail, Result};

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DsdOutputMode {
    PcmDecimation,
    Dop,
    Native,
    Auto,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DsdRate {
    Dsd64,
    Dsd128,
    Dsd256,
    Dsd512,
    Dsd1024,
    Dsd2048,
}

impl DsdRate {
    /// Highest PCM rate the software DSD decimator targets. Rates above this
    /// (352.8/705.6 kHz) are expensive and poorly supported by Android output
    /// paths; the output chain resamples from this rate when necessary.
    pub const MAX_PCM_TARGET: u32 = 176_400;

    pub fn sample_rate(&self) -> u32 {
        match self {
            Self::Dsd64 => 2_822_400,
            Self::Dsd128 => 5_644_800,
            Self::Dsd256 => 11_289_600,
            Self::Dsd512 => 22_579_200,
            Self::Dsd1024 => 45_158_400,
            Self::Dsd2048 => 90_316_800,
        }
    }

    pub fn from_sample_rate(rate: u32) -> Option<Self> {
        match rate {
            2_822_400 => Some(Self::Dsd64),
            5_644_800 => Some(Self::Dsd128),
            11_289_600 => Some(Self::Dsd256),
            22_579_200 => Some(Self::Dsd512),
            45_158_400 => Some(Self::Dsd1024),
            90_316_800 => Some(Self::Dsd2048),
            _ => None,
        }
    }

    pub fn byte_rate(&self) -> u32 {
        self.sample_rate() / 8
    }

    /// True when `rate` is one of the transport clocks this source rate can
    /// legitimately use: the native byte stream, its DoP carrier, or the
    /// 32-bit-slot native wire clock. Used only while a DSD track is active;
    /// never as a general PCM plausibility ceiling.
    pub fn is_transport_rate(&self, rate: u32) -> bool {
        rate == self.byte_rate()
            || rate == self.dop_carrier_rate()
            || rate == self.sample_rate() / 32
    }

    pub fn dop_carrier_rate(&self) -> u32 {
        match self {
            Self::Dsd64 => 176_400,
            Self::Dsd128 => 352_800,
            Self::Dsd256 => 705_600,
            Self::Dsd512 => 1_411_200,
            Self::Dsd1024 => 2_822_400,
            Self::Dsd2048 => 5_644_800,
        }
    }

    pub fn dop_bits_per_frame(&self) -> u8 {
        // Standard DoP always carries 16 DSD bits plus an eight-bit marker.
        // A 32-bit PCM container adds padding, not another DSD byte.
        24
    }

    pub fn dsd_bytes_per_channel_per_dop_frame(&self) -> usize {
        ((self.dop_bits_per_frame() - 8) / 8) as usize
    }

    pub fn pcm_decimation_targets(&self) -> &'static [u32] {
        static DSD64: &[u32] = &[176_400, 88_200, 44_100];
        static DSD128: &[u32] = &[352_800, 176_400, 88_200, 44_100];
        static DSD256: &[u32] = &[705_600, 352_800, 176_400, 88_200];
        static DSD512: &[u32] = &[705_600, 352_800, 176_400, 88_200];
        static DSD1024: &[u32] = &[705_600, 352_800, 176_400, 88_200];
        static DSD2048: &[u32] = &[705_600, 352_800, 176_400, 88_200];
        match self {
            Self::Dsd64 => DSD64,
            Self::Dsd128 => DSD128,
            Self::Dsd256 => DSD256,
            Self::Dsd512 => DSD512,
            Self::Dsd1024 => DSD1024,
            Self::Dsd2048 => DSD2048,
        }
    }

    pub fn best_pcm_target(&self, engine_rate: u32) -> u32 {
        let targets = self.pcm_decimation_targets();
        let ceiling = if engine_rate == 0 {
            Self::MAX_PCM_TARGET
        } else {
            engine_rate.min(Self::MAX_PCM_TARGET)
        };

        // Targets are ordered highest-first. Match the engine exactly when
        // possible, otherwise use the highest family rate that fits below it.
        // The DoP carrier is deliberately ignored: it is a wire-format rate,
        // not a requirement for PCM decimation, and its 352.8/705.6 kHz values
        // make the decimator run far above what managed Android outputs need.
        if let Some(&target) = targets.iter().find(|&&target| target <= ceiling) {
            return target;
        }

        // Engine rate is below the 44.1 kHz family: decode at the lowest
        // family rate and let the output chain resample down.
        targets.last().copied().unwrap_or(44_100)
    }
}

pub fn resolve_dsd_pcm_sample_rate(dsd_rate: DsdRate, engine_rate: u32) -> u32 {
    dsd_rate.best_pcm_target(engine_rate)
}

/// Result of planning a PCM decimation seek.
///
/// The decoder must start at `seek_sample` so the FIR has enough real history
/// at the requested target, then the producer drops `discard_frames` output
/// frames before exposing audio to the ring buffer.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct PcmSeekPlan {
    pub seek_sample: u64,
    pub discard_frames: u64,
}

pub struct DsdDecimationPipeline {
    dsd_rate: DsdRate,
    target_pcm_rate: u32,
    channels: usize,
    /// Reverse each byte before the MSB-first bit walk. DSF stores
    /// LSB-first by default; the decimator consumes MSB-first, so the
    /// bytes must be flipped to read the stream in its original order.
    reverse_bits: bool,
    cic_decimation: usize,
    stage2_decimation: usize,
    total_decimation: usize,
    /// Combined CIC + FIR group delay, expressed in output PCM frames.
    group_delay_frames: f64,
    /// Whole output frames discarded at startup to align the stream.
    leading_trim_frames: usize,
    /// CIC bit phase carried across `process_bytes` calls.
    cic_bit_phase: usize,
    cic_int_c: Vec<i64>,
    cic_int_f: Vec<f64>,
    cic_comb_c: Vec<i64>,
    cic_comb_f: Vec<f64>,
    /// Per-channel FIR history, duplicated back-to-back so the active window
    /// is always contiguous. Avoids rotating a 512-tap buffer per input sample.
    fir_state: Vec<Vec<f64>>,
    fir_pos: Vec<usize>,
    /// Reversed (oldest-first) and normalization-scaled FIR coefficients.
    stage2_coeffs: Vec<f64>,
    cic_buffer: Vec<f64>,
    /// Completed CIC samples waiting for a full stage-2 group.
    stage2_pending: Vec<Vec<f64>>,
    channel_buffers: Vec<Vec<f32>>,
    /// Number of FIR output frames generated before leading trim was applied.
    internal_frames: u64,
    flushed: bool,
}

impl DsdDecimationPipeline {
    const CIC_ORDER: usize = 3;
    const FIXED_FIR_TAPS: usize = 512;
    const MAX_CIC_DECIMATION: usize = 4;
    const AUDIO_BAND_HZ: u32 = 18_000;

    pub fn new(
        dsd_rate: DsdRate,
        target_pcm_rate: u32,
        channels: usize,
        reverse_bits: bool,
    ) -> Result<Self> {
        if channels == 0 {
            bail!("DSD decimation requires at least one channel");
        }
        if target_pcm_rate == 0 {
            bail!("DSD PCM target rate must be nonzero");
        }
        if dsd_rate.sample_rate() % target_pcm_rate != 0 {
            bail!(
                "DSD rate {} is not an integer multiple of target PCM rate {}",
                dsd_rate.sample_rate(),
                target_pcm_rate
            );
        }

        let total_decimation = (dsd_rate.sample_rate() / target_pcm_rate) as usize;
        if total_decimation == 0 {
            bail!("DSD PCM decimation factor must be nonzero");
        }
        let cic_decimation = Self::compute_cic_decimation(total_decimation);
        if cic_decimation == 0 || total_decimation % cic_decimation != 0 {
            bail!(
                "DSD PCM decimation factor {} is not divisible by CIC factor {}",
                total_decimation,
                cic_decimation
            );
        }
        let stage2_decimation = total_decimation / cic_decimation;
        if stage2_decimation == 0 {
            bail!("DSD PCM stage-2 decimation factor must be nonzero");
        }

        let intermediate_rate = dsd_rate.sample_rate() / cic_decimation as u32;
        let cutoff = Self::AUDIO_BAND_HZ.min(intermediate_rate / 2);
        let mut stage2_coeffs = coefficients::generate_sinc_filter(
            Self::FIXED_FIR_TAPS,
            cutoff as f64 / intermediate_rate as f64,
            coefficients::WindowFunction::Kaiser { beta: 10.0 },
        );
        // The contiguous FIR window runs oldest -> newest. Reverse the
        // canonical newest-first taps to match it, and fold the CIC gain
        // normalization into the taps so the hot path needs only one dot
        // product per output sample.
        stage2_coeffs.reverse();
        let norm = 1.0 / (cic_decimation as f64).powi(Self::CIC_ORDER as i32);
        for coeff in &mut stage2_coeffs {
            *coeff *= norm;
        }

        let group_delay_frames =
            Self::compute_group_delay_frames(total_decimation, cic_decimation);
        let leading_trim_frames = group_delay_frames.round().max(0.0) as usize;

        Ok(Self {
            dsd_rate,
            target_pcm_rate,
            channels,
            reverse_bits,
            cic_decimation,
            stage2_decimation,
            total_decimation,
            group_delay_frames,
            leading_trim_frames,
            cic_bit_phase: 0,
            cic_int_c: vec![0; channels * Self::CIC_ORDER],
            cic_int_f: vec![0.0; channels * Self::CIC_ORDER],
            cic_comb_c: vec![0; channels * Self::CIC_ORDER],
            cic_comb_f: vec![0.0; channels * Self::CIC_ORDER],
            fir_state: vec![vec![0.0; Self::FIXED_FIR_TAPS * 2]; channels],
            fir_pos: vec![0; channels],
            stage2_coeffs,
            cic_buffer: Vec::new(),
            stage2_pending: vec![Vec::new(); channels],
            channel_buffers: vec![Vec::new(); channels],
            internal_frames: 0,
            flushed: false,
        })
    }

    fn compute_cic_decimation(total_decimation: usize) -> usize {
        let mut best = 1usize;
        for factor in (1..=Self::MAX_CIC_DECIMATION).rev() {
            if total_decimation % factor == 0 {
                best = factor;
                break;
            }
        }
        best
    }

    /// Combined group delay of the CIC and FIR stages, in output frames.
    ///
    /// The CIC runs in source-bit time (`CIC_ORDER * (M-1)/2` bits) and the
    /// 512-tap FIR runs in CIC-sample time. After the stage-2 decimation, the
    /// first FIR output is produced after a complete stage-2 group, which
    /// contributes the `- (total - 1)` term.
    fn compute_group_delay_frames(total_decimation: usize, cic_decimation: usize) -> f64 {
        let fir_delay_bits =
            cic_decimation as f64 * (Self::FIXED_FIR_TAPS as f64 - 1.0) / 2.0;
        let cic_delay_bits = Self::CIC_ORDER as f64 * (cic_decimation as f64 - 1.0) / 2.0;
        (fir_delay_bits + cic_delay_bits - (total_decimation as f64 - 1.0))
            / total_decimation as f64
    }

    fn filter_warmup_frames(&self) -> usize {
        let cic_delay_samples = (Self::CIC_ORDER * (self.cic_decimation - 1))
            .div_ceil(2 * self.cic_decimation);
        (Self::FIXED_FIR_TAPS + cic_delay_samples).div_ceil(self.stage2_decimation)
    }

    pub fn target_pcm_rate(&self) -> u32 {
        self.target_pcm_rate
    }

    pub fn dsd_rate(&self) -> DsdRate {
        self.dsd_rate
    }

    pub fn stage2_decimation(&self) -> usize {
        self.stage2_decimation
    }

    pub fn total_decimation(&self) -> usize {
        self.total_decimation
    }

    pub fn group_delay_frames(&self) -> f64 {
        self.group_delay_frames
    }

    pub fn leading_trim_frames(&self) -> usize {
        self.leading_trim_frames
    }

    /// Plan a seek that preserves enough source history for the FIR.
    ///
    /// `target_sample` is a DSD bit position (per channel), matching the
    /// decoder's `seek` units. `total_samples` is the source length in the
    /// same units.
    pub fn plan_pcm_seek(&self, target_sample: u64, total_samples: u64) -> PcmSeekPlan {
        let target = target_sample.min(total_samples);
        let pre_roll_frames =
            self.filter_warmup_frames().saturating_sub(self.leading_trim_frames);
        let pre_roll_bits = pre_roll_frames as u64 * self.total_decimation as u64;
        let seek_sample = target.saturating_sub(pre_roll_bits) & !7u64;
        let discard_frames = (target - seek_sample) / self.total_decimation as u64;

        PcmSeekPlan {
            seek_sample,
            discard_frames,
        }
    }

    fn cic_normalization(&self) -> f64 {
        1.0 / (self.cic_decimation as f64).powi(Self::CIC_ORDER as i32)
    }

    #[inline]
    fn dot_product(history: &[f64], coeffs: &[f64]) -> f64 {
        debug_assert_eq!(history.len(), coeffs.len());

        // Four independent accumulators give the CPU enough instruction-level
        // parallelism without reassociating floating-point math.
        let mut acc0 = 0.0f64;
        let mut acc1 = 0.0f64;
        let mut acc2 = 0.0f64;
        let mut acc3 = 0.0f64;
        let mut i = 0usize;
        while i + 4 <= history.len() {
            acc0 += history[i] * coeffs[i];
            acc1 += history[i + 1] * coeffs[i + 1];
            acc2 += history[i + 2] * coeffs[i + 2];
            acc3 += history[i + 3] * coeffs[i + 3];
            i += 4;
        }
        while i < history.len() {
            acc0 += history[i] * coeffs[i];
            i += 1;
        }
        (acc0 + acc1) + (acc2 + acc3)
    }

    pub fn process_bytes(
        &mut self,
        dsd_bytes: &[u8],
        channel_data_offsets: &[usize],
        output: &mut Vec<f32>,
    ) -> Result<()> {
        output.clear();

        if self.flushed {
            bail!("DSD decimation pipeline cannot process after flush");
        }
        if dsd_bytes.len() % self.channels != 0 {
            bail!(
                "DSD input length {} is not divisible by {} channels",
                dsd_bytes.len(),
                self.channels
            );
        }
        if channel_data_offsets.len() != self.channels {
            bail!(
                "DSD channel offset count {} does not match {} channels",
                channel_data_offsets.len(),
                self.channels
            );
        }

        let bytes_per_channel_block = dsd_bytes.len() / self.channels;
        if bytes_per_channel_block == 0 {
            return Ok(());
        }

        let bits_per_channel = bytes_per_channel_block * 8;
        let start_phase = self.cic_bit_phase;
        let cic_out_count = (start_phase + bits_per_channel) / self.cic_decimation;
        let stage2_decimation = self.stage2_decimation;

        for &ch_offset in channel_data_offsets {
            let end = ch_offset
                .checked_add(bytes_per_channel_block)
                .ok_or_else(|| anyhow::anyhow!("DSD channel offset overflow"))?;
            if end > dsd_bytes.len() {
                bail!(
                    "DSD channel block [{}, {}) exceeds input length {}",
                    ch_offset,
                    end,
                    dsd_bytes.len()
                );
            }
        }

        let mut cic_buffer = std::mem::take(&mut self.cic_buffer);
        cic_buffer.resize(cic_out_count, 0.0);
        let norm = self.cic_normalization();

        for ch in 0..self.channels {
            let ch_offset = channel_data_offsets[ch];
            let ch_bytes = &dsd_bytes[ch_offset..ch_offset + bytes_per_channel_block];

            self.run_cic_stage(ch, ch_bytes, start_phase, &mut cic_buffer);

            let coeffs = &self.stage2_coeffs;
            let pending = &mut self.stage2_pending[ch];
            let fir_state = &mut self.fir_state[ch];
            let fir_pos = &mut self.fir_pos[ch];
            let mut pos = *fir_pos;
            let ch_output = &mut self.channel_buffers[ch];
            ch_output.clear();

            let mut cic_idx = 0usize;
            while cic_idx < cic_buffer.len() {
                let take = (stage2_decimation - pending.len())
                    .min(cic_buffer.len() - cic_idx);
                if take == 0 {
                    debug_assert!(false, "stage-2 pending buffer reached a full group");
                    break;
                }
                pending.extend_from_slice(&cic_buffer[cic_idx..cic_idx + take]);
                cic_idx += take;
                if pending.len() < stage2_decimation {
                    break;
                }

                for &sample in pending.iter() {
                    fir_state[pos] = sample;
                    fir_state[pos + Self::FIXED_FIR_TAPS] = sample;
                    pos += 1;
                    if pos == Self::FIXED_FIR_TAPS {
                        pos = 0;
                    }
                }
                pending.clear();

                // `pos` now points at the oldest of the last 512 samples; the
                // mirrored buffer makes that window contiguous for the dot
                // product instead of shifting the whole history every sample.
                let window = &fir_state[pos..pos + Self::FIXED_FIR_TAPS];
                ch_output.push(Self::dot_product(window, coeffs) as f32);
            }
            *fir_pos = pos;
        }

        self.cic_bit_phase = (start_phase + bits_per_channel) % self.cic_decimation;
        self.cic_buffer = cic_buffer;

        let frames = self.channel_buffers.first().map_or(0, |c| c.len());
        debug_assert!(self
            .channel_buffers
            .iter()
            .all(|channel| channel.len() == frames));

        let frames_before = self.internal_frames.min(usize::MAX as u64) as usize;
        let skip = self
            .leading_trim_frames
            .saturating_sub(frames_before)
            .min(frames);
        self.internal_frames = self
            .internal_frames
            .saturating_add(frames as u64);

        output.reserve((frames - skip).saturating_mul(self.channels));
        for i in skip..frames {
            for ch in 0..self.channels {
                output.push(self.channel_buffers[ch][i]);
            }
        }

        if log::log_enabled!(log::Level::Debug) && !output.is_empty() {
            let peak = output.iter().map(|s| s.abs()).fold(0.0f32, f32::max);
            log::debug!(
                "[DSD-PCM] dsd={:?} target={} cic_dec={} s2_dec={} norm={:.6} trim={} delay={:.4} peak={:.4} frames={}",
                self.dsd_rate,
                self.target_pcm_rate,
                self.cic_decimation,
                stage2_decimation,
                norm,
                self.leading_trim_frames,
                self.group_delay_frames,
                peak,
                frames,
            );
        }

        Ok(())
    }

    /// Drain the FIR tail at end-of-stream.
    ///
    /// The last partial stage-2 group is completed with zeros at the
    /// stage-2 input. Do not append `0x00` DSD bytes: those are a constant
    /// -1 signal, not silence.
    pub fn flush(&mut self, output: &mut Vec<f32>) {
        output.clear();
        if self.flushed {
            return;
        }
        self.flushed = true;

        let stage2_decimation = self.stage2_decimation;
        let trim = self.leading_trim_frames;
        if trim == 0 {
            return;
        }

        let coeffs = &self.stage2_coeffs;
        for ch in 0..self.channels {
            let pending = &mut self.stage2_pending[ch];
            let fir_state = &mut self.fir_state[ch];
            let fir_pos = &mut self.fir_pos[ch];
            let mut pos = *fir_pos;
            let ch_output = &mut self.channel_buffers[ch];
            ch_output.clear();
            ch_output.reserve(trim);

            for &sample in pending.iter() {
                fir_state[pos] = sample;
                fir_state[pos + Self::FIXED_FIR_TAPS] = sample;
                pos += 1;
                if pos == Self::FIXED_FIR_TAPS {
                    pos = 0;
                }
            }
            let pending_len = pending.len();
            pending.clear();
            for _ in pending_len..stage2_decimation {
                fir_state[pos] = 0.0;
                fir_state[pos + Self::FIXED_FIR_TAPS] = 0.0;
                pos += 1;
                if pos == Self::FIXED_FIR_TAPS {
                    pos = 0;
                }
            }

            let window = &fir_state[pos..pos + Self::FIXED_FIR_TAPS];
            ch_output.push(Self::dot_product(window, coeffs) as f32);

            for _ in 1..trim {
                for _ in 0..stage2_decimation {
                    fir_state[pos] = 0.0;
                    fir_state[pos + Self::FIXED_FIR_TAPS] = 0.0;
                    pos += 1;
                    if pos == Self::FIXED_FIR_TAPS {
                        pos = 0;
                    }
                }
                let window = &fir_state[pos..pos + Self::FIXED_FIR_TAPS];
                ch_output.push(Self::dot_product(window, coeffs) as f32);
            }

            *fir_pos = pos;
        }

        let frames = self.channel_buffers.first().map_or(0, |c| c.len());
        debug_assert!(self
            .channel_buffers
            .iter()
            .all(|channel| channel.len() == frames));

        let frames_before = self.internal_frames.min(usize::MAX as u64) as usize;
        let skip = trim.saturating_sub(frames_before).min(frames);
        self.internal_frames = self.internal_frames.saturating_add(frames as u64);

        output.reserve((frames - skip).saturating_mul(self.channels));
        for i in skip..frames {
            for ch in 0..self.channels {
                output.push(self.channel_buffers[ch][i]);
            }
        }
    }

    #[inline]
    fn add_f64(c: &mut i64, f: &mut f64, rhs: f64) {
        let full = *f + rhs;
        let carry = full.trunc();
        *c += carry as i64;
        *f = full - carry;
    }

    #[inline]
    fn add_pair(c: &mut i64, f: &mut f64, rhs_c: i64, rhs_f: f64) {
        *c += rhs_c;
        let full = *f + rhs_f;
        let carry = full.trunc();
        *c += carry as i64;
        *f = full - carry;
    }

    #[inline]
    fn sub_pair(c: &mut i64, f: &mut f64, rhs_c: i64, rhs_f: f64) {
        *c -= rhs_c;
        let full = *f - rhs_f;
        let carry = full.trunc();
        *c += carry as i64;
        *f = full - carry;
    }

    fn run_cic_stage(
        &mut self,
        channel: usize,
        bytes: &[u8],
        start_phase: usize,
        output: &mut [f64],
    ) {
        let order = Self::CIC_ORDER;
        let integ_base = channel * order;
        let comb_base = channel * order;
        let dec = self.cic_decimation;
        let mut bit_idx = start_phase;
        let mut out_idx = 0usize;

        for &raw_byte in bytes.iter() {
            let byte = if self.reverse_bits {
                raw_byte.reverse_bits()
            } else {
                raw_byte
            };
            for shift in (0..8).rev() {
                let bit_val = if (byte >> shift) & 1 == 1 {
                    1.0f64
                } else {
                    -1.0f64
                };

                Self::add_f64(
                    &mut self.cic_int_c[integ_base],
                    &mut self.cic_int_f[integ_base],
                    bit_val,
                );

                for stage in 1..order {
                    let prev_c = self.cic_int_c[integ_base + stage - 1];
                    let prev_f = self.cic_int_f[integ_base + stage - 1];
                    Self::add_pair(
                        &mut self.cic_int_c[integ_base + stage],
                        &mut self.cic_int_f[integ_base + stage],
                        prev_c,
                        prev_f,
                    );
                }

                bit_idx += 1;
                if bit_idx == dec {
                    if out_idx < output.len() {
                        let mut val_c = self.cic_int_c[integ_base + order - 1];
                        let mut val_f = self.cic_int_f[integ_base + order - 1];

                        for stage in 0..order {
                            let idx = comb_base + stage;
                            let old_c = self.cic_comb_c[idx];
                            let old_f = self.cic_comb_f[idx];

                            self.cic_comb_c[idx] = val_c;
                            self.cic_comb_f[idx] = val_f;

                            Self::sub_pair(&mut val_c, &mut val_f, old_c, old_f);
                        }

                        output[out_idx] = val_c as f64 + val_f;
                    }
                    out_idx += 1;
                    bit_idx = 0;
                }
            }
        }

        debug_assert_eq!(out_idx, output.len());
    }

    pub fn reset(&mut self) {
        self.cic_int_c.fill(0);
        self.cic_int_f.fill(0.0);
        self.cic_comb_c.fill(0);
        self.cic_comb_f.fill(0.0);
        for state in &mut self.fir_state {
            state.fill(0.0);
        }
        self.fir_pos.fill(0);
        for pending in &mut self.stage2_pending {
            pending.clear();
        }
        self.cic_buffer.clear();
        for channel in &mut self.channel_buffers {
            channel.clear();
        }
        self.cic_bit_phase = 0;
        self.internal_frames = 0;
        self.flushed = false;
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::f64::consts::PI;

    fn tone_magnitude(samples: &[f32], sample_rate: u32, freq_hz: f64) -> f64 {
        let omega = 2.0 * PI * freq_hz / sample_rate as f64;
        let mut real = 0.0f64;
        let mut imag = 0.0f64;

        for (index, &sample) in samples.iter().enumerate() {
            let phase = omega * index as f64;
            real += sample as f64 * phase.cos();
            imag -= sample as f64 * phase.sin();
        }

        2.0 * real.hypot(imag) / samples.len() as f64
    }

    fn detect_tone_frequency(
        samples: &[f32],
        sample_rate: u32,
        center_hz: f64,
        radius_hz: f64,
        step_hz: f64,
    ) -> (f64, f64) {
        let mut best_freq = center_hz - radius_hz;
        let mut best_mag = f64::NEG_INFINITY;
        let steps = ((2.0 * radius_hz) / step_hz).round() as usize;

        for step in 0..=steps {
            let freq = center_hz - radius_hz + step as f64 * step_hz;
            let magnitude = tone_magnitude(samples, sample_rate, freq);
            if magnitude > best_mag {
                best_freq = freq;
                best_mag = magnitude;
            }
        }

        (best_freq, best_mag)
    }

    /// First-order sigma-delta PDM stream for a sine, packed MSB-first.
    fn dsd_sine_bytes(freq_hz: f64, dsd_rate: u32, seconds: f64, amplitude: f64) -> Vec<u8> {
        let bits = (dsd_rate as f64 * seconds) as usize;
        let mut bytes = vec![0u8; bits / 8];
        let mut integrator = 0.0f64;
        let mut previous = 1.0f64;

        for index in 0..bits {
            let phase = 2.0 * PI * freq_hz * index as f64 / dsd_rate as f64;
            integrator += amplitude * phase.sin() - previous;
            previous = if integrator >= 0.0 { 1.0 } else { -1.0 };
            if previous > 0.0 {
                bytes[index / 8] |= 0x80 >> (index % 8);
            }
        }

        bytes
    }

    /// Feed a deinterleaved source through the pipeline in whole per-channel
    /// chunks, then flush. `chunk_sizes` is cycled until the end of the source.
    fn process_deinterleaved(
        pipeline: &mut DsdDecimationPipeline,
        source: &[u8],
        channels: usize,
        start_byte: usize,
        chunk_sizes: &[usize],
    ) -> Vec<f32> {
        assert!(!chunk_sizes.is_empty());
        let per_channel = source.len() / channels;
        assert!(start_byte <= per_channel);

        let mut output = Vec::new();
        let mut cursor = start_byte;
        let mut chunk_index = 0usize;

        while cursor < per_channel {
            let requested = chunk_sizes[chunk_index % chunk_sizes.len()].max(1);
            let take = requested.min(per_channel - cursor);
            let mut block = Vec::with_capacity(take * channels);
            for ch in 0..channels {
                let base = ch * per_channel + cursor;
                block.extend_from_slice(&source[base..base + take]);
            }
            let offsets: Vec<usize> = (0..channels).map(|ch| ch * take).collect();
            let mut call_output = Vec::new();
            pipeline
                .process_bytes(&block, &offsets, &mut call_output)
                .unwrap();
            output.extend_from_slice(&call_output);
            cursor += take;
            chunk_index += 1;
        }

        let mut tail = Vec::new();
        pipeline.flush(&mut tail);
        output.extend_from_slice(&tail);
        output
    }

    #[test]
    fn chunked_processing_is_bit_identical_to_single_shot() {
        let cases = [
            (DsdRate::Dsd64, 44_100u32, 0.02),
            (DsdRate::Dsd128, 176_400, 0.02),
            (DsdRate::Dsd256, 176_400, 0.02),
            (DsdRate::Dsd512, 176_400, 0.01),
            (DsdRate::Dsd1024, 176_400, 0.005),
            (DsdRate::Dsd2048, 176_400, 0.005),
        ];
        let patterns: &[&[usize]] = &[&[1], &[3], &[7], &[64], &[1024]];

        for (rate, target, duration) in cases {
            let source = dsd_sine_bytes(997.0, rate.sample_rate(), duration, 0.5);
            let per_channel = source.len();

            let mut single_pipeline = DsdDecimationPipeline::new(rate, target, 1, false).unwrap();
            let single = process_deinterleaved(
                &mut single_pipeline,
                &source,
                1,
                0,
                &[per_channel],
            );
            assert!(!single.is_empty());

            for pattern in patterns {
                let mut pipeline = DsdDecimationPipeline::new(rate, target, 1, false).unwrap();
                let chunked = process_deinterleaved(&mut pipeline, &source, 1, 0, pattern);
                assert_eq!(
                    chunked, single,
                    "chunking {:?} changed output for {rate:?} -> {target}",
                    pattern
                );
            }
        }

        let left = dsd_sine_bytes(997.0, DsdRate::Dsd128.sample_rate(), 0.02, 0.5);
        let right = dsd_sine_bytes(2_003.0, DsdRate::Dsd128.sample_rate(), 0.02, 0.5);
        let mut stereo = left.clone();
        stereo.extend_from_slice(&right);

        let mut single_pipeline =
            DsdDecimationPipeline::new(DsdRate::Dsd128, 176_400, 2, false).unwrap();
        let single =
            process_deinterleaved(&mut single_pipeline, &stereo, 2, 0, &[left.len()]);
        for pattern in patterns {
            let mut pipeline =
                DsdDecimationPipeline::new(DsdRate::Dsd128, 176_400, 2, false).unwrap();
            let chunked = process_deinterleaved(&mut pipeline, &stereo, 2, 0, pattern);
            assert_eq!(
                chunked, single,
                "stereo chunking {:?} changed output",
                pattern
            );
        }
    }

    #[test]
    fn output_frame_count_matches_decimation_contract() {
        let mut pipeline =
            DsdDecimationPipeline::new(DsdRate::Dsd128, 176_400, 1, false).unwrap();
        let decimation = pipeline.total_decimation() as u64;
        let trim = pipeline.leading_trim_frames() as u64;
        let chunks = [1usize, 2, 7, 31, 100, 859];
        let mut cumulative_bytes = 0u64;
        let mut cumulative_frames = 0u64;

        for size in chunks {
            let input = vec![0xA5u8; size];
            let mut output = Vec::new();
            pipeline.process_bytes(&input, &[0], &mut output).unwrap();
            cumulative_bytes += size as u64;
            cumulative_frames += output.len() as u64;

            let expected = (cumulative_bytes * 8 / decimation).saturating_sub(trim);
            assert_eq!(
                cumulative_frames, expected,
                "frame contract broke after {cumulative_bytes} bytes"
            );
        }

        let mut tail = Vec::new();
        pipeline.flush(&mut tail);
        cumulative_frames += tail.len() as u64;
        assert_eq!(
            cumulative_frames,
            cumulative_bytes * 8 / decimation,
            "flush did not restore the canonical frame count"
        );
    }

    #[test]
    fn short_streams_flush_only_available_frames() {
        let trim = {
            let pipeline =
                DsdDecimationPipeline::new(DsdRate::Dsd128, 176_400, 1, false).unwrap();
            assert_eq!(pipeline.leading_trim_frames(), 31);
            pipeline.leading_trim_frames()
        };

        for (bytes, expected_frames) in [(1usize, 0usize), (4, 1), (124, trim), (128, trim + 1)]
        {
            let mut pipeline =
                DsdDecimationPipeline::new(DsdRate::Dsd128, 176_400, 1, false).unwrap();
            let mut output = Vec::new();
            pipeline
                .process_bytes(&vec![0xFFu8; bytes], &[0], &mut output)
                .unwrap();
            let no_flush_frames = output.len();
            let mut tail = Vec::new();
            pipeline.flush(&mut tail);

            assert_eq!(
                no_flush_frames + tail.len(),
                expected_frames,
                "wrong output length for {bytes} input bytes"
            );
            let expected_process = expected_frames.saturating_sub(trim).min(no_flush_frames);
            assert_eq!(no_flush_frames, expected_process);
        }
    }

    #[test]
    fn flush_is_terminal_and_idempotent() {
        let mut pipeline =
            DsdDecimationPipeline::new(DsdRate::Dsd128, 176_400, 1, false).unwrap();
        let mut output = Vec::new();
        pipeline
            .process_bytes(&vec![0xFFu8; 1_000], &[0], &mut output)
            .unwrap();
        assert!(!output.is_empty());

        let mut tail = Vec::new();
        pipeline.flush(&mut tail);
        assert!(!tail.is_empty());

        let mut second_tail = Vec::new();
        pipeline.flush(&mut second_tail);
        assert!(second_tail.is_empty());

        let mut after_flush = Vec::new();
        assert!(pipeline
            .process_bytes(&[0xFFu8; 4], &[0], &mut after_flush)
            .is_err());
    }

    #[test]
    fn leading_trim_aligns_a_step_to_the_source_position() {
        let pipeline =
            DsdDecimationPipeline::new(DsdRate::Dsd128, 176_400, 1, false).unwrap();
        assert_eq!(pipeline.leading_trim_frames(), 31);
        assert!((pipeline.group_delay_frames() - 31.109375).abs() < 1e-9);

        let step_frame = 1_024usize;
        let step_bytes = step_frame * pipeline.total_decimation() / 8;
        let mut source = vec![0x00u8; step_bytes + 4_096];
        source[step_bytes..].fill(0xFF);

        let mut pipeline =
            DsdDecimationPipeline::new(DsdRate::Dsd128, 176_400, 1, false).unwrap();
        let output = process_deinterleaved(
            &mut pipeline,
            &source,
            1,
            0,
            &[source.len()],
        );
        let crossing = output
            .iter()
            .position(|&sample| sample >= 0.0)
            .expect("step did not cross zero");
        assert!(
            (crossing as isize - step_frame as isize).abs() <= 2,
            "step at {step_frame} crossed at {crossing}"
        );
    }

    #[test]
    fn reset_replays_the_same_output() {
        let source = dsd_sine_bytes(997.0, DsdRate::Dsd128.sample_rate(), 0.005, 0.5);
        let mut pipeline =
            DsdDecimationPipeline::new(DsdRate::Dsd128, 176_400, 1, false).unwrap();
        let mut first = Vec::new();
        pipeline.process_bytes(&source, &[0], &mut first).unwrap();

        pipeline.reset();
        let mut second = Vec::new();
        pipeline.process_bytes(&source, &[0], &mut second).unwrap();
        assert_eq!(first, second, "reset did not restore the initial state");

        pipeline.reset();
        let mut tail = Vec::new();
        pipeline.flush(&mut tail);
        assert!(tail.is_empty(), "flush after reset should have no history");
    }

    #[test]
    fn rejects_invalid_configuration_and_channel_blocks() {
        assert!(DsdDecimationPipeline::new(DsdRate::Dsd64, 44_100, 0, false).is_err());
        assert!(DsdDecimationPipeline::new(DsdRate::Dsd64, 0, 1, false).is_err());
        assert!(DsdDecimationPipeline::new(DsdRate::Dsd64, 3_000_000, 1, false).is_err());

        let mut pipeline =
            DsdDecimationPipeline::new(DsdRate::Dsd128, 176_400, 2, false).unwrap();
        let mut output = Vec::new();
        assert!(pipeline
            .process_bytes(&[0u8; 3], &[0, 1], &mut output)
            .is_err());
        assert!(pipeline
            .process_bytes(&[0u8; 4], &[0], &mut output)
            .is_err());
        assert!(pipeline
            .process_bytes(&[0u8; 4], &[0, 3], &mut output)
            .is_err());
    }

    #[test]
    fn seek_plan_rolls_back_full_filter_history() {
        let pipeline =
            DsdDecimationPipeline::new(DsdRate::Dsd128, 176_400, 1, false).unwrap();
        assert_eq!(pipeline.leading_trim_frames(), 31);

        let plan = pipeline.plan_pcm_seek(1_000_000, 10_000_000);
        assert_eq!(plan.seek_sample % 8, 0);
        assert_eq!(plan.seek_sample, 998_912);
        assert_eq!(plan.discard_frames, 34);

        let early = pipeline.plan_pcm_seek(10, 10_000_000);
        assert_eq!(early.seek_sample, 0);
        assert_eq!(early.discard_frames, 0);

        let partial = pipeline.plan_pcm_seek(100, 10_000_000);
        assert_eq!(partial.seek_sample, 0);
        assert_eq!(partial.discard_frames, 3);

        let clamped = pipeline.plan_pcm_seek(11_000_000, 10_000_000);
        assert_eq!(clamped.seek_sample, 9_998_912);
        assert_eq!(clamped.discard_frames, 34);
    }

    #[test]
    fn seek_pre_roll_matches_the_continuous_suffix() {
        let source = dsd_sine_bytes(997.0, DsdRate::Dsd128.sample_rate(), 0.02, 0.5);
        let per_channel = source.len();
        let total_samples = (per_channel * 8) as u64;

        let mut full_pipeline =
            DsdDecimationPipeline::new(DsdRate::Dsd128, 176_400, 1, false).unwrap();
        let full = process_deinterleaved(
            &mut full_pipeline,
            &source,
            1,
            0,
            &[per_channel],
        );

        let target_frame = 500usize;
        let target_sample = (target_frame * 32) as u64;
        let mut seek_pipeline =
            DsdDecimationPipeline::new(DsdRate::Dsd128, 176_400, 1, false).unwrap();
        let plan = seek_pipeline.plan_pcm_seek(target_sample, total_samples);
        assert!(plan.discard_frames > 0);

        let seeked = process_deinterleaved(
            &mut seek_pipeline,
            &source,
            1,
            plan.seek_sample as usize / 8,
            &[1, 3, 7, 64, 1024],
        );
        let seeked = &seeked[plan.discard_frames as usize..];
        let expected = &full[target_frame..];

        assert_eq!(seeked.len(), expected.len());
        let max_diff = seeked
            .iter()
            .zip(expected)
            .map(|(&a, &b)| (a - b).abs())
            .fold(0.0f32, f32::max);
        assert!(
            max_diff < 1e-4,
            "seek pre-roll differs from continuous output: max diff {max_diff}"
        );
    }

    #[test]
    fn reverse_bits_reads_lsb_first_stream_msb_first() {
        // 0x80 walked MSB-first and 0x01 walked with per-byte reversal
        // produce the same bit sequence, so both pipelines must agree
        // sample-for-sample.
        let msb_source = vec![0x80u8; 4096];
        let lsb_source = vec![0x01u8; 4096];

        let mut msb_pipeline =
            DsdDecimationPipeline::new(DsdRate::Dsd64, 44_100, 1, false).unwrap();
        let mut lsb_pipeline =
            DsdDecimationPipeline::new(DsdRate::Dsd64, 44_100, 1, true).unwrap();

        let mut msb_out = Vec::new();
        let mut lsb_out = Vec::new();
        msb_pipeline
            .process_bytes(&msb_source, &[0], &mut msb_out)
            .unwrap();
        lsb_pipeline
            .process_bytes(&lsb_source, &[0], &mut lsb_out)
            .unwrap();

        assert!(!msb_out.is_empty());
        assert_eq!(msb_out, lsb_out);
    }

    #[test]
    fn full_scale_bits_decimate_to_full_scale_pcm() {
        let bytes = vec![0xFFu8; 65_536];
        let mut pipeline =
            DsdDecimationPipeline::new(DsdRate::Dsd64, 44_100, 1, false).unwrap();
        let mut output = Vec::new();
        pipeline.process_bytes(&bytes, &[0], &mut output).unwrap();

        let tail = &output[2_048..];
        let mean = tail.iter().map(|&sample| sample as f64).sum::<f64>() / tail.len() as f64;
        assert!(
            (mean - 1.0).abs() < 0.01,
            "0xFF stream should settle at +1.0, got {mean}"
        );

        let bytes = vec![0x00u8; 65_536];
        let mut pipeline =
            DsdDecimationPipeline::new(DsdRate::Dsd64, 44_100, 1, false).unwrap();
        let mut output = Vec::new();
        pipeline.process_bytes(&bytes, &[0], &mut output).unwrap();

        let tail = &output[2_048..];
        let mean = tail.iter().map(|&sample| sample as f64).sum::<f64>() / tail.len() as f64;
        assert!(
            (mean + 1.0).abs() < 0.01,
            "0x00 stream should settle at -1.0, got {mean}"
        );
    }

    #[test]
    fn decimation_preserves_tone_frequency_and_level() {
        let tone_hz = 1_000.0;
        let dsd_bytes = dsd_sine_bytes(tone_hz, DsdRate::Dsd64.sample_rate(), 0.25, 0.5);
        let mut pipeline =
            DsdDecimationPipeline::new(DsdRate::Dsd64, 44_100, 1, false).unwrap();
        let mut output = Vec::new();
        pipeline
            .process_bytes(&dsd_bytes, &[0], &mut output)
            .unwrap();

        assert!(
            output.len() > 4_096,
            "expected enough PCM output, got {} samples",
            output.len()
        );
        let analysis = &output[2_048..];
        let (measured_hz, magnitude) =
            detect_tone_frequency(analysis, 44_100, tone_hz, 20.0, 0.5);
        assert!(
            (measured_hz - tone_hz).abs() < 1.0,
            "tone moved from {tone_hz} Hz to {measured_hz} Hz"
        );
        assert!(
            magnitude > 0.2,
            "tone level collapsed after decimation: {magnitude}"
        );
    }

    #[test]
    fn decimation_keeps_stereo_channels_independent() {
        let left_hz = 1_000.0;
        let right_hz = 3_000.0;
        let left = dsd_sine_bytes(left_hz, DsdRate::Dsd128.sample_rate(), 0.25, 0.5);
        let right = dsd_sine_bytes(right_hz, DsdRate::Dsd128.sample_rate(), 0.25, 0.5);
        let mut source = left.clone();
        source.extend_from_slice(&right);

        let mut pipeline =
            DsdDecimationPipeline::new(DsdRate::Dsd128, 176_400, 2, false).unwrap();
        let mut output = Vec::new();
        pipeline
            .process_bytes(&source, &[0, left.len()], &mut output)
            .unwrap();

        assert!(
            output.len() > 8_192,
            "expected enough stereo PCM output, got {} samples",
            output.len()
        );
        let left_pcm: Vec<f32> = output.iter().step_by(2).copied().collect();
        let right_pcm: Vec<f32> = output.iter().skip(1).step_by(2).copied().collect();
        let (left_measured, left_magnitude) =
            detect_tone_frequency(&left_pcm[2_048..], 176_400, left_hz, 20.0, 0.5);
        let (right_measured, right_magnitude) =
            detect_tone_frequency(&right_pcm[2_048..], 176_400, right_hz, 20.0, 0.5);

        assert!(
            (left_measured - left_hz).abs() < 1.0,
            "left channel moved from {left_hz} Hz to {left_measured} Hz"
        );
        assert!(
            (right_measured - right_hz).abs() < 1.0,
            "right channel moved from {right_hz} Hz to {right_measured} Hz"
        );
        assert!(
            left_magnitude > 0.2 && right_magnitude > 0.2,
            "stereo tone levels collapsed: left={left_magnitude}, right={right_magnitude}"
        );
    }

    #[test]
    fn pcm_target_never_prefers_the_dop_carrier_above_the_cap() {
        assert_eq!(DsdRate::Dsd64.best_pcm_target(0), 176_400);
        assert_eq!(DsdRate::Dsd128.best_pcm_target(0), 176_400);
        assert_eq!(DsdRate::Dsd256.best_pcm_target(0), 176_400);
        assert_eq!(DsdRate::Dsd512.best_pcm_target(0), 176_400);
        assert_eq!(DsdRate::Dsd1024.best_pcm_target(0), 176_400);
        assert_eq!(DsdRate::Dsd2048.best_pcm_target(0), 176_400);

        // The DoP carrier for DSD128 is 352.8 kHz; PCM decimation must not
        // select it even though it appears in the target list.
        assert_eq!(DsdRate::Dsd128.best_pcm_target(352_800), 176_400);
        assert_eq!(DsdRate::Dsd256.best_pcm_target(705_600), 176_400);

        // Match the engine when it is already on a supported family rate,
        // otherwise pick the highest family rate below it.
        assert_eq!(DsdRate::Dsd128.best_pcm_target(176_400), 176_400);
        assert_eq!(DsdRate::Dsd128.best_pcm_target(96_000), 88_200);
        assert_eq!(DsdRate::Dsd128.best_pcm_target(48_000), 44_100);
        assert_eq!(DsdRate::Dsd128.best_pcm_target(44_100), 44_100);
    }

    #[test]
    fn high_rate_mappings_are_exact() {
        for rate in [
            DsdRate::Dsd64,
            DsdRate::Dsd128,
            DsdRate::Dsd256,
            DsdRate::Dsd512,
            DsdRate::Dsd1024,
            DsdRate::Dsd2048,
        ] {
            assert_eq!(
                DsdRate::from_sample_rate(rate.sample_rate()),
                Some(rate),
                "source rate must round-trip for {rate:?}"
            );
            assert_eq!(rate.byte_rate(), rate.sample_rate() / 8);
            assert_eq!(rate.dop_carrier_rate(), rate.sample_rate() / 16);
            assert_eq!(rate.dop_bits_per_frame(), 24);
            assert_eq!(rate.dsd_bytes_per_channel_per_dop_frame(), 2);
            assert_eq!(
                rate.sample_rate() % DsdRate::MAX_PCM_TARGET,
                0,
                "{rate:?} must decimate to the managed PCM ceiling exactly"
            );
        }

        assert_eq!(DsdRate::Dsd1024.sample_rate(), 45_158_400);
        assert_eq!(DsdRate::Dsd1024.byte_rate(), 5_644_800);
        assert_eq!(DsdRate::Dsd1024.dop_carrier_rate(), 2_822_400);
        assert_eq!(DsdRate::Dsd2048.sample_rate(), 90_316_800);
        assert_eq!(DsdRate::Dsd2048.byte_rate(), 11_289_600);
        assert_eq!(DsdRate::Dsd2048.dop_carrier_rate(), 5_644_800);
    }
}
