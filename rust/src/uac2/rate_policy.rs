//! Direct USB format selection independent of the Android transport.
//!
//! Kept independent of the Android-only planner so the ordering rules can be
//! regression-tested on the host. The caller supplies the support check (an
//! endpoint/clock probe); these functions only decide which rate to try first.

use super::pcm_wire::DsdTransportMode;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct AndroidDirectUsbPlaybackFormat {
    pub sample_rate: u32,
    pub bit_depth: u8,
    pub channels: u16,
    pub is_dop: bool,
    pub dsd_transport: DsdTransportMode,
    /// Native DSD source bit clock. The wire rate depends on the USB subslot.
    pub dsd_bit_rate: u32,
}

impl AndroidDirectUsbPlaybackFormat {
    pub(crate) fn is_pcm(self) -> bool {
        !self.is_dop && self.dsd_transport == DsdTransportMode::None
    }

    /// Native DSD requests can express the same bitstream with different
    /// nominal frame rates until the DAC's subslot width is known.
    pub(crate) fn matches_request(self, other: Self) -> bool {
        self == other
            || (self.dsd_transport == DsdTransportMode::Native
                && self
                    == Self {
                        sample_rate: self.sample_rate,
                        ..other
                    })
    }
}

#[derive(Clone, Copy, Debug)]
pub(crate) enum DirectUsbFormatRequest {
    /// Open the format staged for preparation, including any raw DSD carrier.
    Prepared,
    /// A decoded PCM track rate is a hint unless the user selected fixed PCM.
    Pcm,
    /// The raw transport is decided by the decoder and DAC capabilities.
    Dsd(AndroidDirectUsbPlaybackFormat),
}

/// PCM intent belongs to the registration, independent of the selected wire
/// format. Raw DSD temporarily uses its own transport and leaves this intact.
#[derive(Clone, Copy, Debug, Default)]
pub(crate) struct DirectUsbPcmPreference {
    format: Option<AndroidDirectUsbPlaybackFormat>,
    pinned: bool,
}

impl DirectUsbPcmPreference {
    pub(crate) fn update(&mut self, format: Option<AndroidDirectUsbPlaybackFormat>, pinned: bool) {
        if format.is_none_or(AndroidDirectUsbPlaybackFormat::is_pcm) {
            self.format = format;
            self.pinned = pinned && format.is_some();
        }
    }

    pub(crate) fn is_pinned_for(self, requested: Option<AndroidDirectUsbPlaybackFormat>) -> bool {
        self.pinned && self.format == requested
    }

    pub(crate) fn resolve(
        self,
        request: DirectUsbFormatRequest,
        staged: Option<AndroidDirectUsbPlaybackFormat>,
        source_rate: Option<u32>,
    ) -> Option<AndroidDirectUsbPlaybackFormat> {
        match request {
            DirectUsbFormatRequest::Prepared => staged,
            DirectUsbFormatRequest::Dsd(format) => Some(format),
            DirectUsbFormatRequest::Pcm if self.pinned => self.format,
            DirectUsbFormatRequest::Pcm => {
                let format = staged
                    .filter(|format| format.is_pcm())
                    .or(self.format)
                    .or(staged)?;
                Some(AndroidDirectUsbPlaybackFormat {
                    sample_rate: source_rate.unwrap_or(format.sample_rate).max(8_000),
                    bit_depth: if format.bit_depth == 1 {
                        24
                    } else {
                        format.bit_depth
                    },
                    channels: format.channels,
                    is_dop: false,
                    dsd_transport: DsdTransportMode::None,
                    dsd_bit_rate: 0,
                })
            }
        }
    }
}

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

    fn pcm(sample_rate: u32, bit_depth: u8) -> AndroidDirectUsbPlaybackFormat {
        AndroidDirectUsbPlaybackFormat {
            sample_rate,
            bit_depth,
            channels: 2,
            is_dop: false,
            dsd_transport: DsdTransportMode::None,
            dsd_bit_rate: 0,
        }
    }

    #[test]
    fn prepared_fixed_pcm_survives_track_and_raw_transport_changes() {
        for fixed_rate in [192_000, 384_000] {
            for raw in [
                AndroidDirectUsbPlaybackFormat {
                    dsd_transport: DsdTransportMode::Native,
                    dsd_bit_rate: 2_822_400,
                    ..pcm(352_800, 1)
                },
                AndroidDirectUsbPlaybackFormat {
                    is_dop: true,
                    dsd_transport: DsdTransportMode::DoP,
                    ..pcm(176_400, 24)
                },
            ] {
                // A fresh registration re-stages the saved format before play.
                let fixed = pcm(fixed_rate, 24);
                let mut preference = DirectUsbPcmPreference::default();
                preference.update(Some(fixed), true);
                let prepared =
                    preference.resolve(DirectUsbFormatRequest::Prepared, Some(fixed), None);
                let first = preference.resolve(DirectUsbFormatRequest::Pcm, prepared, Some(96_000));
                assert_eq!(first, Some(fixed));
                let next = preference.resolve(DirectUsbFormatRequest::Pcm, first, Some(44_100));
                assert_eq!(next, first);

                preference.update(Some(raw), false);
                let prewarmed =
                    preference.resolve(DirectUsbFormatRequest::Prepared, Some(raw), None);
                let dsd = preference.resolve(DirectUsbFormatRequest::Dsd(raw), prewarmed, None);
                assert_eq!(dsd, Some(raw));
                assert!(!preference.is_pinned_for(dsd));
                let resumed = preference.resolve(DirectUsbFormatRequest::Pcm, dsd, Some(96_000));
                assert_eq!(resumed, Some(fixed));
                assert!(preference.is_pinned_for(resumed));
            }
        }
    }

    #[test]
    fn explicit_match_source_replaces_fixed_pcm_preference() {
        let mut preference = DirectUsbPcmPreference::default();
        let fixed = pcm(192_000, 24);
        preference.update(Some(fixed), true);
        let source = pcm(44_100, 16);
        preference.update(Some(source), false);
        let requested = preference.resolve(DirectUsbFormatRequest::Pcm, Some(source), Some(96_000));
        assert_eq!(requested, Some(pcm(96_000, 16)));
        assert!(!preference.is_pinned_for(requested));
    }

    #[test]
    fn requested_rate_wins_when_supported() {
        let selected =
            first_supported_rate(96_000, None, [], |rate| matches!(rate, 48_000 | 96_000));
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
