//! Capture-format contract, independent of Android/JNI so it is host-testable.

pub fn validate_capture_format(rate: u32, depth: u8, channels: u16) -> Result<(), String> {
    if (rate, depth, channels) != (48_000, 16, 2) {
        return Err("App Router currently requires 48 kHz / 16-bit / stereo PCM".into());
    }
    Ok(())
}

/// Losslessly sign-extend and left-align PCM16 for the USB integer encoder.
pub fn capture_to_linear_pcm(samples: &[i16]) -> Vec<i32> {
    samples
        .iter()
        .map(|sample| i32::from(*sample) << 16)
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn capture_contract_rejects_implicit_conversion() {
        assert!(validate_capture_format(48_000, 16, 2).is_ok());
        for (rate, depth, channels) in [(44_100, 16, 2), (48_000, 24, 2), (48_000, 16, 1)] {
            assert!(validate_capture_format(rate, depth, channels).is_err());
        }
    }

    #[test]
    fn every_pcm16_sample_round_trips_without_gain_or_float_rounding() {
        let input: Vec<i16> = (i16::MIN..=i16::MAX).collect();
        let output = capture_to_linear_pcm(&input);
        for (sample, linear) in input.iter().zip(output) {
            assert_eq!(linear >> 16, i32::from(*sample));
            assert_eq!(linear & 0xffff, 0);
        }
    }
}
