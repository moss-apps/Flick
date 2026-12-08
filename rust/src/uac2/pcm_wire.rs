//! Host-testable PCM / DoP / native-DSD wire formatting.
//!
//! `android_direct` hands this module linear full-scale `i32` samples (or one
//! DSD byte per word for native transport). Keeping the packing rules here
//! lets every format edge be tested on the host, away from the Android-gated
//! USB backend.

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DsdTransportMode {
    None,
    DoP,
    Native,
}

/// Metering output for the PCM gain/quantize stage.
#[derive(Debug, Default, Clone, Copy, PartialEq)]
pub(crate) struct PcmGainStats {
    pub peak: f32,
    pub clipped: u64,
    pub non_finite: u64,
}

/// Scale a normalized `f32` sample to a left-justified linear `i32`.
///
/// The normalized sample is a two's-complement integer divided by a power of
/// two (`i16 / 2^15`, `i24 / 2^23`). Multiplying by the same power of two in
/// `f64` is therefore exact for every 16- and 24-bit value, and rounding only
/// recovers that integer. The result is shifted into the top `bit_depth` bits
/// of the USB word, which is the contract the slot packers expect.
///
/// Full-scale negative is `-2^(bit_depth-1)` and positive is
/// `2^(bit_depth-1)-1`. NaN maps to silence; infinities saturate.
pub(crate) fn normalized_f32_to_left_i32(sample: f32, bit_depth: u8) -> i32 {
    let depth = bit_depth.clamp(1, 32);
    let scale = (1u64 << (depth - 1)) as f64;
    let min = -(1i64 << (depth - 1));
    let max = (1i64 << (depth - 1)) - 1;

    let quantized = if sample.is_nan() {
        0
    } else {
        let scaled = f64::from(sample) * scale;
        if scaled >= max as f64 {
            max
        } else if scaled <= min as f64 {
            min
        } else {
            scaled.round() as i64
        }
    };

    (quantized as i32) << (32 - u32::from(depth))
}

/// Apply master gain to queued PCM and quantize to left-justified linear `i32`.
///
/// Unity gain takes the exact path: no float multiply and no positive-value
/// truncation. Non-unity gain keeps the existing software-volume behavior for
/// DSP-over-USB playback, which is explicitly an altered path.
pub(crate) fn apply_gain_and_quantize(
    samples: &mut [i32],
    gain: f32,
    bit_depth: u8,
) -> PcmGainStats {
    let mut stats = PcmGainStats::default();
    let unity = gain == 1.0;
    for bits in samples {
        let sample = f32::from_bits(*bits as u32);
        let scaled = if unity { sample } else { sample * gain };
        if scaled.is_finite() {
            stats.peak = stats.peak.max(scaled.abs());
            stats.clipped += u64::from(scaled.abs() > 1.0);
        } else {
            stats.non_finite += 1;
        }
        *bits = normalized_f32_to_left_i32(scaled, bit_depth);
    }
    stats
}

/// Map linear PCM `i32` to 16-bit samples for USB.
///
/// Uses the top 16 bits (arithmetic shift), matching UAC2-style downscale from
/// a 32-bit linear container and avoiding a float round-trip.
#[inline]
pub(crate) fn linear_pcm_i32_to_i16(sample: i32) -> i16 {
    (sample >> 16) as i16
}

/// 24-bit packed little-endian (3 bytes per channel), from linear full-scale i32.
#[inline]
fn encode_i24(sample: i32) -> [u8; 3] {
    let s = sample >> 8;
    [
        (s & 0xFF) as u8,
        ((s >> 8) & 0xFF) as u8,
        ((s >> 16) & 0xFF) as u8,
    ]
}

#[inline]
fn encode_i32_le(sample: i32) -> [u8; 4] {
    sample.to_le_bytes()
}

/// Pack PCM / DoP / native DSD for the active UAC subslot.
///
/// PCM and DoP: each i32 encodes `subslot_size` wire bytes.
/// Native DSD: each i32 carries one DSD byte; `subslot_size` consecutive
/// same-channel bytes are packed into each wire word (1:1 byte count).
pub(crate) fn encode_usb_pcm_slots(
    input: &[i32],
    output: &mut [u8],
    subslot_size: u8,
    bit_resolution: u8,
    dsd_transport: DsdTransportMode,
    channels: u16,
    big_endian: bool,
    bit_reverse: bool,
) -> Result<(), String> {
    let ss = subslot_size as usize;
    if ss == 0 {
        return Err("subslot_size is zero".to_string());
    }

    if dsd_transport == DsdTransportMode::Native {
        let ch = channels as usize;
        if ch == 0 {
            return Err("channels is zero".to_string());
        }
        if output.len() != input.len() {
            return Err(format!(
                "USB native DSD buffer length mismatch: output {} bytes, expected {} (1:1 with {} samples)",
                output.len(),
                input.len(),
                input.len()
            ));
        }
        if ss == 1 {
            for (i, &sample) in input.iter().enumerate() {
                let b = (sample & 0xFF) as u8;
                output[i] = if bit_reverse { b.reverse_bits() } else { b };
            }
        } else {
            let chunk_samples = ss * ch;
            let num_chunks = input.len() / chunk_samples;
            for chunk in 0..num_chunks {
                let in_base = chunk * chunk_samples;
                let out_base = chunk * chunk_samples;
                for chan in 0..ch {
                    for b in 0..ss {
                        let in_idx = in_base + chan + b * ch;
                        let raw = (input[in_idx] & 0xFF) as u8;
                        let dsd_byte = if bit_reverse { raw.reverse_bits() } else { raw };
                        let out_b = if big_endian { b } else { ss - 1 - b };
                        let out_idx = out_base + chan * ss + out_b;
                        output[out_idx] = dsd_byte;
                    }
                }
            }
        }
        return Ok(());
    }

    let expected = input.len().checked_mul(ss).ok_or_else(|| {
        format!(
            "USB PCM sample count overflow: {} samples × {} subslot",
            input.len(),
            ss
        )
    })?;
    if output.len() != expected {
        return Err(format!(
            "USB PCM buffer length mismatch: output {} bytes, expected {} ({} samples × {} subslot)",
            output.len(),
            expected,
            input.len(),
            ss
        ));
    }

    match dsd_transport {
        DsdTransportMode::DoP => {
            encode_dop_slots(input, output, subslot_size, bit_resolution);
            return Ok(());
        }
        DsdTransportMode::Native => unreachable!("handled above"),
        DsdTransportMode::None => {}
    }

    match subslot_size {
        2 => {
            if bit_resolution == 16 {
                encode_pcm_i16_le(input, output);
            } else {
                encode_pcm_bytes(input, output, subslot_size, bit_resolution);
            }
            Ok(())
        }
        3 => {
            for (index, sample) in input.iter().enumerate() {
                let slot = encode_i24(*sample);
                let offset = index * 3;
                output[offset..offset + 3].copy_from_slice(&slot);
            }
            Ok(())
        }
        4 => {
            if bit_resolution >= 32 {
                for (index, &sample) in input.iter().enumerate() {
                    let offset = index * 4;
                    output[offset..offset + 4].copy_from_slice(&encode_i32_le(sample));
                }
            } else {
                let unused: u32 = 32u32.saturating_sub(bit_resolution as u32);
                let mask = !((1u32.wrapping_shl(unused)).wrapping_sub(1) as i32);
                for (index, &sample) in input.iter().enumerate() {
                    let offset = index * 4;
                    let packed = (sample & mask).to_le_bytes();
                    output[offset..offset + 4].copy_from_slice(&packed);
                }
            }
            Ok(())
        }
        _ => {
            encode_pcm_bytes(input, output, subslot_size, bit_resolution);
            Ok(())
        }
    }
}

/// DoP frames arrive 32-bit left-justified (marker in bits 31:24, 16 data bits
/// in 23:8, low byte zero) — the same canonical word the DAP I32 path uses.
/// Emit the top `subslot_size` bytes little-endian so the marker stays the
/// most-significant wire byte, where the DAC scans for 0x05/0xFA.
fn encode_dop_slots(input: &[i32], output: &mut [u8], subslot_size: u8, _bit_resolution: u8) {
    let ss = subslot_size as usize;
    for (index, &sample) in input.iter().enumerate() {
        let w = sample as u32;
        let offset = index * ss;
        for b in 0..ss {
            let shift = 8 * (4usize.saturating_sub(ss) + b);
            output[offset + b] = if shift < 32 { (w >> shift) as u8 } else { 0 };
        }
    }
}

/// 16-bit PCM: linear i32 → i16 (MSB extract) → LE.
fn encode_pcm_i16_le(input: &[i32], output: &mut [u8]) {
    debug_assert_eq!(output.len(), input.len() * 2);
    for (i, &sample) in input.iter().enumerate() {
        let i16_val = linear_pcm_i32_to_i16(sample);
        let bytes = i16_val.to_le_bytes();
        output[i * 2] = bytes[0];
        output[i * 2 + 1] = bytes[1];
    }
}

/// Pack i32 PCM samples into the USB subslot byte layout.
///
/// UAC2 Data Formats spec: PCM is signed two's complement, left-justified
/// (sign bit is the MSB of the container). Unused LSBs are zero-padded.
///
/// When `subslot_size * 8 > bit_resolution`, the sample is shifted left
/// so that the sign bit occupies the MSB of the container.
fn encode_pcm_bytes(input: &[i32], output: &mut [u8], subslot_size: u8, bit_resolution: u8) {
    let subslot_bytes = usize::from(subslot_size);
    debug_assert_eq!(output.len(), input.len() * subslot_bytes);

    let container_bits = (subslot_size as u32) * 8;
    let right_shift = 32u32.saturating_sub(bit_resolution as u32);
    let left_shift = container_bits.saturating_sub(bit_resolution as u32);

    for (index, &sample) in input.iter().enumerate() {
        let offset = index * subslot_bytes;
        let kept = if right_shift == 0 {
            sample
        } else {
            sample >> right_shift
        };
        let padded = if left_shift == 0 {
            kept
        } else {
            kept << left_shift
        };
        let bytes = padded.to_le_bytes();
        for byte_index in 0..subslot_bytes {
            output[offset + byte_index] = bytes[byte_index];
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn decode_i16_le(bytes: &[u8]) -> i16 {
        i16::from_le_bytes([bytes[0], bytes[1]])
    }

    fn decode_i24_le(bytes: &[u8]) -> i32 {
        (i32::from_le_bytes([bytes[0], bytes[1], bytes[2], 0]) << 8) >> 8
    }

    fn decode_i32_le(bytes: &[u8]) -> i32 {
        i32::from_le_bytes([bytes[0], bytes[1], bytes[2], bytes[3]])
    }

    /// Every i16 value must survive normalize → unity gain → quantize → USB
    /// 16-bit packing → decode unchanged.
    #[test]
    fn every_i16_survives_unity_round_trip() {
        for value in i16::MIN..=i16::MAX {
            let normalized = f32::from(value) / 32768.0;
            let mut word = [normalized.to_bits() as i32];
            let stats = apply_gain_and_quantize(&mut word, 1.0, 16);
            assert_eq!(stats.clipped, 0, "unexpected clip at {value}");
            assert_eq!(stats.non_finite, 0, "unexpected non-finite at {value}");

            let mut wire = [0u8; 2];
            encode_usb_pcm_slots(
                &word,
                &mut wire,
                2,
                16,
                DsdTransportMode::None,
                1,
                false,
                false,
            )
            .unwrap();
            assert_eq!(
                decode_i16_le(&wire),
                value,
                "i16 {value} changed on the wire"
            );
        }
    }

    /// 16-bit sources transported in 24/32-bit subslots must keep their value
    /// in the top bits, with the extra LSBs zero.
    #[test]
    fn i16_survives_24_and_32_bit_transport() {
        for value in [i16::MIN, -1, 0, 1, i16::MAX] {
            let normalized = f32::from(value) / 32768.0;

            let mut word24 = [normalized.to_bits() as i32];
            apply_gain_and_quantize(&mut word24, 1.0, 24);
            let mut wire24 = [0u8; 3];
            encode_usb_pcm_slots(
                &word24,
                &mut wire24,
                3,
                24,
                DsdTransportMode::None,
                1,
                false,
                false,
            )
            .unwrap();
            assert_eq!(decode_i24_le(&wire24), i32::from(value) << 8);

            let mut word32 = [normalized.to_bits() as i32];
            apply_gain_and_quantize(&mut word32, 1.0, 32);
            let mut wire32 = [0u8; 4];
            encode_usb_pcm_slots(
                &word32,
                &mut wire32,
                4,
                32,
                DsdTransportMode::None,
                1,
                false,
                false,
            )
            .unwrap();
            assert_eq!(decode_i32_le(&wire32), i32::from(value) << 16);
        }
    }

    /// Every 24-bit value is exactly representable in f32. The unity path must
    /// not lose one LSB the way the old `i32::MAX` truncation did.
    #[test]
    fn i24_boundaries_and_random_values_survive_unity_round_trip() {
        let mut values = vec![-8_388_608, -8_388_607, -1, 0, 1, 2, 8_388_606, 8_388_607];
        let mut state = 0x1234_5678u32;
        for _ in 0..4096 {
            state = state.wrapping_mul(1_664_525).wrapping_add(1_013_904_223);
            values.push(((state >> 8) as i32) - 8_388_608);
        }

        for value in values {
            let normalized = value as f32 / 8_388_608.0;
            let mut word = [normalized.to_bits() as i32];
            apply_gain_and_quantize(&mut word, 1.0, 24);

            let mut wire = [0u8; 3];
            encode_usb_pcm_slots(
                &word,
                &mut wire,
                3,
                24,
                DsdTransportMode::None,
                1,
                false,
                false,
            )
            .unwrap();
            assert_eq!(
                decode_i24_le(&wire),
                value,
                "i24 {value} changed on the wire"
            );
        }
    }

    /// 24-bit values in a 32-bit subslot keep all value bits and zero the low
    /// byte, including the asymmetric full-scale edges.
    #[test]
    fn i24_in_32_subslot_is_left_justified_and_masked() {
        for value in [-8_388_608, -8_388_607, -1, 0, 1, 8_388_607] {
            let normalized = value as f32 / 8_388_608.0;
            let mut word = [normalized.to_bits() as i32];
            apply_gain_and_quantize(&mut word, 1.0, 24);

            let mut wire = [0u8; 4];
            encode_usb_pcm_slots(
                &word,
                &mut wire,
                4,
                24,
                DsdTransportMode::None,
                1,
                false,
                false,
            )
            .unwrap();
            assert_eq!(wire[0], 0, "low byte must be zero for {value}");
            assert_eq!(decode_i32_le(&wire) >> 8, value);
        }
    }

    /// 24-bit sources in a 32-bit transport are exact: the normalized value
    /// lands on an integer multiple of 256.
    #[test]
    fn i24_survives_32_bit_transport() {
        for value in [-8_388_608, -1, 0, 1, 8_388_607] {
            let normalized = value as f32 / 8_388_608.0;
            let mut word = [normalized.to_bits() as i32];
            apply_gain_and_quantize(&mut word, 1.0, 32);

            let mut wire = [0u8; 4];
            encode_usb_pcm_slots(
                &word,
                &mut wire,
                4,
                32,
                DsdTransportMode::None,
                1,
                false,
                false,
            )
            .unwrap();
            assert_eq!(decode_i32_le(&wire), value << 8);
        }
    }

    /// The f32 carrier itself cannot hold all 32-bit integers. Quantizing at
    /// 32 bits must not add another error on top, but exactness is withheld.
    #[test]
    fn i32_carrier_loss_is_documented_not_multiplied() {
        let value = 16_777_217i32;
        let normalized = value as f32 / 2_147_483_648.0;
        let mut word = [normalized.to_bits() as i32];
        apply_gain_and_quantize(&mut word, 1.0, 32);
        assert_eq!(word[0], 16_777_216);
        assert_ne!(word[0], value);
    }

    #[test]
    fn full_scale_and_negative_edges_are_exact() {
        assert_eq!(normalized_f32_to_left_i32(-1.0, 16), i32::MIN);
        assert_eq!(normalized_f32_to_left_i32(1.0, 16), 0x7FFF_0000);
        assert_eq!(normalized_f32_to_left_i32(-1.0, 24), i32::MIN);
        assert_eq!(normalized_f32_to_left_i32(1.0, 24), 0x7FFF_FF00);
        assert_eq!(normalized_f32_to_left_i32(-1.0, 32), i32::MIN);
        assert_eq!(normalized_f32_to_left_i32(1.0, 32), i32::MAX);
    }

    #[test]
    fn nan_is_silence_and_infinities_saturate() {
        assert_eq!(normalized_f32_to_left_i32(f32::NAN, 16), 0);
        assert_eq!(normalized_f32_to_left_i32(f32::NEG_INFINITY, 16), i32::MIN);
        assert_eq!(normalized_f32_to_left_i32(f32::INFINITY, 16), 0x7FFF_0000);
    }

    #[test]
    fn non_unity_gain_still_applies_software_volume() {
        let normalized = 16_384i16 as f32 / 32768.0;
        let mut word = [normalized.to_bits() as i32];
        let stats = apply_gain_and_quantize(&mut word, 0.5, 16);
        assert_eq!(word[0], (8192i32) << 16);
        assert_eq!(stats.peak, 0.25);
        assert_eq!(stats.clipped, 0);
    }

    #[test]
    fn digital_silence_stays_silent() {
        let mut words = [0i32; 8];
        let stats = apply_gain_and_quantize(&mut words, 1.0, 24);
        assert_eq!(words, [0i32; 8]);
        assert_eq!(stats.peak, 0.0);
        assert_eq!(stats.clipped, 0);
        assert_eq!(stats.non_finite, 0);
    }

    // Native DSD_U32: input is byte-interleaved [c0_b0, c1_b0, c0_b1, c1_b1, ...].
    // c0 bytes = 10,11,12,13 ; c1 bytes = 20,21,22,23.
    const NATIVE_IN: [i32; 8] = [10, 20, 11, 21, 12, 22, 13, 23];

    #[test]
    fn native_dsd_u32_big_endian_groups_channels() {
        let mut out = [0u8; 8];
        encode_usb_pcm_slots(
            &NATIVE_IN,
            &mut out,
            4,
            1,
            DsdTransportMode::Native,
            2,
            true,
            false,
        )
        .unwrap();
        // BE: each channel word is b0(MSB)..b3(LSB), channel 0 then channel 1.
        assert_eq!(out, [10, 11, 12, 13, 20, 21, 22, 23]);
    }

    #[test]
    fn native_dsd_u32_little_endian_reverses_byte_order() {
        let mut out = [0u8; 8];
        encode_usb_pcm_slots(
            &NATIVE_IN,
            &mut out,
            4,
            1,
            DsdTransportMode::Native,
            2,
            false,
            false,
        )
        .unwrap();
        assert_eq!(out, [13, 12, 11, 10, 23, 22, 21, 20]);
    }

    #[test]
    fn native_dsd_bit_reverse_flips_each_byte() {
        let mut out = [0u8; 8];
        encode_usb_pcm_slots(
            &NATIVE_IN,
            &mut out,
            4,
            1,
            DsdTransportMode::Native,
            2,
            true,
            true,
        )
        .unwrap();
        let bytes: [u8; 8] = [10, 11, 12, 13, 20, 21, 22, 23];
        let expect: Vec<u8> = bytes.iter().map(|b| b.reverse_bits()).collect();
        assert_eq!(out.to_vec(), expect);
    }

    #[test]
    fn native_dsd_u8_passes_low_byte() {
        let input = [0x100u32 as i32, 0x205u32 as i32];
        let mut out = [0u8; 2];
        encode_usb_pcm_slots(
            &input,
            &mut out,
            1,
            1,
            DsdTransportMode::Native,
            2,
            false,
            false,
        )
        .unwrap();
        assert_eq!(out, [0x00, 0x05]);
    }

    #[test]
    fn dop_word_32bit_emits_marker_in_msb() {
        // marker 0x05 in bits 31:24, dsd0=0x11 @16, dsd1=0x22 @8, low byte 0.
        let w = (0x05u32 << 24) | (0x11 << 16) | (0x22 << 8);
        let mut out = [0u8; 4];
        encode_dop_slots(&[w as i32], &mut out, 4, 32);
        assert_eq!(out, [0x00, 0x22, 0x11, 0x05]);
    }

    #[test]
    fn dop_word_24bit_emits_three_bytes_marker_last() {
        let w = (0xFAu32 << 24) | (0x11 << 16) | (0x22 << 8);
        let mut out = [0u8; 3];
        encode_dop_slots(&[w as i32], &mut out, 3, 24);
        assert_eq!(out, [0x22, 0x11, 0xFA]);
    }
}
