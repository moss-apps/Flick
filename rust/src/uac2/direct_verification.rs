//! Host-testable evidence model for direct USB playback verification.
//!
//! "Bit-perfect" in this module means the configured format, DAC clock, wire
//! payload health, and transport continuity have all been observed. It does
//! not claim source-to-wire byte identity; that is a separate, currently
//! unmeasured axis.

use crate::uac2::pcm_wire::DsdTransportMode;
use serde::Serialize;

/// The format facts that matter to direct USB verification.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct DirectFormatFacts {
    pub sample_rate: u32,
    pub bit_depth: u8,
    pub channels: u16,
}

/// A snapshot of facts already collected by the direct USB control path.
///
/// This struct is intentionally a pure value type. Building it does not touch
/// USB, timers, payload latches, or the audio callback.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct DirectUsbFacts {
    pub stream_active: bool,
    pub app_router_active: bool,
    pub transport_unverified: bool,
    pub requested: Option<DirectFormatFacts>,
    pub effective: Option<DirectFormatFacts>,
    pub clock_verified: bool,
    pub payload_verified: bool,
    pub pcm_carrier_exact: bool,
    pub source_bit_depth: Option<u32>,
    pub source_resampled: bool,
    pub source_remixed: bool,
    pub path_passthrough: bool,
    pub unity_gain: bool,
    pub dsd_transport: DsdTransportMode,
    /// The user deliberately selected Volume only. This is a policy choice,
    /// not evidence that the DSP chain corrupted the samples.
    pub volume_only_selected: bool,
    /// The user deliberately selected the Direct USB DSP route.
    pub dsp_selected: bool,
    pub tuning_432hz_active: bool,
    pub replaygain_active: bool,
    pub pitch_shift_active: bool,
    pub eq_active: bool,
    pub crossfeed_active: bool,
    pub crossfade_active: bool,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
pub struct VerificationBlocker {
    pub code: String,
    pub message: String,
}

impl DirectUsbFacts {
    pub fn is_dsd(self) -> bool {
        matches!(
            self.dsd_transport,
            DsdTransportMode::DoP | DsdTransportMode::Native
        )
    }

    pub fn formats(self) -> Option<(DirectFormatFacts, DirectFormatFacts)> {
        Some((self.requested?, self.effective?))
    }

    pub fn formats_match(self) -> bool {
        let Some((requested, effective)) = self.formats() else {
            return false;
        };
        requested.sample_rate == effective.sample_rate
            && requested.bit_depth == effective.bit_depth
            && requested.channels == effective.channels
    }

    /// PCM carrier exactness is only a gate for PCM. DSD payloads are opaque
    /// at this layer and are covered by the DSD payload audit instead.
    pub fn pcm_carrier_ok(self) -> bool {
        self.is_dsd() || self.pcm_carrier_exact
    }

    /// The current direct-path `bit_perfect_verified` boolean.
    ///
    /// This is allocation-free and must remain exactly equivalent to the
    /// legacy conjunction in `android_direct.rs`.
    pub fn is_healthy(self) -> bool {
        if !self.stream_active || self.app_router_active || self.transport_unverified {
            return false;
        }

        self.formats_match()
            && self.clock_verified
            && self.payload_verified
            && self.pcm_carrier_ok()
    }

    /// The highest evidence rung reached, independent of the overall verdict.
    pub fn stage(self) -> VerificationStage {
        if !self.stream_active {
            return VerificationStage::Idle;
        }
        if self.app_router_active || self.requested.is_none() {
            return VerificationStage::NotEligible;
        }
        if !self.formats_match() || !self.clock_verified || !self.pcm_carrier_ok() {
            return VerificationStage::Configured;
        }
        if !self.payload_verified {
            return VerificationStage::FormatClockLocked;
        }
        if self.transport_unverified {
            return VerificationStage::PayloadHealthy;
        }
        VerificationStage::TransportContinuous
    }

    /// Every failed gate in the same order as the legacy primary reason.
    ///
    /// The first entry is the user-facing `bit_perfect_reason`. This allocates
    /// and should only be called from diagnostics paths.
    pub fn failed_gates(self) -> Vec<String> {
        self.failed_blockers()
            .into_iter()
            .map(|blocker| blocker.message)
            .collect()
    }

    /// Same gates as [`Self::failed_gates`], with stable machine-readable codes
    /// so the UI can explain intentional modes separately from real conflicts.
    pub fn failed_blockers(self) -> Vec<VerificationBlocker> {
        let mut reasons = Vec::new();
        let mut push = |code: &str, message: String| {
            reasons.push(VerificationBlocker {
                code: code.to_string(),
                message,
            });
        };

        if !self.stream_active {
            push(
                "stream_inactive",
                "direct USB stream is not active".to_string(),
            );
            return reasons;
        }
        if self.app_router_active {
            push(
                "app_router_active",
                "App Router capture is never bit-perfect eligible".to_string(),
            );
            return reasons;
        }
        if self.transport_unverified {
            push(
                "transport_unverified",
                "transport reported lost or short frames".to_string(),
            );
        }

        let Some((requested, effective)) = self.formats() else {
            push(
                "format_not_negotiated",
                "playback format not negotiated".to_string(),
            );
            return reasons;
        };

        if requested.sample_rate != effective.sample_rate {
            push(
                "resampled",
                format!(
                    "resampled {} Hz to {} Hz",
                    requested.sample_rate, effective.sample_rate
                ),
            );
        }
        if requested.bit_depth != effective.bit_depth {
            push(
                "bit_depth_converted",
                format!(
                    "bit depth converted from {} to {}",
                    requested.bit_depth, effective.bit_depth
                ),
            );
        }
        if requested.channels != effective.channels {
            push(
                "channels_converted",
                format!(
                    "channel count converted from {} to {}",
                    requested.channels, effective.channels
                ),
            );
        }
        if !self.clock_verified {
            push("clock_unverified", "DAC clock not verified".to_string());
        }

        match self.dsd_transport {
            DsdTransportMode::None => {
                if !self.payload_verified {
                    push(
                        "pcm_payload_unverified",
                        "PCM payload health not verified".to_string(),
                    );
                }
                if let Some(bits) = self.source_bit_depth {
                    if bits > 24 {
                        push(
                            "source_bit_depth_not_exact",
                            format!(
                                "{bits}-bit integer/float carrier is not exact through the f32 path"
                            ),
                        );
                    } else if bits > u32::from(effective.bit_depth) {
                        push(
                            "source_truncated",
                            format!(
                                "{bits}-bit source samples are truncated to a {}-bit transport",
                                effective.bit_depth
                            ),
                        );
                    }
                }
                if self.source_resampled {
                    push(
                        "source_resampled",
                        "source was resampled before USB".to_string(),
                    );
                }
                if self.source_remixed {
                    push(
                        "source_remixed",
                        "source channels were remixed before USB".to_string(),
                    );
                }
                let mut processing_blocker = false;
                if self.volume_only_selected {
                    push(
                        "volume_only_selected",
                        "Volume only mode selected".to_string(),
                    );
                    processing_blocker = true;
                } else if self.dsp_selected {
                    push("dsp_selected", "DSP mode selected".to_string());
                    processing_blocker = true;
                }
                if self.tuning_432hz_active {
                    push(
                        "tuning_432hz_active",
                        "432 Hz tuning is enabled".to_string(),
                    );
                    processing_blocker = true;
                }
                if self.replaygain_active {
                    push("replaygain_active", "ReplayGain is active".to_string());
                    processing_blocker = true;
                }
                if self.pitch_shift_active {
                    push("pitch_shift_active", "Pitch shifting is active".to_string());
                    processing_blocker = true;
                }
                if self.eq_active {
                    push("eq_active", "Equalizer is active".to_string());
                    processing_blocker = true;
                }
                if self.crossfeed_active {
                    push("crossfeed_active", "Crossfeed is active".to_string());
                    processing_blocker = true;
                }
                if self.crossfade_active {
                    push("crossfade_active", "Crossfade is active".to_string());
                    processing_blocker = true;
                }
                if !self.path_passthrough && !processing_blocker {
                    push("dsp_path_active", "DSP path is active".to_string());
                }
                if !self.unity_gain {
                    push(
                        "software_gain_active",
                        "software gain is applied".to_string(),
                    );
                }
                if !self.pcm_carrier_exact {
                    push(
                        "pcm_carrier_unverified",
                        "source carrier exactness is unverified".to_string(),
                    );
                }
            }
            DsdTransportMode::DoP | DsdTransportMode::Native => {
                if !self.payload_verified {
                    push(
                        "dsd_payload_unverified",
                        "DSD payload audit not verified".to_string(),
                    );
                }
            }
        }

        drop(push);
        if reasons.is_empty() && !self.is_healthy() {
            reasons.push(VerificationBlocker {
                code: "verification_failed".to_string(),
                message: "bit-perfect verification failed".to_string(),
            });
        }

        reasons
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum VerificationStage {
    Idle,
    NotEligible,
    Configured,
    FormatClockLocked,
    PayloadHealthy,
    TransportContinuous,
}

impl VerificationStage {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Idle => "idle",
            Self::NotEligible => "not_eligible",
            Self::Configured => "configured",
            Self::FormatClockLocked => "format_clock_locked",
            Self::PayloadHealthy => "payload_healthy",
            Self::TransportContinuous => "transport_continuous",
        }
    }
}

/// Source-to-wire content identity is deliberately not measured here.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SourceToWireIdentity {
    NotMeasured,
}

impl SourceToWireIdentity {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::NotMeasured => "not_measured",
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct VerificationReport {
    pub healthy: bool,
    pub stage: VerificationStage,
    pub primary_reason: Option<String>,
    pub reasons: Vec<String>,
    pub blockers: Vec<VerificationBlocker>,
    pub source_to_wire_identity: SourceToWireIdentity,
}

impl VerificationReport {
    pub fn evaluate(facts: DirectUsbFacts) -> Self {
        let blockers = facts.failed_blockers();
        let reasons: Vec<String> = blockers
            .iter()
            .map(|blocker| blocker.message.clone())
            .collect();
        Self {
            healthy: facts.is_healthy(),
            stage: facts.stage(),
            primary_reason: reasons.first().cloned(),
            reasons,
            blockers,
            source_to_wire_identity: SourceToWireIdentity::NotMeasured,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn pcm_format() -> DirectFormatFacts {
        DirectFormatFacts {
            sample_rate: 44_100,
            bit_depth: 24,
            channels: 2,
        }
    }

    fn pcm_facts() -> DirectUsbFacts {
        DirectUsbFacts {
            stream_active: true,
            app_router_active: false,
            transport_unverified: false,
            requested: Some(pcm_format()),
            effective: Some(pcm_format()),
            clock_verified: true,
            payload_verified: true,
            pcm_carrier_exact: true,
            source_bit_depth: Some(24),
            source_resampled: false,
            source_remixed: false,
            path_passthrough: true,
            unity_gain: true,
            dsd_transport: DsdTransportMode::None,
            volume_only_selected: false,
            dsp_selected: false,
            tuning_432hz_active: false,
            replaygain_active: false,
            pitch_shift_active: false,
            eq_active: false,
            crossfeed_active: false,
            crossfade_active: false,
        }
    }

    fn dsd_facts(transport: DsdTransportMode) -> DirectUsbFacts {
        DirectUsbFacts {
            dsd_transport: transport,
            payload_verified: true,
            pcm_carrier_exact: false,
            source_bit_depth: None,
            source_resampled: false,
            source_remixed: false,
            path_passthrough: false,
            unity_gain: false,
            ..pcm_facts()
        }
    }

    fn primary(facts: DirectUsbFacts) -> String {
        VerificationReport::evaluate(facts)
            .primary_reason
            .expect("a failing report must have a primary reason")
    }

    #[test]
    fn healthy_pcm_is_healthy_and_transport_continuous() {
        let report = VerificationReport::evaluate(pcm_facts());
        assert!(report.healthy);
        assert_eq!(report.stage, VerificationStage::TransportContinuous);
        assert_eq!(report.primary_reason, None);
        assert!(report.reasons.is_empty());
        assert_eq!(
            report.source_to_wire_identity,
            SourceToWireIdentity::NotMeasured
        );
    }

    #[test]
    fn healthy_dsd_ignores_pcm_carrier_facts() {
        for transport in [DsdTransportMode::DoP, DsdTransportMode::Native] {
            let report = VerificationReport::evaluate(dsd_facts(transport));
            assert!(report.healthy);
            assert_eq!(report.stage, VerificationStage::TransportContinuous);
            assert_eq!(report.primary_reason, None);
        }
    }

    #[test]
    fn stream_inactive_is_idle() {
        let facts = DirectUsbFacts {
            stream_active: false,
            ..pcm_facts()
        };
        let report = VerificationReport::evaluate(facts);
        assert!(!report.healthy);
        assert_eq!(report.stage, VerificationStage::Idle);
        assert_eq!(
            report.primary_reason.as_deref(),
            Some("direct USB stream is not active")
        );
    }

    #[test]
    fn app_router_is_not_eligible() {
        let facts = DirectUsbFacts {
            app_router_active: true,
            ..pcm_facts()
        };
        let report = VerificationReport::evaluate(facts);
        assert!(!report.healthy);
        assert_eq!(report.stage, VerificationStage::NotEligible);
        assert_eq!(
            report.primary_reason.as_deref(),
            Some("App Router capture is never bit-perfect eligible")
        );
    }

    #[test]
    fn missing_requested_format_is_not_eligible() {
        let facts = DirectUsbFacts {
            requested: None,
            ..pcm_facts()
        };
        let report = VerificationReport::evaluate(facts);
        assert!(!report.healthy);
        assert_eq!(report.stage, VerificationStage::NotEligible);
        assert_eq!(
            report.primary_reason.as_deref(),
            Some("playback format not negotiated")
        );
    }

    #[test]
    fn missing_effective_format_is_configured() {
        let facts = DirectUsbFacts {
            effective: None,
            ..pcm_facts()
        };
        let report = VerificationReport::evaluate(facts);
        assert!(!report.healthy);
        assert_eq!(report.stage, VerificationStage::Configured);
        assert_eq!(
            report.primary_reason.as_deref(),
            Some("playback format not negotiated")
        );
    }

    #[test]
    fn format_mismatches_keep_configured_stage_and_primary_order() {
        let rate = DirectUsbFacts {
            effective: Some(DirectFormatFacts {
                sample_rate: 48_000,
                ..pcm_format()
            }),
            ..pcm_facts()
        };
        assert_eq!(primary(rate), "resampled 44100 Hz to 48000 Hz");

        let depth = DirectUsbFacts {
            effective: Some(DirectFormatFacts {
                bit_depth: 16,
                ..pcm_format()
            }),
            ..pcm_facts()
        };
        assert_eq!(primary(depth), "bit depth converted from 24 to 16");

        let channels = DirectUsbFacts {
            effective: Some(DirectFormatFacts {
                channels: 1,
                ..pcm_format()
            }),
            ..pcm_facts()
        };
        assert_eq!(primary(channels), "channel count converted from 2 to 1");

        for facts in [rate, depth, channels] {
            assert_eq!(
                VerificationReport::evaluate(facts).stage,
                VerificationStage::Configured
            );
        }
    }

    #[test]
    fn clock_failure_stays_configured() {
        let facts = DirectUsbFacts {
            clock_verified: false,
            ..pcm_facts()
        };
        let report = VerificationReport::evaluate(facts);
        assert_eq!(report.stage, VerificationStage::Configured);
        assert_eq!(
            report.primary_reason.as_deref(),
            Some("DAC clock not verified")
        );
    }

    #[test]
    fn payload_failure_is_format_clock_locked() {
        let facts = DirectUsbFacts {
            payload_verified: false,
            ..pcm_facts()
        };
        let report = VerificationReport::evaluate(facts);
        assert_eq!(report.stage, VerificationStage::FormatClockLocked);
        assert_eq!(
            report.primary_reason.as_deref(),
            Some("PCM payload health not verified")
        );
    }

    #[test]
    fn transport_loss_is_payload_healthy_but_not_healthy() {
        let facts = DirectUsbFacts {
            transport_unverified: true,
            ..pcm_facts()
        };
        let report = VerificationReport::evaluate(facts);
        assert!(!report.healthy);
        assert_eq!(report.stage, VerificationStage::PayloadHealthy);
        assert_eq!(
            report.primary_reason.as_deref(),
            Some("transport reported lost or short frames")
        );
    }

    #[test]
    fn pcm_source_failure_order_matches_legacy_primary_reasons() {
        let cases = [
            (
                DirectUsbFacts {
                    source_bit_depth: Some(32),
                    pcm_carrier_exact: false,
                    ..pcm_facts()
                },
                "32-bit integer/float carrier is not exact through the f32 path",
            ),
            (
                DirectUsbFacts {
                    source_bit_depth: Some(24),
                    effective: Some(DirectFormatFacts {
                        bit_depth: 16,
                        ..pcm_format()
                    }),
                    requested: Some(DirectFormatFacts {
                        bit_depth: 16,
                        ..pcm_format()
                    }),
                    pcm_carrier_exact: false,
                    ..pcm_facts()
                },
                "24-bit source samples are truncated to a 16-bit transport",
            ),
            (
                DirectUsbFacts {
                    source_resampled: true,
                    pcm_carrier_exact: false,
                    ..pcm_facts()
                },
                "source was resampled before USB",
            ),
            (
                DirectUsbFacts {
                    source_remixed: true,
                    pcm_carrier_exact: false,
                    ..pcm_facts()
                },
                "source channels were remixed before USB",
            ),
            (
                DirectUsbFacts {
                    path_passthrough: false,
                    pcm_carrier_exact: false,
                    ..pcm_facts()
                },
                "DSP path is active",
            ),
            (
                DirectUsbFacts {
                    unity_gain: false,
                    pcm_carrier_exact: false,
                    ..pcm_facts()
                },
                "software gain is applied",
            ),
            (
                DirectUsbFacts {
                    pcm_carrier_exact: false,
                    ..pcm_facts()
                },
                "source carrier exactness is unverified",
            ),
        ];

        for (facts, expected) in cases {
            assert_eq!(primary(facts), expected);
            assert!(!VerificationReport::evaluate(facts).healthy);
        }
    }

    #[test]
    fn dsd_payload_failure_uses_dsd_reason() {
        let facts = DirectUsbFacts {
            payload_verified: false,
            ..dsd_facts(DsdTransportMode::DoP)
        };
        let report = VerificationReport::evaluate(facts);
        assert_eq!(report.stage, VerificationStage::FormatClockLocked);
        assert_eq!(
            report.primary_reason.as_deref(),
            Some("DSD payload audit not verified")
        );
    }

    #[test]
    fn volume_only_is_ineligible_without_claiming_dsp_or_fallback() {
        let facts = DirectUsbFacts {
            path_passthrough: false,
            volume_only_selected: true,
            unity_gain: true,
            pcm_carrier_exact: false,
            ..pcm_facts()
        };
        let report = VerificationReport::evaluate(facts);
        assert!(!report.healthy);
        assert_eq!(
            report.primary_reason.as_deref(),
            Some("Volume only mode selected")
        );
        assert_eq!(report.blockers[0].code, "volume_only_selected");
        assert!(!report
            .reasons
            .iter()
            .any(|reason| reason == "DSP path is active"));
    }

    #[test]
    fn processing_force_flags_report_specific_primary_blocker() {
        let cases = [
            ("tuning_432hz_active", "432 Hz tuning is enabled"),
            ("replaygain_active", "ReplayGain is active"),
            ("pitch_shift_active", "Pitch shifting is active"),
            ("eq_active", "Equalizer is active"),
            ("crossfeed_active", "Crossfeed is active"),
            ("crossfade_active", "Crossfade is active"),
        ];
        for (field, expected) in cases {
            let mut facts = pcm_facts();
            facts.path_passthrough = false;
            facts.pcm_carrier_exact = false;
            match field {
                "tuning_432hz_active" => facts.tuning_432hz_active = true,
                "replaygain_active" => facts.replaygain_active = true,
                "pitch_shift_active" => facts.pitch_shift_active = true,
                "eq_active" => facts.eq_active = true,
                "crossfeed_active" => facts.crossfeed_active = true,
                "crossfade_active" => facts.crossfade_active = true,
                _ => unreachable!(),
            }
            let report = VerificationReport::evaluate(facts);
            assert_eq!(report.primary_reason.as_deref(), Some(expected));
            assert_eq!(report.blockers[0].code, field);
            assert!(!report
                .reasons
                .iter()
                .any(|reason| reason == "DSP path is active"));
        }
    }

    #[test]
    fn healthy_report_has_no_primary_reason() {
        let report = VerificationReport::evaluate(pcm_facts());
        assert!(report.healthy);
        assert!(report.primary_reason.is_none());
        assert_eq!(
            report.source_to_wire_identity,
            SourceToWireIdentity::NotMeasured
        );
    }
}
