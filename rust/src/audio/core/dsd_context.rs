//! Engine-owned DSD negotiation context and capability selection.
//!
//! The context is tracked independently from the Flutter API so the audio
//! engine can inspect it without referring back into `crate::api`.

use crate::audio::core::engine_slot::engine_manager;
use crate::audio::dsd_engine::dsd::{DsdOutputMode, DsdRate};
use crate::audio::strategy::OutputStrategy;
use log::info as log_info;
use once_cell::sync::Lazy;
use std::sync::atomic::{AtomicU32, AtomicU8, Ordering};
use std::sync::Mutex;

/// DSD preference and current-track negotiation metadata.
pub struct DsdContext {
    output_mode: AtomicU8,
    track_rate: AtomicU32,
    /// Source channel count of the DSD track currently being negotiated; 0 =
    /// unknown. Keeps the engine's mode decision and play setup in agreement
    /// for multichannel sources without changing any exported signature.
    source_channels: AtomicU32,
    /// Bumped whenever the DSD negotiation context changes. Stop only retires
    /// the context it observed: a concurrent incoming track may install new
    /// DSD metadata while the old transport is still winding down.
    generation: AtomicU32,
    /// Serializes DSD context updates with the stop-side generation check.
    lock: Mutex<()>,
    last_native_failure: Mutex<Option<String>>,
}

impl Default for DsdContext {
    fn default() -> Self {
        Self::new()
    }
}

impl DsdContext {
    pub const fn new() -> Self {
        Self {
            // Default Auto, not PcmDecimation: FRB runs calls on a worker pool,
            // so the Dart-side sync can race the first play. Never decimate DSD
            // to PCM by default.
            output_mode: AtomicU8::new(3),
            track_rate: AtomicU32::new(0),
            source_channels: AtomicU32::new(0),
            generation: AtomicU32::new(0),
            lock: Mutex::new(()),
            last_native_failure: Mutex::new(None),
        }
    }

    pub fn current_output_mode(&self) -> DsdOutputMode {
        match self.output_mode.load(Ordering::Relaxed) {
            1 => DsdOutputMode::Dop,
            2 => DsdOutputMode::Native,
            3 => DsdOutputMode::Auto,
            _ => DsdOutputMode::PcmDecimation,
        }
    }

    pub fn set_output_mode(&self, mode: DsdOutputMode) {
        let raw = match mode {
            DsdOutputMode::PcmDecimation => 0,
            DsdOutputMode::Dop => 1,
            DsdOutputMode::Native => 2,
            DsdOutputMode::Auto => 3,
        };
        self.output_mode.store(raw, Ordering::Relaxed);
    }

    pub fn set_track_rate(&self, rate: u32) {
        let _guard = self.lock();
        self.track_rate.store(rate, Ordering::Relaxed);
        self.generation.fetch_add(1, Ordering::AcqRel);
    }

    pub fn last_native_failure(&self) -> Option<String> {
        self.last_native_failure
            .lock()
            .ok()
            .and_then(|guard| guard.clone())
    }

    pub fn clear_native_failure(&self) {
        if let Ok(mut guard) = self.last_native_failure.lock() {
            *guard = None;
        }
    }

    pub fn record_native_failure(&self, error: &str) {
        let reason = error
            .strip_prefix("DSD_NATIVE_FALLBACK:")
            .unwrap_or(error)
            .to_string();
        if let Ok(mut guard) = self.last_native_failure.lock() {
            *guard = Some(reason);
        }
    }

    pub fn clear_track_rate(&self) {
        {
            let _guard = self.lock();
            self.clear_locked();
        }
        self.sync_engine_metadata();
    }

    fn clear_locked(&self) {
        self.track_rate.store(0, Ordering::Relaxed);
        self.source_channels.store(0, Ordering::Relaxed);
        self.generation.fetch_add(1, Ordering::AcqRel);
    }

    fn sync_engine_metadata(&self) {
        let _ = engine_manager().with_rust_handle_mut(|handle| {
            handle.set_dsd_runtime_context(None, None, &[]);
            Ok(())
        });
    }

    /// Retire the DSD negotiation context only if no newer track claimed it.
    pub fn clear_if_generation(&self, expected: u32) -> bool {
        let cleared = {
            let _guard = self.lock();
            if self.generation.load(Ordering::Acquire) == expected {
                self.clear_locked();
                true
            } else {
                false
            }
        };
        if cleared {
            self.sync_engine_metadata();
        }
        cleared
    }

    pub fn track_rate(&self) -> Option<u32> {
        let rate = self.track_rate.load(Ordering::Relaxed);
        (rate > 0).then_some(rate)
    }

    pub fn set_source_channels(&self, channels: u16) {
        let _guard = self.lock();
        self.source_channels
            .store(u32::from(channels), Ordering::Relaxed);
        self.generation.fetch_add(1, Ordering::AcqRel);
    }

    pub fn source_channels(&self) -> Option<u16> {
        match self.source_channels.load(Ordering::Relaxed) {
            0 => None,
            channels => u16::try_from(channels).ok(),
        }
    }

    pub fn generation(&self) -> u32 {
        self.generation.load(Ordering::Acquire)
    }

    fn lock(&self) -> std::sync::MutexGuard<'_, ()> {
        self.lock
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner())
    }
}

static DSD_CONTEXT: Lazy<DsdContext> = Lazy::new(DsdContext::new);

pub fn dsd_context() -> &'static DsdContext {
    &DSD_CONTEXT
}

pub fn current_dsd_output_mode() -> DsdOutputMode {
    dsd_context().current_output_mode()
}

pub fn set_dsd_output_mode(mode: DsdOutputMode) {
    dsd_context().set_output_mode(mode);
}

/// Label for the user's DSD preference, distinct from the delivered mode.
pub fn dsd_output_mode_label(mode: DsdOutputMode) -> &'static str {
    match mode {
        DsdOutputMode::PcmDecimation => "pcm",
        DsdOutputMode::Dop => "dop",
        DsdOutputMode::Native => "native",
        DsdOutputMode::Auto => "auto",
    }
}

/// Structured fallback reason for diagnostics. Only reports a mismatch between
/// the requested DSD preference and the engine's actual delivered mode; never
/// claims a transport the runtime is not using.
pub fn dsd_fallback_reason(
    requested: DsdOutputMode,
    effective_mode: Option<&str>,
    transport: Option<&str>,
    excluded_strategies: &[OutputStrategy],
) -> Option<&'static str> {
    let effective = effective_mode?;
    if transport == Some("usb-pcm-folddown") {
        return Some("multichannel_folddown");
    }
    match requested {
        DsdOutputMode::Dop if effective != "dop" => {
            Some(if excluded_strategies.contains(&OutputStrategy::DsdDoP) {
                "dop_verification_failed"
            } else {
                "dop_unavailable"
            })
        }
        DsdOutputMode::Native if effective != "native" => Some("native_unavailable"),
        DsdOutputMode::Auto
            if effective == "pcm" && excluded_strategies.contains(&OutputStrategy::DsdDoP) =>
        {
            Some("dop_verification_failed")
        }
        _ => None,
    }
}

pub fn effective_dsd_output_mode(requested: DsdOutputMode) -> DsdOutputMode {
    let dsd_rate = current_dsd_track_rate().and_then(DsdRate::from_sample_rate);
    effective_dsd_output_mode_for_rate_and_channels(
        requested,
        dsd_rate,
        current_dsd_source_channels(),
    )
}

pub fn effective_dsd_output_mode_for_rate(
    requested: DsdOutputMode,
    dsd_rate: Option<DsdRate>,
) -> DsdOutputMode {
    effective_dsd_output_mode_for_rate_and_channels(requested, dsd_rate, None)
}

pub fn usb_dsd_output_mode_for_channels(
    requested: DsdOutputMode,
    usb_native_capable: bool,
    source_channels: Option<u16>,
) -> DsdOutputMode {
    let multichannel = source_channels.is_some_and(|channels| channels > 2);
    match requested {
        DsdOutputMode::PcmDecimation => DsdOutputMode::PcmDecimation,
        DsdOutputMode::Dop => DsdOutputMode::Dop,
        DsdOutputMode::Auto if multichannel => DsdOutputMode::PcmDecimation,
        DsdOutputMode::Native | DsdOutputMode::Auto if usb_native_capable => DsdOutputMode::Native,
        _ => DsdOutputMode::Dop,
    }
}

pub fn effective_dsd_output_mode_for_rate_and_channels(
    requested: DsdOutputMode,
    dsd_rate: Option<DsdRate>,
    source_channels: Option<u16>,
) -> DsdOutputMode {
    let is_dsd256_plus = dsd_rate.is_some_and(|r| {
        matches!(
            r,
            DsdRate::Dsd256 | DsdRate::Dsd512 | DsdRate::Dsd1024 | DsdRate::Dsd2048
        )
    });

    // Capability of the registered UAC2 DAC, from its discovered alt settings.
    // These are populated at registration (before the stream starts), so this
    // avoids the chicken-and-egg with create_audio_engine.
    #[cfg(all(feature = "uac2", target_os = "android"))]
    let (usb_registered, usb_native_capable, usb_dop_capable) = {
        let debug = crate::uac2::android_direct_debug_state();
        let carrier = dsd_rate.map(|r| r.dop_carrier_rate()).unwrap_or(0);
        let registered = crate::uac2::android_direct_usb_enabled() && debug.registered;
        let native = registered
            && debug.available_alt_settings.iter().any(|alt| {
                alt.format_tag == "DSD"
                    && alt.subslot_size > 0
                    && u32::from(alt.bit_resolution) <= u32::from(alt.subslot_size) * 8
                    && source_channels.map_or(true, |channels| alt.channels == channels)
                    && dsd_rate.is_some_and(|r| {
                        let wire = r.sample_rate() / (8 * u32::from(alt.subslot_size));
                        alt.supports_sample_rate(wire)
                    })
            });
        let dop = registered
            && debug.available_alt_settings.iter().any(|alt| {
                alt.format_tag == "PCM"
                    && alt.bit_resolution >= 24
                    && source_channels.map_or(true, |channels| alt.channels == channels)
                    && (!alt.sample_rate_ranges.is_empty() || !alt.sample_rates.is_empty())
                    && alt.supports_sample_rate(carrier)
            });
        (registered, native, dop)
    };
    #[cfg(not(all(feature = "uac2", target_os = "android")))]
    let (_usb_registered, _usb_native_capable, usb_dop_capable) = (false, false, false);
    #[cfg(not(all(feature = "uac2", target_os = "android")))]
    let _ = source_channels;

    // A direct USB request never silently becomes PCM. Multichannel sources are
    // the one format-level exception: a stereo DAC's wired DSD alts cannot
    // carry them, so Auto degrades to a PCM stereo fold-down.
    #[cfg(all(feature = "uac2", target_os = "android"))]
    if usb_registered {
        let mode = usb_dsd_output_mode_for_channels(requested, usb_native_capable, source_channels);
        if requested == DsdOutputMode::Auto
            && source_channels.is_some_and(|channels| channels > 2)
            && mode == DsdOutputMode::PcmDecimation
        {
            log_info!(
                "[AUDIO] Auto DSD with {} source channels cannot ride the wired USB alts; using PCM decimation stereo fold-down",
                source_channels.unwrap_or(0)
            );
        }
        return mode;
    }

    match requested {
        DsdOutputMode::PcmDecimation => return DsdOutputMode::PcmDecimation,
        DsdOutputMode::Dop => {
            if is_dsd256_plus && !usb_dop_capable {
                log_info!(
                    "[AUDIO] DoP requested for DSD256+ but no UAC2 DoP-capable alt at carrier; \
                     falling back to PCM decimation"
                );
                return DsdOutputMode::PcmDecimation;
            }
            return DsdOutputMode::Dop;
        }
        DsdOutputMode::Native | DsdOutputMode::Auto => {}
    }

    #[cfg(all(feature = "uac2", target_os = "android"))]
    if usb_native_capable {
        log_info!(
            "[AUDIO] {:?} DSD: registered UAC2 DAC exposes a native-DSD alt; using native USB",
            requested
        );
        return DsdOutputMode::Native;
    }

    #[cfg(target_os = "android")]
    {
        let profile = crate::audio::device::current_device_profile();
        let supports_dsd = profile.as_ref().is_some_and(|p| p.supports_native_dsd);
        if supports_dsd {
            log_info!(
                "[AUDIO] {:?} DSD requested; device supports ENCODING_DSD, \
                 using Android DSD AudioTrack",
                requested
            );
            return DsdOutputMode::Native;
        }
    }

    // DSD256+ without any native or UAC2 DoP path: go straight to PCM.
    if is_dsd256_plus && !usb_dop_capable {
        log_info!(
            "[AUDIO] DSD256+ with no native DSD or UAC2 DoP path; falling back to PCM decimation"
        );
        return DsdOutputMode::PcmDecimation;
    }

    // Auto: prefer DoP over PCM decimation when a DoP-capable route exists.
    if requested == DsdOutputMode::Auto {
        #[cfg(target_os = "android")]
        {
            let profile = crate::audio::device::current_device_profile();
            let is_dap = profile.as_ref().is_some_and(|p| p.is_dap());
            if is_dap {
                // A managed stream can only carry a verifiable DoP carrier
                // when the engine may request an exclusive route, which on DAPs
                // is gated by DAP bit-perfect mode.
                if engine_manager().get_dap_bit_perfect_enabled() {
                    log_info!(
                        "[AUDIO] Auto DSD: device is DAP with bit-perfect mode; \
                         attempting DoP"
                    );
                    return DsdOutputMode::Dop;
                }
                log_info!(
                    "[AUDIO] Auto DSD: device is DAP but the managed route cannot \
                     verify a DoP carrier (bit-perfect mode off); using PCM decimation"
                );
                return DsdOutputMode::PcmDecimation;
            }
        }

        #[cfg(all(feature = "uac2", target_os = "android"))]
        if usb_dop_capable {
            log_info!(
                "[AUDIO] Auto DSD: registered UAC2 DAC exposes a DoP-capable PCM alt; using DoP"
            );
            return DsdOutputMode::Dop;
        }

        log_info!(
            "[AUDIO] Auto DSD: no native DSD or DoP path available; \
             falling back to PCM decimation"
        );
        return DsdOutputMode::PcmDecimation;
    }

    #[cfg(target_os = "android")]
    if !(engine_manager().get_dap_bit_perfect_enabled()
        && crate::audio::device::current_device_profile().is_some_and(|p| p.is_dap()))
    {
        log_info!(
            "[AUDIO] Native DSD requested but no direct DSD path available and the \
             managed route cannot verify a DoP carrier; falling back to PCM decimation"
        );
        return DsdOutputMode::PcmDecimation;
    }

    log_info!(
        "[AUDIO] Native DSD requested but no direct DSD path available; \
         falling back to DoP (bit-perfect DSD over PCM carrier)"
    );
    DsdOutputMode::Dop
}

pub fn set_dsd_track_rate(rate: u32) {
    dsd_context().set_track_rate(rate);
}

pub fn last_dsd_native_failure() -> Option<String> {
    dsd_context().last_native_failure()
}

pub fn clear_dsd_native_failure() {
    dsd_context().clear_native_failure();
}

pub fn record_dsd_native_failure(error: &str) {
    dsd_context().record_native_failure(error);
}

pub fn clear_dsd_track_rate() {
    dsd_context().clear_track_rate();
}

pub fn clear_dsd_context_if_generation(expected: u32) -> bool {
    dsd_context().clear_if_generation(expected)
}

pub fn current_dsd_track_rate() -> Option<u32> {
    dsd_context().track_rate()
}

pub fn set_dsd_source_channels(channels: u16) {
    dsd_context().set_source_channels(channels);
}

pub fn current_dsd_source_channels() -> Option<u16> {
    dsd_context().source_channels()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn dsd_context_generation_and_track_metadata() {
        let context = DsdContext::new();
        assert_eq!(context.generation(), 0);
        assert_eq!(context.track_rate(), None);
        context.set_track_rate(2_822_400);
        context.set_source_channels(2);
        assert_eq!(context.track_rate(), Some(2_822_400));
        assert_eq!(context.source_channels(), Some(2));
        let observed = context.generation();
        assert!(context.clear_if_generation(observed));
        assert_eq!(context.track_rate(), None);
        assert_eq!(context.source_channels(), None);
    }
}
