//! Pure sample-rate preference policy for direct USB output planning.
//!
//! Kept independent of the Android-only planner so the ordering rules can be
//! regression-tested on the host. The caller supplies the support check (an
//! endpoint/clock probe); these functions only decide which rate to try first.

/// Wire rates to prefer when the requested rate cannot be used, most preferred
/// first. 48 kHz leads the conventional rates because it is the most widely
/// supported family on UAC2 sinks.
pub(crate) fn preferred_adaptive_sample_rates(requested_sample_rate: u32) -> Vec<u32> {
    let mut preferred = Vec::new();
    for rate in [
        requested_sample_rate,
        48_000,
        96_000,
        192_000,
        384_000,
        44_100,
        88_200,
        176_400,
        352_800,
    ] {
        if !preferred.contains(&rate) {
            preferred.push(rate);
        }
    }
    preferred
}

/// Deduplicate while keeping the caller's preference order.
pub(crate) fn dedup_preserving_order(candidates: Vec<u32>) -> Vec<u32> {
    let mut unique = Vec::with_capacity(candidates.len());
    for rate in candidates {
        if !unique.contains(&rate) {
            unique.push(rate);
        }
    }
    unique
}

/// Try the active rate, the requested rate, the common fallbacks, and finally
/// the caller-supplied candidates until `is_supported` accepts one.
///
/// `current_rate` comes first so an adaptive correction does not needlessly
/// retune a DAC that is already streaming at a supported rate.
pub(crate) fn first_supported_rate(
    requested_sample_rate: u32,
    current_rate: Option<u32>,
    extra_rates: impl IntoIterator<Item = u32>,
    mut is_supported: impl FnMut(u32) -> bool,
) -> Option<u32> {
    let mut ordered = Vec::new();
    if let Some(current_rate) = current_rate {
        ordered.push(current_rate);
    }
    ordered.extend(preferred_adaptive_sample_rates(requested_sample_rate));
    ordered.extend(extra_rates);

    for rate in dedup_preserving_order(ordered) {
        if is_supported(rate) {
            return Some(rate);
        }
    }
    None
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn requested_rate_wins_when_supported() {
        let selected = first_supported_rate(96_000, None, [], |rate| {
            matches!(rate, 48_000 | 96_000)
        });
        assert_eq!(selected, Some(96_000));
    }

    #[test]
    fn unsupported_requested_rate_falls_back_to_48k() {
        // The reported 48 kHz-only DAC: 44.1 must not be planned on the wire.
        let selected = first_supported_rate(44_100, None, [], |rate| rate == 48_000);
        assert_eq!(selected, Some(48_000));
    }

    #[test]
    fn current_rate_is_tried_before_retuning() {
        let selected = first_supported_rate(96_000, Some(48_000), [], |rate| {
            matches!(rate, 44_100 | 48_000 | 96_000)
        });
        assert_eq!(selected, Some(48_000));
    }

    #[test]
    fn extra_candidates_come_after_preferred_rates() {
        let selected = first_supported_rate(44_100, None, [64_000], |rate| {
            matches!(rate, 64_000 | 48_000)
        });
        assert_eq!(selected, Some(48_000));
    }

    #[test]
    fn no_supported_rate_returns_none() {
        let selected = first_supported_rate(44_100, None, [32_000], |_| false);
        assert_eq!(selected, None);
    }

    #[test]
    fn dedup_preserves_preference_order() {
        assert_eq!(
            dedup_preserving_order(vec![48_000, 96_000, 48_000, 44_100, 96_000]),
            vec![48_000, 96_000, 44_100]
        );
    }
}
