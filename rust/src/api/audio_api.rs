//! Flutter Rust Bridge API for audio engine control.
//!
//! This module provides the interface between Dart and the Rust audio engine.
//! Now available on all platforms including Android (using CPAL with Oboe backend).

use crate::audio::commands::{AudioEvent, PlaybackState};
use crate::audio::crossfeed::CrossfeedLevel;
use crate::audio::decoder::{probe_file, probe_http, DecoderThread};
use crate::audio::decoder_handle::{detect_file_type, DecoderHandle};
#[cfg(target_os = "android")]
use crate::audio::device::current_device_profile;
use crate::audio::dsd_engine::dsd::{resolve_dsd_pcm_sample_rate, DsdOutputMode, DsdRate};
use crate::audio::dsd_engine::format::open_dsd_decoder;
use crate::audio::dsd_engine::DsdDecoderThread;
use crate::audio::engine::AudioApiPreference;
use crate::audio::equalizer::EqBandSpec;
use crate::audio::manager::{AudioCapability, AudioCapabilitySnapshot, AudioEngine, EngineManager};
use crate::audio::source::{PlaybackRange, SourceIdentity};
use crate::audio::strategy::OutputStrategy;
use crate::audio::wavpack_thread::WavpackDecoderThread;
use log::{info as log_info, warn as log_warn};
use once_cell::sync::Lazy;
use serde::Serialize;
use std::collections::HashMap;
use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, AtomicU32, AtomicU8, Ordering};
use std::sync::Mutex;

static ENGINE_MANAGER: Lazy<EngineManager> = Lazy::new(EngineManager::new);

// Default Auto, not PcmDecimation: FRB runs calls on a worker pool, so the
// Dart-side sync can race the first audio_play. Never decimate DSD to PCM.
static DSD_OUTPUT_MODE: AtomicU8 = AtomicU8::new(3);
static CURRENT_DSD_TRACK_RATE: AtomicU32 = AtomicU32::new(0);
/// Source channel count of the DSD track currently being negotiated; 0 =
/// unknown. Keeps the engine's mode decision and `audio_play` in agreement
/// for multichannel sources without changing any exported signature.
static CURRENT_DSD_SOURCE_CHANNELS: AtomicU32 = AtomicU32::new(0);
/// Bumped whenever the DSD negotiation context changes. `audio_stop` only
/// retires the context it observed: a concurrent incoming track may install
/// new DSD metadata while the old transport is still winding down.
static DSD_CONTEXT_GENERATION: AtomicU32 = AtomicU32::new(0);
/// Serializes DSD context updates with the stop-side generation check, so a
/// new track's metadata cannot land between "still current?" and "clear".
static DSD_CONTEXT_LOCK: Lazy<Mutex<()>> = Lazy::new(|| Mutex::new(()));

fn lock_dsd_context() -> std::sync::MutexGuard<'static, ()> {
    DSD_CONTEXT_LOCK
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner())
}
static PENDING_VOLUME: AtomicU32 = AtomicU32::new(0);

const PENDING_VOLUME_NONE: u32 = 0xFFFF_FFFF;

// ponytail: mirror of the last volume the app pushed. PENDING_VOLUME is
// one-shot and gets consumed on the first engine recreate, so reopening the
// stream on a sample-rate change (e.g. a 96k track) would otherwise drop the
// new engine to the CallbackData default of 1.0 = full-scale blast. This is
// the fallback for that case.
static LAST_VOLUME: AtomicU32 = AtomicU32::new(1.0f32.to_bits());

static PENDING_XF_ENABLED: AtomicU8 = AtomicU8::new(u8::MAX);
static PENDING_XF_DURATION: AtomicU32 = AtomicU32::new(0xFFFF_FFFF);
static PENDING_XF_CURVE: AtomicU8 = AtomicU8::new(u8::MAX);

// While crossfade is enabled the output clock stays pinned to the rate of
// the track that started playback, so mismatched-rate successors can still be
// queued and faded; explicit plays still renegotiate to the native rate.
static CROSSFADE_PINS_OUTPUT_RATE: AtomicBool = AtomicBool::new(false);

// ponytail: pending EQ so it survives engine recreation. A USB DAC rebuilds
// the engine on a sample-rate change between tracks; volume and crossfade are
// already re-applied on the fresh handle, but EQ was dropped — so it worked
// on the first track and silently vanished on the next (issue #211). EqBandSpec
// is Copy but the band list is a Vec, so this needs a Mutex, not atomics.
static PENDING_EQ: Lazy<Mutex<Option<(bool, f32, Vec<EqBandSpec>)>>> =
    Lazy::new(|| Mutex::new(None));

// ponytail: pending crossfeed level (0..3, u32::MAX = none) so it survives
// engine recreation like EQ — a USB DAC rebuilds the engine on a sample-rate
// change between tracks and would otherwise drop it.
static PENDING_CROSSFEED: AtomicU32 = AtomicU32::new(u32::MAX);

pub fn current_dsd_output_mode() -> DsdOutputMode {
    match DSD_OUTPUT_MODE.load(Ordering::Relaxed) {
        1 => DsdOutputMode::Dop,
        2 => DsdOutputMode::Native,
        3 => DsdOutputMode::Auto,
        _ => DsdOutputMode::PcmDecimation,
    }
}

/// Label for the user's DSD preference, distinct from the delivered mode.
pub(crate) fn dsd_output_mode_label(mode: DsdOutputMode) -> &'static str {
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
pub(crate) fn dsd_fallback_reason(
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

/// FRB-exported wrapper kept signature-stable. Callers that know the source
/// channel count should use `effective_dsd_output_mode_for_rate_and_channels`.
pub fn effective_dsd_output_mode_for_rate(
    requested: DsdOutputMode,
    dsd_rate: Option<DsdRate>,
) -> DsdOutputMode {
    effective_dsd_output_mode_for_rate_and_channels(requested, dsd_rate, None)
}

fn usb_dsd_output_mode_for_channels(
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

pub(crate) fn effective_dsd_output_mode_for_rate_and_channels(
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
    // avoids the chicken-and-egg with create_audio_engine, which opens the
    // transport already negotiated for the decoder's chosen mode.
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

    // A direct USB request never silently becomes PCM. Let stream negotiation
    // refuse unsupported native/DoP, with an explicit PCM choice in the UI.
    // Multichannel sources are the one format-level exception: a stereo DAC's
    // wired DSD alts cannot carry them at all, so Auto degrades to a PCM
    // stereo fold-down; explicit Native/DoP keep their mode and surface the
    // actionable channel-mismatch error instead of being silently converted.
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

    // Native/Auto DSD delivery routes:
    // 1. UAC2 direct USB native DSD (raw DSD bitstream via isochronous transfers)
    // 2. Android AudioTrack with ENCODING_DSD (direct to internal DAC)
    // 3. DoP fallback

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

    // DSD256+ without any native or UAC2 DoP path: go straight to PCM
    if is_dsd256_plus && !usb_dop_capable {
        log_info!(
            "[AUDIO] DSD256+ with no native DSD or UAC2 DoP path; falling back to PCM decimation"
        );
        return DsdOutputMode::PcmDecimation;
    }

    // Auto: prefer DoP over PCM decimation when a DoP-capable UAC2 alt exists
    if requested == DsdOutputMode::Auto {
        #[cfg(target_os = "android")]
        {
            let profile = crate::audio::device::current_device_profile();
            let is_dap = profile.as_ref().is_some_and(|p| p.is_dap());
            if is_dap {
                // A managed stream can only carry a verifiable DoP carrier
                // when the engine may request an exclusive route, which on
                // DAPs is gated by DAP bit-perfect mode (mirrors
                // managed_prefer_exclusive in create_audio_engine). Without
                // it the shared mixer route fails DoP verification, and the
                // DoP-configured stream would then misinterpret decimated
                // PCM, so go straight to the PCM decimation fallback.
                if ENGINE_MANAGER.get_dap_bit_perfect_enabled() {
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
    if !(ENGINE_MANAGER.get_dap_bit_perfect_enabled()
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
    let _guard = lock_dsd_context();
    CURRENT_DSD_TRACK_RATE.store(rate, Ordering::Relaxed);
    DSD_CONTEXT_GENERATION.fetch_add(1, Ordering::AcqRel);
}

// Why the last native-DSD attempt fell back (SAS offload / ALSA reasons), so
// diagnostics can say more than "native unavailable".
static LAST_DSD_NATIVE_FAILURE: Lazy<Mutex<Option<String>>> = Lazy::new(|| Mutex::new(None));

pub fn last_dsd_native_failure() -> Option<String> {
    LAST_DSD_NATIVE_FAILURE
        .lock()
        .ok()
        .and_then(|guard| guard.clone())
}

pub fn clear_dsd_native_failure() {
    if let Ok(mut guard) = LAST_DSD_NATIVE_FAILURE.lock() {
        *guard = None;
    }
}

fn record_dsd_native_failure(error: &str) {
    let reason = error
        .strip_prefix("DSD_NATIVE_FALLBACK:")
        .unwrap_or(error)
        .to_string();
    if let Ok(mut guard) = LAST_DSD_NATIVE_FAILURE.lock() {
        *guard = Some(reason);
    }
}

pub fn clear_dsd_track_rate() {
    {
        let _guard = lock_dsd_context();
        clear_dsd_context_locked();
    }
    sync_engine_dsd_metadata(None, None, &[]);
}

fn sync_engine_dsd_metadata(
    source_rate: Option<u32>,
    requested: Option<DsdOutputMode>,
    excluded_strategies: &[OutputStrategy],
) {
    let _ = ENGINE_MANAGER.with_rust_handle_mut(|handle| {
        handle.set_dsd_runtime_context(source_rate, requested, excluded_strategies);
        Ok(())
    });
}

fn clear_dsd_context_locked() {
    CURRENT_DSD_TRACK_RATE.store(0, Ordering::Relaxed);
    CURRENT_DSD_SOURCE_CHANNELS.store(0, Ordering::Relaxed);
    DSD_CONTEXT_GENERATION.fetch_add(1, Ordering::AcqRel);
}

/// Retire the DSD negotiation context only if no newer track claimed it.
fn clear_dsd_context_if_generation(expected: u32) -> bool {
    let cleared = {
        let _guard = lock_dsd_context();
        if DSD_CONTEXT_GENERATION.load(Ordering::Acquire) == expected {
            clear_dsd_context_locked();
            true
        } else {
            false
        }
    };
    if cleared {
        sync_engine_dsd_metadata(None, None, &[]);
    }
    cleared
}

pub fn current_dsd_track_rate() -> Option<u32> {
    let rate = CURRENT_DSD_TRACK_RATE.load(Ordering::Relaxed);
    if rate > 0 {
        Some(rate)
    } else {
        None
    }
}

pub fn set_dsd_source_channels(channels: u16) {
    let _guard = lock_dsd_context();
    CURRENT_DSD_SOURCE_CHANNELS.store(u32::from(channels), Ordering::Relaxed);
    DSD_CONTEXT_GENERATION.fetch_add(1, Ordering::AcqRel);
}

pub fn current_dsd_source_channels() -> Option<u16> {
    match CURRENT_DSD_SOURCE_CHANNELS.load(Ordering::Relaxed) {
        0 => None,
        channels => u16::try_from(channels).ok(),
    }
}

pub fn set_pending_volume(volume: f32) {
    PENDING_VOLUME.store(volume.to_bits(), Ordering::Relaxed);
    LAST_VOLUME.store(volume.to_bits(), Ordering::Relaxed);
}

pub fn take_pending_volume() -> Option<f32> {
    let bits = PENDING_VOLUME.load(Ordering::Relaxed);
    if bits == PENDING_VOLUME_NONE {
        return None;
    }
    PENDING_VOLUME.store(PENDING_VOLUME_NONE, Ordering::Relaxed);
    Some(f32::from_bits(bits))
}

pub fn last_volume() -> f32 {
    f32::from_bits(LAST_VOLUME.load(Ordering::Relaxed))
}

pub fn set_pending_crossfade(enabled: bool, duration_secs: f32) {
    PENDING_XF_ENABLED.store(if enabled { 1 } else { 0 }, Ordering::Relaxed);
    PENDING_XF_DURATION.store(duration_secs.to_bits(), Ordering::Relaxed);
}

pub fn set_pending_crossfade_curve(curve: crate::audio::crossfader::CrossfadeCurve) {
    let raw = match curve {
        crate::audio::crossfader::CrossfadeCurve::EqualPower => 0,
        crate::audio::crossfader::CrossfadeCurve::Linear => 1,
        crate::audio::crossfader::CrossfadeCurve::SquareRoot => 2,
        crate::audio::crossfader::CrossfadeCurve::SCurve => 3,
    };
    PENDING_XF_CURVE.store(raw, Ordering::Relaxed);
}

pub fn take_pending_crossfade() -> Option<(bool, f32, crate::audio::crossfader::CrossfadeCurve)> {
    let enabled_raw = PENDING_XF_ENABLED.swap(u8::MAX, Ordering::Relaxed);
    if enabled_raw == u8::MAX {
        return None;
    }
    let enabled = enabled_raw == 1;
    let dur_bits = PENDING_XF_DURATION.swap(0xFFFF_FFFF, Ordering::Relaxed);
    let duration_secs = if dur_bits == 0xFFFF_FFFF {
        3.0
    } else {
        f32::from_bits(dur_bits)
    };
    let curve_raw = PENDING_XF_CURVE.swap(u8::MAX, Ordering::Relaxed);
    let curve = match curve_raw {
        1 => crate::audio::crossfader::CrossfadeCurve::Linear,
        2 => crate::audio::crossfader::CrossfadeCurve::SquareRoot,
        3 => crate::audio::crossfader::CrossfadeCurve::SCurve,
        _ => crate::audio::crossfader::CrossfadeCurve::EqualPower,
    };
    Some((enabled, duration_secs, curve))
}

pub fn set_pending_equalizer(enabled: bool, preamp_db: f32, specs: Vec<EqBandSpec>) {
    *PENDING_EQ.lock().expect("pending eq poisoned") = Some((enabled, preamp_db, specs));
}

pub fn take_pending_equalizer() -> Option<(bool, f32, Vec<EqBandSpec>)> {
    PENDING_EQ.lock().expect("pending eq poisoned").take()
}

pub fn set_pending_crossfeed(level: u8) {
    PENDING_CROSSFEED.store(level as u32, Ordering::Relaxed);
}

pub fn take_pending_crossfeed() -> Option<u8> {
    let raw = PENDING_CROSSFEED.swap(u32::MAX, Ordering::Relaxed);
    if raw == u32::MAX {
        None
    } else {
        Some(raw as u8)
    }
}

pub(crate) fn with_audio_engine<T>(
    f: impl FnOnce(&crate::audio::engine::AudioEngineHandle) -> Result<T, String>,
) -> Result<T, String> {
    ENGINE_MANAGER.with_rust_handle(f)
}

pub(crate) fn read_audio_engine<T>(
    f: impl FnOnce(&crate::audio::engine::AudioEngineHandle) -> T,
) -> Option<T> {
    ENGINE_MANAGER.read_rust_handle(f)
}

pub(crate) fn ensure_audio_engine(preferred_sample_rate: Option<u32>) -> Result<(), String> {
    ENGINE_MANAGER.ensure_rust_engine(preferred_sample_rate, vec![], None)
}

fn ensure_dsd_audio_engine(
    preferred_sample_rate: Option<u32>,
    excluded: Vec<OutputStrategy>,
    dsd_mode: DsdOutputMode,
) -> Result<(), String> {
    ENGINE_MANAGER.ensure_rust_engine(preferred_sample_rate, excluded, Some(dsd_mode))
}

fn resolve_pcm_output_sample_rate(
    preferred_sample_rate: Option<u32>,
    negotiate_wire: bool,
) -> Result<Option<u32>, String> {
    #[cfg(all(feature = "uac2", target_os = "android"))]
    {
        use crate::uac2::DirectUsbFormatRequest::Pcm;
        return if negotiate_wire {
            crate::uac2::negotiate_android_direct_output_sample_rate(Pcm, preferred_sample_rate)
        } else {
            Ok(crate::uac2::preview_android_direct_output_sample_rate(
                Pcm,
                preferred_sample_rate,
            ))
        };
    }

    #[cfg(not(all(feature = "uac2", target_os = "android")))]
    {
        let _ = negotiate_wire;
        Ok(preferred_sample_rate)
    }
}

fn resolve_track_playback_output_sample_rate(
    preferred_sample_rate: Option<u32>,
    negotiate_wire: bool,
) -> Result<Option<u32>, String> {
    // Lying container headers (1 Hz ALAC stsd) must not become output configs.
    let preferred_sample_rate =
        preferred_sample_rate.filter(|rate| crate::audio::decoder::plausible_sample_rate(*rate));

    #[cfg(target_os = "android")]
    {
        let route_type = ENGINE_MANAGER.capability_route_type();
        #[cfg(feature = "uac2")]
        let usb_direct_active = crate::uac2::android_direct_usb_enabled();
        #[cfg(not(feature = "uac2"))]
        let usb_direct_active = false;
        let should_preserve_existing_rate = !ENGINE_MANAGER.is_high_res_mode_enabled()
            && !ENGINE_MANAGER.get_dap_bit_perfect_enabled()
            && matches!(route_type.as_str(), "unknown" | "internal" | "wired")
            && current_device_profile().is_some_and(|profile| profile.is_dap())
            && !usb_direct_active;
        if let Some(existing_rate) = should_preserve_existing_rate
            .then(|| read_audio_engine(|handle| handle.sample_rate()))
            .flatten()
            .filter(|rate| crate::audio::decoder::plausible_sample_rate(*rate))
        {
            return Ok(Some(existing_rate));
        }
    }

    resolve_pcm_output_sample_rate(preferred_sample_rate, negotiate_wire)
}

/// Resolve the wire format for the incoming DSD track. Raw DSD owns its
/// carrier clock; only decimated PCM can use the selected PCM output format.
fn resolve_dsd_engine_sample_rate(
    dsd_rate: DsdRate,
    source_channels: u16,
    effective_mode: DsdOutputMode,
    negotiate_wire: bool,
) -> Result<Option<u32>, String> {
    let native = effective_mode == DsdOutputMode::Native;
    if native || effective_mode == DsdOutputMode::Dop {
        let rate = if native {
            dsd_rate.byte_rate()
        } else {
            dsd_rate.dop_carrier_rate()
        };
        #[cfg(all(feature = "uac2", target_os = "android"))]
        if crate::uac2::android_direct_usb_enabled() {
            use crate::uac2::{
                AndroidDirectUsbPlaybackFormat, DirectUsbFormatRequest, DsdTransportMode,
            };
            let debug = crate::uac2::android_direct_debug_state();
            if debug.registered {
                let mut format = AndroidDirectUsbPlaybackFormat {
                    sample_rate: rate,
                    bit_depth: dsd_rate.dop_bits_per_frame(),
                    channels: source_channels,
                    is_dop: !native,
                    dsd_transport: DsdTransportMode::DoP,
                    dsd_bit_rate: 0,
                };
                if native {
                    format.bit_depth = 1;
                    format.dsd_transport = DsdTransportMode::Native;
                    format.dsd_bit_rate = dsd_rate.sample_rate();
                    if !negotiate_wire && debug.transport_format.as_deref() == Some("DSD") {
                        // Queueing must fit the currently open alternate.
                        if let Some(size @ (1 | 2 | 4)) = debug.transport_subslot_size {
                            format.sample_rate = rate / u32::from(size);
                        }
                    }
                } else if let Some(depth) = debug
                    .available_alt_settings
                    .iter()
                    .filter(|alt| {
                        alt.format_tag == "PCM"
                            && alt.channels == source_channels
                            && matches!(alt.bit_resolution, 24 | 32)
                            && alt.supports_sample_rate(rate)
                    })
                    .map(|alt| alt.bit_resolution)
                    .min()
                {
                    format.bit_depth = depth;
                }
                let request = DirectUsbFormatRequest::Dsd(format);
                return if negotiate_wire {
                    crate::uac2::negotiate_android_direct_output_sample_rate(request, Some(rate))
                } else {
                    Ok(crate::uac2::preview_android_direct_output_sample_rate(
                        request,
                        Some(rate),
                    ))
                };
            }
        }
        let _ = source_channels;
        return Ok(Some(rate));
    }
    let existing_rate = read_audio_engine(|handle| handle.sample_rate()).unwrap_or(0);
    let target = resolve_dsd_pcm_sample_rate(dsd_rate, existing_rate);
    log_info!(
        "[AUDIO] DSD PCM decimation: dsd_rate={} Hz, existing_engine={} Hz -> target={} Hz",
        dsd_rate.sample_rate(),
        existing_rate,
        target
    );
    resolve_pcm_output_sample_rate(Some(target), negotiate_wire)
}

fn verify_dsd_engine_rate(
    path: &PathBuf,
    mode: DsdOutputMode,
    engine_rate: u32,
) -> Result<(), String> {
    let expected_payload = match mode {
        DsdOutputMode::Native => DsdOutputMode::Native,
        DsdOutputMode::Dop => DsdOutputMode::Dop,
        _ => DsdOutputMode::PcmDecimation,
    };
    let actual_payload = read_audio_engine(|handle| handle.dsd_output_mode());
    if actual_payload != Some(expected_payload) {
        return Err(format!(
            "DSD {:?} playback requires an engine carrying {:?} payload, but the engine is carrying {:?}",
            mode, expected_payload, actual_payload
        ));
    }
    if !matches!(mode, DsdOutputMode::Native | DsdOutputMode::Dop) {
        return Ok(());
    }
    let decoder = open_dsd_decoder(path)
        .map_err(|e| format!("Failed to probe DSD rate for {}: {}", path.display(), e))?;
    let dsd_rate = DsdRate::from_sample_rate(decoder.sample_rate())
        .ok_or_else(|| format!("Unsupported DSD sample rate: {}", decoder.sample_rate()))?;
    let required_rate = match mode {
        DsdOutputMode::Native => {
            #[cfg(all(feature = "uac2", target_os = "android"))]
            if read_audio_engine(|handle| handle.output_runtime().direct_usb_active)
                .unwrap_or(false)
            {
                let debug = crate::uac2::android_direct_debug_state();
                let subslot = debug
                    .transport_subslot_size
                    .filter(|&s| matches!(s, 1 | 2 | 4))
                    .ok_or_else(|| "USB native DSD subslot is not verified".to_string())?;
                dsd_rate.sample_rate() / (8 * u32::from(subslot))
            } else {
                dsd_rate.byte_rate()
            }
            #[cfg(not(all(feature = "uac2", target_os = "android")))]
            {
                dsd_rate.byte_rate()
            }
        }
        DsdOutputMode::Dop => dsd_rate.dop_carrier_rate(),
        _ => return Ok(()),
    };
    if engine_rate != required_rate {
        return Err(format!(
            "DSD {:?} playback requires the output to run at exactly {} Hz, \
             but the engine is running at {} Hz. The current audio backend \
             does not support this DSD mode. Switch to PCM Decimation or \
             connect a DSD-capable DAC and enable direct USB mode.",
            mode, required_rate, engine_rate
        ));
    }
    Ok(())
}

fn verify_dop_passthrough(engine_rate: u32) -> Result<(), String> {
    let verified = read_audio_engine(|handle| {
        let rt = handle.output_runtime();
        rt.strategy == OutputStrategy::DsdDoP.as_str()
            && rt.actual_sample_rate == engine_rate
            && rt.requested_sample_rate == engine_rate
            && rt.passthrough_allowed
            && !rt.resampler_active
            && (!rt.direct_usb_active || rt.direct_usb_verified)
    });
    if verified.unwrap_or(false) {
        log::info!(
            "[AUDIO] DoP carrier pre-flight OK: wire_rate={}",
            engine_rate
        );
        return Ok(());
    }
    Err(format!(
        "DoP carrier verification failed at {} Hz; select PCM Decimation explicitly if needed",
        engine_rate
    ))
}

struct NegotiatedDsdPlayback {
    effective_mode: DsdOutputMode,
    output_sample_rate: u32,
    output_channels: usize,
}

fn direct_usb_dsd_policy_active() -> bool {
    #[cfg(all(feature = "uac2", target_os = "android"))]
    {
        crate::uac2::android_direct_usb_enabled()
            && crate::uac2::android_direct_debug_state().registered
    }
    #[cfg(not(all(feature = "uac2", target_os = "android")))]
    {
        false
    }
}

/// Negotiate and verify DSD delivery from the requested user policy:
/// Auto/Native = Native -> DoP -> PCM on internal routes, Prefer DoP =
/// DoP -> PCM, explicit PCM stays PCM. Direct USB keeps hard format errors
/// instead of silently substituting a carrier or PCM.
fn negotiate_dsd_playback(
    path: &PathBuf,
    dsd_rate: DsdRate,
    source_channels: u16,
) -> Result<NegotiatedDsdPlayback, String> {
    clear_dsd_native_failure();
    let requested_mode = current_dsd_output_mode();
    let initial_mode = effective_dsd_output_mode_for_rate_and_channels(
        requested_mode,
        Some(dsd_rate),
        Some(source_channels),
    );
    let direct_usb = direct_usb_dsd_policy_active();
    let mut effective_mode = initial_mode;
    log_info!(
        "[AUDIO] DSD negotiation: requested={:?} dsd_rate={} channels={} initial={:?} direct_usb={}",
        requested_mode,
        dsd_rate.sample_rate(),
        source_channels,
        effective_mode,
        direct_usb
    );
    if effective_mode == DsdOutputMode::Native {
        crate::audio::dsd_native_jni::dsd_track_preload_class();
    }

    let mut excluded_strategies: Vec<OutputStrategy> = Vec::new();
    let attempt_engine = |mode: DsdOutputMode, excluded: &[OutputStrategy]| -> Result<(), String> {
        let rate = resolve_dsd_engine_sample_rate(dsd_rate, source_channels, mode, true)?;
        ensure_dsd_audio_engine(rate, excluded.to_vec(), mode)
    };
    let exact_clock_verified = |mode: DsdOutputMode| -> Result<(), String> {
        let rate = with_audio_engine(|handle| Ok(handle.sample_rate()))?;
        verify_dsd_engine_rate(path, mode, rate)
    };
    let verify_dop = |mode: DsdOutputMode| -> Result<(), String> {
        exact_clock_verified(mode)?;
        let rate = with_audio_engine(|handle| Ok(handle.sample_rate()))?;
        verify_dop_passthrough(rate)
    };

    if effective_mode == DsdOutputMode::Native {
        if let Err(error) = attempt_engine(effective_mode, &excluded_strategies) {
            if direct_usb || !error.starts_with("DSD_NATIVE_FALLBACK:") {
                return Err(error);
            }
            record_dsd_native_failure(&error);
            log::info!(
                "[AUDIO] DSD Native unavailable ({}), trying DoP carrier",
                error
            );
            effective_mode = DsdOutputMode::Dop;
            excluded_strategies = vec![OutputStrategy::DsdNative];
        }
    }

    if effective_mode == DsdOutputMode::Dop {
        if let Err(error) = attempt_engine(effective_mode, &excluded_strategies) {
            if direct_usb {
                return Err(error);
            }
            log::info!(
                "[AUDIO] DoP carrier engine unavailable ({}), degrading to PCM decimation",
                error
            );
            effective_mode = DsdOutputMode::PcmDecimation;
            excluded_strategies = vec![OutputStrategy::DsdNative, OutputStrategy::DsdDoP];
        } else if let Err(error) = verify_dop(effective_mode) {
            if direct_usb {
                return Err(error);
            }
            log::info!(
                "[AUDIO] DoP pre-flight failed ({}), degrading to PCM decimation",
                error
            );
            effective_mode = DsdOutputMode::PcmDecimation;
            excluded_strategies = vec![OutputStrategy::DsdNative, OutputStrategy::DsdDoP];
        }
    }

    if effective_mode == DsdOutputMode::Native {
        if let Err(error) = exact_clock_verified(effective_mode) {
            if direct_usb {
                return Err(error);
            }
            record_dsd_native_failure(&error);
            log::info!(
                "[AUDIO] DSD Native clock verification failed ({}), trying DoP carrier",
                error
            );
            effective_mode = DsdOutputMode::Dop;
            excluded_strategies = vec![OutputStrategy::DsdNative];
            if let Err(dop_error) = attempt_engine(effective_mode, &excluded_strategies) {
                log::info!(
                    "[AUDIO] DoP fallback engine unavailable ({}), degrading to PCM decimation",
                    dop_error
                );
                effective_mode = DsdOutputMode::PcmDecimation;
                excluded_strategies = vec![OutputStrategy::DsdNative, OutputStrategy::DsdDoP];
            } else if let Err(dop_error) = verify_dop(effective_mode) {
                log::info!(
                    "[AUDIO] DoP fallback verification failed ({}), degrading to PCM decimation",
                    dop_error
                );
                effective_mode = DsdOutputMode::PcmDecimation;
                excluded_strategies = vec![OutputStrategy::DsdNative, OutputStrategy::DsdDoP];
            }
        }
    }

    if effective_mode == DsdOutputMode::PcmDecimation {
        let pcm_rate = resolve_dsd_pcm_sample_rate(dsd_rate, 0);
        ensure_dsd_audio_engine(
            resolve_pcm_output_sample_rate(Some(pcm_rate), true)?,
            excluded_strategies.clone(),
            DsdOutputMode::PcmDecimation,
        )?;
    }

    let (output_sample_rate, output_channels) =
        with_audio_engine(|handle| Ok((handle.sample_rate(), handle.channels())))?;
    verify_dsd_engine_rate(path, effective_mode, output_sample_rate)?;
    sync_engine_dsd_metadata(
        Some(dsd_rate.sample_rate()),
        Some(requested_mode),
        &excluded_strategies,
    );
    Ok(NegotiatedDsdPlayback {
        effective_mode,
        output_sample_rate,
        output_channels,
    })
}

/// Engine default when no rate preference is known — mirrors
/// `create_audio_engine`'s `preferred_sample_rate.unwrap_or(48_000)`.
const DEFAULT_ENGINE_SAMPLE_RATE: u32 = 48_000;

/// Output configuration a track needs if it is started with the full
/// `audio_play` negotiation. Gapless queueing is only valid when the live
/// engine already matches this plan; otherwise the engine must be
/// renegotiated (recreated) at the track boundary.
#[derive(Debug, Clone, Copy)]
struct TrackEnginePlan {
    /// Output rate the engine would run at for this track.
    sample_rate: u32,
    /// True when the track's samples must be pushed as raw DSD wire words
    /// (DoP carrier or native byte stream).
    is_raw: bool,
    /// Effective DSD delivery mode for DSD tracks; None for PCM.
    dsd_mode: Option<DsdOutputMode>,
    dsd_source_rate: Option<u32>,
}

/// Compute the engine configuration a track would require, mirroring the
/// negotiation `audio_play` performs for the same file.
fn plan_track_engine_config(path: &PathBuf) -> Result<TrackEnginePlan, String> {
    match detect_file_type(path) {
        crate::audio::decoder_handle::FileType::Dsd => {
            let decoder = open_dsd_decoder(path)
                .map_err(|e| format!("Failed to probe DSD rate for {}: {}", path.display(), e))?;
            let dsd_rate = DsdRate::from_sample_rate(decoder.sample_rate())
                .ok_or_else(|| format!("Unsupported DSD sample rate: {}", decoder.sample_rate()))?;
            let mode = effective_dsd_output_mode_for_rate_and_channels(
                current_dsd_output_mode(),
                Some(dsd_rate),
                Some(decoder.channels()),
            );
            let sample_rate =
                resolve_dsd_engine_sample_rate(dsd_rate, decoder.channels(), mode, false)?
                    .unwrap_or(DEFAULT_ENGINE_SAMPLE_RATE);
            Ok(TrackEnginePlan {
                sample_rate,
                is_raw: matches!(mode, DsdOutputMode::Dop | DsdOutputMode::Native),
                dsd_mode: Some(mode),
                dsd_source_rate: Some(dsd_rate.sample_rate()),
            })
        }
        crate::audio::decoder_handle::FileType::Standard => {
            let probe_result = probe_file(path.as_path())
                .map_err(|error| format!("Failed to probe {}: {}", path.display(), error))?;
            let sample_rate = resolve_track_playback_output_sample_rate(
                Some(probe_result.source_info.original_sample_rate),
                false,
            )?
            .unwrap_or(DEFAULT_ENGINE_SAMPLE_RATE);
            Ok(TrackEnginePlan {
                sample_rate,
                is_raw: false,
                dsd_mode: None,
                dsd_source_rate: None,
            })
        }
        crate::audio::decoder_handle::FileType::WavPack => {
            let sample_rate = resolve_track_playback_output_sample_rate(
                crate::audio::wavpack_thread::wavpack_pcm_sample_rate(path),
                false,
            )?
            .unwrap_or(DEFAULT_ENGINE_SAMPLE_RATE);
            Ok(TrackEnginePlan {
                sample_rate,
                is_raw: false,
                dsd_mode: None,
                dsd_source_rate: None,
            })
        }
    }
}

/// Raw wire mode (native DSD or DoP), or None for PCM, including decimated DSD.
/// The exact encoding matters: DSD1024 DoP and DSD2048 native U32 can share the
/// same numeric clock, but the engine pipeline cannot switch between them.
fn raw_wire_mode(mode: Option<DsdOutputMode>) -> Option<DsdOutputMode> {
    mode.filter(|mode| matches!(mode, DsdOutputMode::Dop | DsdOutputMode::Native))
}

/// True when a track can ride the live engine's fixed clock and pipeline
/// state without renegotiation. DSD↔PCM, native-vs-DoP, and rate-changing
/// boundaries cannot be gapless: queueing them would push the decoder into
/// the old clock or raw-DSD pipeline (audible distortion). The caller skips
/// the queue and the track-ended fallback replays with full renegotiation.
fn queue_compatible_with_engine(
    engine_sample_rate: u32,
    engine_dsd_mode: Option<DsdOutputMode>,
    plan: &TrackEnginePlan,
) -> bool {
    engine_sample_rate == plan.sample_rate
        && raw_wire_mode(engine_dsd_mode) == raw_wire_mode(plan.dsd_mode)
}

/// What to do with a successor track against the live engine's fixed config.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum QueuePlanDecision {
    /// Same clock and pipeline: queue as-is for gapless/crossfade.
    Compatible,
    /// Crossfade pins the output clock: decode the successor at the engine
    /// rate so the boundary can still crossfade.
    PinResampleToEngineRate,
    /// Let the track-ended fallback renegotiate the output.
    Skip,
}

/// Decide how to queue a successor against the live engine.
///
/// `queue_compatible_with_engine` alone can never fade a rate-changing
/// boundary because the successor is skipped. While crossfade pins the output
/// clock, PCM successors (never DSD/raw) are decoded at the engine rate
/// instead.
fn decide_queue_plan(
    engine_sample_rate: u32,
    engine_dsd_mode: Option<DsdOutputMode>,
    plan: &TrackEnginePlan,
    crossfade_pins_output_rate: bool,
) -> QueuePlanDecision {
    if queue_compatible_with_engine(engine_sample_rate, engine_dsd_mode, plan) {
        return QueuePlanDecision::Compatible;
    }
    let engine_is_raw = raw_wire_mode(engine_dsd_mode).is_some();
    if crossfade_pins_output_rate && !engine_is_raw && !plan.is_raw && plan.dsd_mode.is_none() {
        return QueuePlanDecision::PinResampleToEngineRate;
    }
    QueuePlanDecision::Skip
}

fn prepare_decoder_source(
    path: &PathBuf,
    planned_dsd_mode: Option<DsdOutputMode>,
    output_sample_rate: u32,
    output_channels: usize,
    range: PlaybackRange,
) -> Result<(crate::audio::source::AudioSource, DecoderHandle), String> {
    match detect_file_type(path) {
        crate::audio::decoder_handle::FileType::Dsd => {
            // Use the per-track mode from the plan when available; fall back
            // to the current-track-derived mode for callers without a plan.
            let effective_mode = planned_dsd_mode
                .unwrap_or_else(|| effective_dsd_output_mode(current_dsd_output_mode()));
            verify_dsd_engine_rate(path, effective_mode, output_sample_rate)?;
            let (source, thread) = DsdDecoderThread::spawn(
                path.clone(),
                effective_mode,
                output_sample_rate,
                output_channels,
            )
            .map_err(|e| format!("Failed to decode DSD {}: {}", path.display(), e))?;
            Ok((source, DecoderHandle::Dsd(thread)))
        }
        crate::audio::decoder_handle::FileType::WavPack => {
            let (source, handle) =
                WavpackDecoderThread::spawn(path.clone(), output_sample_rate, output_channels)
                    .map_err(|e| format!("Failed to decode WavPack {}: {}", path.display(), e))?;
            Ok((source, handle))
        }
        crate::audio::decoder_handle::FileType::Standard => {
            let probe_result = probe_file(path.as_path())
                .map_err(|error| format!("Failed to probe {}: {}", path.display(), error))?;
            let file_rate = probe_result.source_info.original_sample_rate;
            if output_sample_rate != file_rate {
                log_warn!(
                    "[AUDIO] engine_sample_rate_hz={} decoded_file_sample_rate_hz={} — decoder resampling active",
                    output_sample_rate,
                    file_rate
                );
            } else {
                log_info!(
                    "[AUDIO] engine_sample_rate_hz matches decoded_file_sample_rate_hz ({} Hz); decoder resampling off",
                    file_rate
                );
            }

            let (source, thread) = DecoderThread::spawn_from_probe_result(
                probe_result,
                output_sample_rate,
                output_channels,
                None,
                range,
            )
            .map_err(|error| format!("Failed to decode {}: {}", path.display(), error))?;
            Ok((source, DecoderHandle::Symphonia(thread)))
        }
    }
}

// ============================================================================
// SHARED TYPES (available on all platforms)
// ============================================================================

/// Progress information returned to Dart.
#[derive(Debug, Clone)]
pub struct AudioProgress {
    /// Current position in seconds
    pub position_secs: f64,
    /// Total duration in seconds (if known)
    pub duration_secs: Option<f64>,
    /// Buffer fill level (0.0 to 1.0)
    pub buffer_level: f32,
}

/// Audio event types for Dart.
#[derive(Debug, Clone)]
pub enum AudioEventType {
    StateChanged {
        state: String,
    },
    Progress {
        position_secs: f64,
        duration_secs: Option<f64>,
        buffer_level: f32,
    },
    TrackEnded {
        source: SourceIdentity,
        next_playback_id: Option<u64>,
    },
    CrossfadeStarted {
        from: SourceIdentity,
        to: SourceIdentity,
    },
    Error {
        message: String,
    },
    NextTrackReady {
        source: SourceIdentity,
    },
}

/// Crossfade curve type for Dart.
#[derive(Debug, Clone, Copy)]
pub enum CrossfadeCurveType {
    EqualPower,
    Linear,
    SquareRoot,
    SCurve,
}

/// The currently available output capability classes for engine selection.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AudioCapabilityType {
    UsbDac,
    HiResInternal,
    Standard,
}

impl From<AudioCapability> for AudioCapabilityType {
    fn from(value: AudioCapability) -> Self {
        match value {
            AudioCapability::UsbDac => Self::UsbDac,
            AudioCapability::HiResInternal => Self::HiResInternal,
            AudioCapability::Standard => Self::Standard,
        }
    }
}

impl From<AudioCapabilityType> for AudioCapability {
    fn from(value: AudioCapabilityType) -> Self {
        match value {
            AudioCapabilityType::UsbDac => Self::UsbDac,
            AudioCapabilityType::HiResInternal => Self::HiResInternal,
            AudioCapabilityType::Standard => Self::Standard,
        }
    }
}

#[derive(Debug, Clone)]
pub struct AudioCapabilityInfo {
    pub capabilities: Vec<AudioCapabilityType>,
    pub route_type: String,
    pub route_label: Option<String>,
    pub max_sample_rate: Option<u32>,
}

#[derive(Debug, Clone, Serialize)]
pub struct AudioRuntimeDebugState {
    pub manager_engine: String,
    pub rust_initialized: bool,
    pub output_signature: Option<String>,
    pub sample_rate: Option<u32>,
    pub channels: Option<usize>,
}

#[derive(Debug, Clone, Serialize)]
pub struct AudioRuntimeDebugJsonState {
    pub manager_engine: String,
    pub rust_initialized: bool,
    pub output_signature: Option<String>,
    pub sample_rate: Option<u32>,
    pub channels: Option<usize>,
    pub output_strategy: Option<String>,
    pub requested_sample_rate: Option<u32>,
    pub actual_sample_rate: Option<u32>,
    pub resampler_active: Option<bool>,
    pub passthrough_allowed: Option<bool>,
    pub verification_reason: Option<String>,
    pub direct_usb_active: Option<bool>,
    pub direct_usb_verified: Option<bool>,
    pub dsd_source_rate: Option<u32>,
    pub dsd_effective_mode: Option<String>,
    pub dsd_wire_rate: Option<u32>,
    pub dsd_transport: Option<String>,
    pub active_audio_api: Option<String>,
}

impl From<AudioCapabilitySnapshot> for AudioCapabilityInfo {
    fn from(value: AudioCapabilitySnapshot) -> Self {
        Self {
            capabilities: value.capabilities.into_iter().map(Into::into).collect(),
            route_type: value.route_type,
            route_label: value.route_label,
            max_sample_rate: value.max_sample_rate,
        }
    }
}

impl From<AudioCapabilityInfo> for AudioCapabilitySnapshot {
    fn from(value: AudioCapabilityInfo) -> Self {
        AudioCapabilitySnapshot {
            capabilities: value.capabilities.into_iter().map(Into::into).collect(),
            route_type: value.route_type,
            route_label: value.route_label,
            max_sample_rate: value.max_sample_rate,
        }
        .normalize()
    }
}

// ============================================================================
// API FUNCTIONS
// ============================================================================

/// Check if native audio is available on this platform.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_is_native_available() -> bool {
    // Native audio is now available on all platforms including Android
    true
}

/// Initialize the audio engine.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_init() -> Result<(), String> {
    crate::assert_android_debug_logging();
    ENGINE_MANAGER.init();
    Ok(())
}

/// Check if the audio engine is initialized.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_is_initialized() -> bool {
    ENGINE_MANAGER.is_rust_initialized()
}

/// Enable or disable high-res mode. When enabled, the Rust engine is allowed
/// to initialize even if a DAC is not currently detected.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_set_high_res_mode(enabled: bool) {
    ENGINE_MANAGER.set_high_res_mode(enabled);
    #[cfg(all(feature = "uac2", target_os = "android"))]
    crate::uac2::set_android_direct_usb_enabled(!enabled);
}

/// Sync the Bit-perfect (DAP Internal) preference from Dart so the Rust engine manager
/// can factor it into engine selection and reuse decisions.
/// When toggled at runtime, the running engine's pipeline mode is switched
/// between Passthrough (bit-perfect) and Dsp (full processing) on DAP devices.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_set_dap_bit_perfect_enabled(enabled: bool) {
    ENGINE_MANAGER.set_dap_bit_perfect_enabled(enabled);

    #[cfg(target_os = "android")]
    {
        let is_dap = current_device_profile()
            .as_ref()
            .is_some_and(|p| p.is_dap());
        if is_dap {
            if let Err(e) = with_audio_engine(|handle| {
                if handle.output_runtime().direct_usb_active {
                    return Ok(());
                }
                handle.set_pipeline_mode_passthrough(enabled)
            }) {
                log::warn!(
                    "audio_set_dap_bit_perfect_enabled({}): runtime pipeline switch skipped — {}",
                    enabled,
                    e
                );
            }
        }
    }
    #[cfg(not(target_os = "android"))]
    let _ = enabled;
}

/// Set the callback's base pipeline mode, retaining the policy across direct
/// USB engine recreation.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_set_pipeline_mode_passthrough(enabled: bool) -> Result<(), String> {
    #[cfg(all(feature = "uac2", target_os = "android"))]
    if crate::uac2::set_android_usb_pcm_passthrough(enabled) {
        return read_audio_engine(|handle| {
            let runtime = handle.output_runtime();
            if !runtime.direct_usb_active {
                return Ok(());
            }
            handle.set_pipeline_mode_passthrough(enabled && runtime.passthrough_allowed)
        })
        .unwrap_or(Ok(()));
    }
    with_audio_engine(|handle| handle.set_pipeline_mode_passthrough(enabled))
}

/// Bypass Direct USB DSP while keeping master gain for the writer, without
/// claiming bit-perfect passthrough. Retains policy across engine recreation.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_set_pipeline_mode_volume_only(enabled: bool) -> Result<(), String> {
    #[cfg(all(feature = "uac2", target_os = "android"))]
    if crate::uac2::set_android_usb_volume_only(enabled) {
        return read_audio_engine(|handle| {
            let runtime = handle.output_runtime();
            if !runtime.direct_usb_active {
                return Ok(());
            }
            handle.set_pipeline_mode_volume_only(enabled)
        })
        .unwrap_or(Ok(()));
    }
    with_audio_engine(|handle| {
        if !enabled {
            handle.set_pipeline_mode_volume_only(false)
        } else {
            Ok(())
        }
    })
}

/// Sync the preferred Android audio API (AAudio / OpenSL ES / Auto) from Dart.
/// The change is staged on the engine manager and applied on the next engine
/// (re)initialization — the live stream is reopened when the preference no
/// longer matches the value the running engine was built with. On non-Android
/// targets this is a no-op (cpal has no AudioApi selection).
#[flutter_rust_bridge::frb(sync)]
pub fn audio_set_audio_api(preference: AudioApiPreference) {
    ENGINE_MANAGER.set_audio_api_preference(preference);
}

/// Read the currently-staged Android audio-API preference. Returns the string
/// key ("auto" / "aaudio" / "opensles") so Dart can mirror UI selection without
/// importing the generated enum mirror.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_get_audio_api() -> String {
    ENGINE_MANAGER
        .get_audio_api_preference()
        .as_str()
        .to_string()
}

/// Toggle experimental 432 Hz tuning. When enabled the engine leaves bit-perfect
/// passthrough, runs the DSP path, and pins playback speed at 432/440.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_set_432hz_tuning_enabled(enabled: bool) {
    ENGINE_MANAGER.set_432hz_tuning_enabled(enabled);
}

/// Set the DSD output mode from Dart. 0 = PCM decimation, 1 = DoP, 2 = Native, 3 = Auto.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_set_dsd_output_mode(mode: u8) {
    DSD_OUTPUT_MODE.store(mode.min(3), Ordering::Relaxed);
}

/// Toggle DSD bit-reverse override. When on, inverts the bit-order normalization
/// so that MSB-first sources get reversed and LSB-first sources pass through.
/// Use this to diagnose white-noise from wrong bit order.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_set_dsd_bit_reverse_override(enabled: bool) {
    crate::audio::dsd_engine::output::set_dsd_bit_reverse_override(enabled);
}

/// Wire-packing variant for the DAP-internal native-DSD shim transport:
/// 0 = Auto/BE-MSB, 1 = LE-MSB, 2 = BE-LSB, 3 = LE-LSB. Wrong = hiss.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_set_sas_wire_variant(variant: u8) {
    crate::audio::dsd_sas_shim::set_wire_variant(variant.min(3));
}

/// Wire byte grouping (subslot width) for the DAP-internal native-DSD shim:
/// 0 = U32 (legacy), 1 = U16, 2 = U8 (byte-interleaved). Wrong = hiss.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_set_sas_wire_grouping(grouping: u8) {
    crate::audio::dsd_sas_shim::set_wire_grouping(grouping);
}

/// Force the native-DSD wire byte order on the USB direct transport (DSD_U32
/// packing). Pass `None` to defer to the device quirk (auto). Use to diagnose
/// channel-swapped or noisy DSD from a wrong byte-order assumption.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_set_dsd_big_endian_override(value: Option<bool>) {
    crate::audio::dsd_engine::output::set_dsd_big_endian_override(value);
}

/// Force the native-DSD subslot size (1=DSD_U8, 2=DSD_U16, 4=DSD_U32) on the
/// USB direct transport. Pass `None` to defer to the descriptor / device quirk.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_set_dsd_subslot_override(value: Option<u8>) {
    crate::audio::dsd_engine::output::set_dsd_subslot_override(value);
}

/// Update the current platform capability snapshot used for engine selection.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_set_capability_info(info: AudioCapabilityInfo) {
    ENGINE_MANAGER.set_capability_snapshot(info.into());
}

/// Inspect the current capability snapshot after native detection and platform hints are merged.
pub fn audio_get_capability_info(
    preferred_sample_rate: Option<u32>,
) -> Result<AudioCapabilityInfo, String> {
    ENGINE_MANAGER
        .capability_snapshot(preferred_sample_rate)
        .map(Into::into)
}

/// Return the currently selected engine.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_get_active_engine() -> String {
    match ENGINE_MANAGER.current_engine() {
        Some(AudioEngine::Default) => "default".to_string(),
        Some(AudioEngine::Rust) => "rust".to_string(),
        None => "uninitialized".to_string(),
    }
}

pub fn audio_get_runtime_debug_state() -> AudioRuntimeDebugState {
    let manager_engine = audio_get_active_engine();
    let rust_initialized = audio_is_initialized();
    let handle_state = read_audio_engine(|handle| {
        (
            handle.output_signature().to_string(),
            handle.sample_rate(),
            handle.channels(),
        )
    });

    AudioRuntimeDebugState {
        manager_engine,
        rust_initialized,
        output_signature: handle_state
            .as_ref()
            .map(|(signature, _, _)| signature.clone()),
        sample_rate: handle_state
            .as_ref()
            .map(|(_, sample_rate, _)| *sample_rate),
        channels: handle_state.as_ref().map(|(_, _, channels)| *channels),
    }
}

pub fn audio_get_runtime_debug_json_state() -> AudioRuntimeDebugJsonState {
    let base = audio_get_runtime_debug_state();
    let output_runtime = read_audio_engine(|handle| handle.output_runtime().clone());

    AudioRuntimeDebugJsonState {
        manager_engine: base.manager_engine,
        rust_initialized: base.rust_initialized,
        output_signature: base.output_signature,
        sample_rate: base.sample_rate,
        channels: base.channels,
        output_strategy: output_runtime.as_ref().map(|state| state.strategy.clone()),
        requested_sample_rate: output_runtime
            .as_ref()
            .map(|state| state.requested_sample_rate),
        actual_sample_rate: output_runtime
            .as_ref()
            .map(|state| state.actual_sample_rate),
        resampler_active: output_runtime.as_ref().map(|state| state.resampler_active),
        passthrough_allowed: output_runtime
            .as_ref()
            .map(|state| state.passthrough_allowed),
        verification_reason: output_runtime
            .as_ref()
            .and_then(|state| state.verification_reason.clone()),
        direct_usb_active: output_runtime.as_ref().map(|state| state.direct_usb_active),
        direct_usb_verified: output_runtime
            .as_ref()
            .map(|state| state.direct_usb_verified),
        dsd_source_rate: output_runtime
            .as_ref()
            .and_then(|state| state.dsd_source_rate),
        dsd_effective_mode: output_runtime
            .as_ref()
            .and_then(|state| state.dsd_effective_mode.clone()),
        dsd_wire_rate: output_runtime
            .as_ref()
            .and_then(|state| state.dsd_wire_rate),
        dsd_transport: output_runtime
            .as_ref()
            .and_then(|state| state.dsd_transport.clone()),
        active_audio_api: output_runtime
            .as_ref()
            .and_then(|state| state.active_audio_api.clone()),
    }
}

/// Engine diagnostics JSON for the Android JNI payload. The FRB-exported
/// `AudioRuntimeDebugJsonState` stays signature-stable; fallback metadata is
/// merged here for diagnostics only.
#[flutter_rust_bridge::frb(ignore)]
pub(crate) fn engine_debug_json() -> serde_json::Value {
    let mut value = serde_json::to_value(audio_get_runtime_debug_json_state())
        .unwrap_or(serde_json::Value::Null);
    let runtime = read_audio_engine(|handle| handle.output_runtime().clone());
    let active_source = read_audio_engine(|handle| handle.active_source_diagnostics()).flatten();
    if let Some(object) = value.as_object_mut() {
        object.insert(
            "dsd_requested_mode".to_string(),
            serde_json::json!(runtime
                .as_ref()
                .and_then(|state| state.dsd_requested_mode.clone())),
        );
        object.insert(
            "dsd_fallback_reason".to_string(),
            serde_json::json!(runtime
                .as_ref()
                .and_then(|state| state.dsd_fallback_reason.clone())),
        );
        if let Some((identity, source)) = &active_source {
            object.insert(
                "active_source_path".to_string(),
                serde_json::json!(identity.path),
            );
            object.insert(
                "active_source_playback_id".to_string(),
                serde_json::json!(identity.playback_id),
            );
            object.insert(
                "active_source_original_sample_rate".to_string(),
                serde_json::json!(source.original_sample_rate),
            );
            object.insert(
                "active_source_output_sample_rate".to_string(),
                serde_json::json!(source.output_sample_rate),
            );
            object.insert(
                "active_source_bits_per_sample".to_string(),
                serde_json::json!(source.bits_per_sample),
            );
            object.insert(
                "active_source_channels".to_string(),
                serde_json::json!(source.channels),
            );
            object.insert(
                "active_source_source_channels".to_string(),
                serde_json::json!(source.source_channels),
            );
            object.insert(
                "active_source_resampled".to_string(),
                serde_json::json!(source.resampled),
            );
            object.insert(
                "active_source_remixed".to_string(),
                serde_json::json!(source.remixed),
            );
            object.insert(
                "active_source_dsd_mode".to_string(),
                serde_json::json!(source.dsd_mode.map(|mode| match mode {
                    DsdOutputMode::Native => "native",
                    DsdOutputMode::Dop => "dop",
                    DsdOutputMode::PcmDecimation | DsdOutputMode::Auto => "pcm",
                })),
            );
            match source.dsd_mode {
                Some(mode) => {
                    let effective = match mode {
                        DsdOutputMode::Native => "native",
                        DsdOutputMode::Dop => "dop",
                        DsdOutputMode::PcmDecimation | DsdOutputMode::Auto => "pcm",
                    };
                    object.insert(
                        "dsd_source_rate".to_string(),
                        serde_json::json!(source.original_sample_rate),
                    );
                    object.insert(
                        "dsd_effective_mode".to_string(),
                        serde_json::json!(effective),
                    );
                    object.insert(
                        "dsd_wire_rate".to_string(),
                        serde_json::json!(runtime
                            .as_ref()
                            .map(|state| state.actual_sample_rate)
                            .unwrap_or(source.output_sample_rate)),
                    );
                    let transport = runtime
                        .as_ref()
                        .and_then(|state| state.dsd_transport.clone());
                    let transport = match mode {
                        DsdOutputMode::Native => transport
                            .filter(|value| !value.contains("dop") && !value.contains("pcm"))
                            .unwrap_or_else(|| "native-dsd".to_string()),
                        DsdOutputMode::Dop => transport
                            .filter(|value| value.contains("dop"))
                            .unwrap_or_else(|| "dop".to_string()),
                        DsdOutputMode::PcmDecimation | DsdOutputMode::Auto => transport
                            .filter(|value| value.contains("pcm"))
                            .unwrap_or_else(|| "pcm".to_string()),
                    };
                    object.insert("dsd_transport".to_string(), serde_json::json!(transport));
                    object.insert(
                        "dsd_requested_mode".to_string(),
                        serde_json::json!(runtime
                            .as_ref()
                            .and_then(|state| state.dsd_requested_mode.clone())
                            .unwrap_or_else(|| {
                                dsd_output_mode_label(current_dsd_output_mode()).to_string()
                            })),
                    );
                }
                None => {
                    // PCM output must never inherit DSD metadata from a queued
                    // successor or the previous track.
                    for key in [
                        "dsd_source_rate",
                        "dsd_effective_mode",
                        "dsd_wire_rate",
                        "dsd_transport",
                        "dsd_requested_mode",
                        "dsd_fallback_reason",
                    ] {
                        object.insert(key.to_string(), serde_json::Value::Null);
                    }
                }
            }
        }
    }
    value
}

/// Callback starvation counters for the Android diagnostics JSON only.
#[flutter_rust_bridge::frb(ignore)]
pub(crate) fn dsd_callback_debug_json() -> serde_json::Value {
    let stats = read_audio_engine(|handle| handle.dsd_starve_stats());
    serde_json::json!({
        "starved_samples": stats.map(|(samples, _)| samples),
        "lock_misses": stats.map(|(_, misses)| misses),
    })
}

/// Managed-output burst telemetry for the Android diagnostics JSON only.
/// Distinguishes device-provided callback sizes from app-side scratch
/// capacity so oversized Bluetooth bursts are visible in logs.
#[flutter_rust_bridge::frb(ignore)]
pub(crate) fn managed_output_debug_json() -> serde_json::Value {
    #[cfg(target_os = "android")]
    let scratch_frames = crate::audio::engine::ANDROID_DIRECT_SCRATCH_FRAMES;
    #[cfg(not(target_os = "android"))]
    let scratch_frames = 0usize;

    let managed = read_audio_engine(|handle| handle.managed_output_stats());
    let pcm = read_audio_engine(|handle| handle.pcm_callback_stats());
    serde_json::json!({
        "burst_frames_max": managed.map(|stats| stats.burst_frames_max),
        "burst_chunked_count": managed.map(|stats| stats.burst_chunked_count),
        "callback_count": managed.map(|stats| stats.callback_count),
        "callback_frames_total": managed.map(|stats| stats.callback_frames_total),
        "callback_duration_us_max": managed.map(|stats| stats.callback_duration_us_max),
        "callback_overruns": managed.map(|stats| stats.callback_overruns),
        "xrun_count_supported": managed.map(|stats| stats.xrun_count_supported),
        "xrun_count": managed.and_then(|stats| stats.xrun_count),
        "frames_per_burst": managed.map(|stats| stats.frames_per_burst),
        "buffer_size_frames": managed.map(|stats| stats.buffer_size_frames),
        "buffer_capacity_frames": managed.map(|stats| stats.buffer_capacity_frames),
        "scratch_frames": scratch_frames,
        "pcm_callback": {
            "source_lock_misses": pcm.map(|stats| stats.source_lock_misses),
            "crossfader_lock_misses": pcm.map(|stats| stats.crossfader_lock_misses),
            "mix_buffer_lock_misses": pcm.map(|stats| stats.mix_buffer_lock_misses),
            "speed_lock_misses": pcm.map(|stats| stats.speed_lock_misses),
            "starved_samples": pcm.map(|stats| stats.starved_samples),
            "skipped_pitch": pcm.map(|stats| stats.skipped_pitch),
            "skipped_eq": pcm.map(|stats| stats.skipped_eq),
            "skipped_crossfeed": pcm.map(|stats| stats.skipped_crossfeed),
            "skipped_fx": pcm.map(|stats| stats.skipped_fx),
            "skipped_convolver": pcm.map(|stats| stats.skipped_convolver),
            "skipped_dynamics": pcm.map(|stats| stats.skipped_dynamics),
            "peak": pcm.map(|stats| stats.peak),
            "clipped_samples": pcm.map(|stats| stats.clipped_samples),
            "non_finite_samples": pcm.map(|stats| stats.non_finite_samples),
        },
    })
}

/// Detect whether a DAC is present before attempting Rust engine initialization.
pub fn audio_is_dac_available(preferred_sample_rate: Option<u32>) -> Result<bool, String> {
    ENGINE_MANAGER.is_dac_available(preferred_sample_rate)
}

/// Prepare the Rust audio engine for the requested output rate before playback starts.
pub fn audio_prepare_engine(preferred_sample_rate: Option<u32>) -> Result<(), String> {
    #[cfg(all(feature = "uac2", target_os = "android"))]
    let preferred_sample_rate = crate::uac2::negotiate_android_direct_output_sample_rate(
        crate::uac2::DirectUsbFormatRequest::Prepared,
        preferred_sample_rate,
    )?;
    ensure_audio_engine(preferred_sample_rate)
}

/// discover the actual sample rate before the USB engine is configured. Used by
/// Dart when song metadata lacks sampleRate/bitDepth, to avoid falling back to
/// just_audio and to avoid configuring the USB DAC clock at the wrong rate.
pub struct AudioProbeFormat {
    pub sample_rate: u32,
    pub channels: u16,
    pub bits_per_sample: Option<u32>,
}

pub fn audio_probe_format(path: String) -> Result<AudioProbeFormat, String> {
    use std::fs::File;
    use std::path::Path;
    use symphonia::core::codecs::audio::CODEC_ID_NULL_AUDIO;
    use symphonia::core::codecs::CodecParameters;
    use symphonia::core::formats::probe::Hint;
    use symphonia::core::formats::FormatOptions;
    use symphonia::core::io::MediaSourceStream;
    use symphonia::core::meta::MetadataOptions;

    let path_obj = Path::new(&path);
    let file = File::open(path_obj).map_err(|e| format!("Failed to open file: {}", e))?;
    let mss = MediaSourceStream::new(Box::new(file), Default::default());
    let mut hint = Hint::new();
    if let Some(ext) = path_obj.extension().and_then(|e| e.to_str()) {
        hint.with_extension(ext);
    }
    let probed = symphonia::default::get_probe()
        .probe(
            &hint,
            mss,
            FormatOptions::default(),
            MetadataOptions::default(),
        )
        .map_err(|e| format!("Failed to probe format: {}", e))?;
    let track = probed
        .tracks()
        .iter()
        .find(|t| {
            matches!(
                &t.codec_params,
                Some(CodecParameters::Audio(p)) if p.codec != CODEC_ID_NULL_AUDIO
            )
        })
        .ok_or("No audio track found".to_string())?;
    let cp = track
        .codec_params
        .as_ref()
        .and_then(|p| p.audio())
        .ok_or("No audio track found".to_string())?;
    Ok(AudioProbeFormat {
        sample_rate: cp
            .sample_rate
            .filter(|rate| *rate > 0)
            .ok_or_else(|| "File does not report a sample rate".to_string())?,
        channels: cp
            .channels
            .as_ref()
            .map(|c| c.count() as u16)
            .filter(|channels| *channels > 0)
            .ok_or_else(|| "File does not report its channel count".to_string())?,
        bits_per_sample: cp.bits_per_sample,
    })
}

fn playback_range_for_path(
    path: &std::path::Path,
    start_secs: Option<f64>,
    end_secs: Option<f64>,
) -> Result<PlaybackRange, String> {
    let range = PlaybackRange {
        start_secs: start_secs.unwrap_or(0.0),
        end_secs,
    }
    .validate()?;
    if range != PlaybackRange::default()
        && !matches!(
            detect_file_type(path),
            crate::audio::decoder_handle::FileType::Standard
        )
    {
        return Err("CUE playback ranges are not supported for DSD/WavPack sources".to_string());
    }
    Ok(range)
}

#[cfg(all(target_os = "android", feature = "uac2"))]
#[derive(Clone, PartialEq, Eq)]
enum UsbReconnectTarget {
    Device(String),
    Idle(u64),
    Cancelled(Option<u64>),
}

// Scoped by a serialized PlayerService reconnect request. This also covers
// the second engine negotiation after the decoder discovers the actual rate.
#[cfg(all(target_os = "android", feature = "uac2"))]
static USB_RECONNECT_TARGET: Lazy<parking_lot::Mutex<Option<UsbReconnectTarget>>> =
    Lazy::new(|| parking_lot::Mutex::new(None));

#[cfg(all(target_os = "android", feature = "uac2"))]
pub(crate) fn set_android_usb_reconnect_target(device_name: Option<String>, cancel: bool) {
    let mut target = USB_RECONNECT_TARGET.lock();
    if cancel {
        if let Some(current) = target.as_ref() {
            let idle = match current {
                UsbReconnectTarget::Idle(ticket) => Some(*ticket),
                UsbReconnectTarget::Cancelled(ticket) => *ticket,
                UsbReconnectTarget::Device(_) => None,
            };
            *target = Some(UsbReconnectTarget::Cancelled(idle));
        }
    } else {
        *target = device_name.map(UsbReconnectTarget::Device);
    }
}

#[cfg(all(target_os = "android", feature = "uac2"))]
pub(crate) fn armed_usb_idle_resume() -> Option<u64> {
    let target = USB_RECONNECT_TARGET.lock();
    match target.as_ref() {
        Some(UsbReconnectTarget::Idle(ticket)) => Some(*ticket),
        Some(UsbReconnectTarget::Cancelled(ticket)) => *ticket,
        _ => None,
    }
}

/// Release a genuinely paused direct USB output, keeping the registered DAC.
/// Returns a ticket that cannot be reused after USB registration changes.
pub fn audio_release_paused_usb_output() -> Result<Option<u64>, String> {
    #[cfg(all(target_os = "android", feature = "uac2"))]
    {
        if !read_audio_engine(|handle| {
            handle.state() == PlaybackState::Paused && handle.output_runtime().direct_usb_active
        })
        .unwrap_or(false)
        {
            return Ok(None);
        }
        let Some(ticket) = crate::uac2::capture_usb_idle_resume()? else {
            return Ok(None);
        };
        if let Err(error) = ENGINE_MANAGER.shutdown() {
            if ENGINE_MANAGER.is_rust_initialized() {
                crate::uac2::forget_usb_idle_resume(ticket);
                return Err(error);
            }
            // The manager detached the handle before teardown failed. Keep
            // the paused source marked closed instead of resuming a dead handle.
            log::error!("Direct USB idle output teardown failed: {error}");
        }
        return Ok(Some(ticket));
    }
    #[cfg(not(all(target_os = "android", feature = "uac2")))]
    Ok(None)
}

/// Guard the next play through both engine negotiation and decoder startup.
pub fn audio_arm_usb_idle_resume(ticket: u64) -> Result<(), String> {
    #[cfg(all(target_os = "android", feature = "uac2"))]
    {
        let mut target = USB_RECONNECT_TARGET.lock();
        if target.is_some() || !crate::uac2::owns_usb_idle_resume(ticket) {
            return Err("The paused USB DAC is no longer available".into());
        }
        *target = Some(UsbReconnectTarget::Idle(ticket));
        return Ok(());
    }
    #[cfg(not(all(target_os = "android", feature = "uac2")))]
    {
        let _ = ticket;
        Err("Direct USB idle resume is unavailable".into())
    }
}

/// Close a failed reopen without releasing the DAC. A successful play retires
/// the ticket; cancellation remains armed until any provisional output closes.
pub fn audio_finish_usb_idle_resume(ticket: u64, started: bool) -> Result<(), String> {
    #[cfg(all(target_os = "android", feature = "uac2"))]
    {
        if armed_usb_idle_resume() != Some(ticket) {
            return Ok(());
        }
        let result = if started {
            crate::uac2::forget_usb_idle_resume(ticket);
            Ok(())
        } else {
            ENGINE_MANAGER.shutdown()
        };
        set_android_usb_reconnect_target(None, false);
        return result;
    }
    #[cfg(not(all(target_os = "android", feature = "uac2")))]
    {
        let _ = (ticket, started);
        Ok(())
    }
}

pub(crate) fn start_guarded_play<T>(
    start: impl FnOnce(&crate::audio::engine::AudioEngineHandle) -> Result<T, String>,
) -> Result<T, String> {
    #[cfg(all(target_os = "android", feature = "uac2"))]
    {
        let target = USB_RECONNECT_TARGET.lock().clone();
        // USB readback must finish before holding either the reconnect target
        // or the engine manager lock, which Android also reads for diagnostics.
        let start_if_current = || {
            with_audio_engine(|handle| {
                let current = USB_RECONNECT_TARGET.lock();
                if *current != target {
                    return Err("Direct USB playback request was cancelled".into());
                }
                if target.is_some() && !handle.output_runtime().direct_usb_active {
                    return Err("Direct USB resume refused a managed output".into());
                }
                start(handle)
            })
        };
        return match target.as_ref() {
            None => start_if_current(),
            Some(UsbReconnectTarget::Cancelled(_)) => {
                Err("Direct USB reconnect was cancelled".into())
            }
            Some(UsbReconnectTarget::Device(device)) => {
                crate::uac2::with_live_usb_reconnect(device, start_if_current)
            }
            Some(UsbReconnectTarget::Idle(ticket)) => {
                crate::uac2::with_live_usb_idle_resume(*ticket, start_if_current)
            }
        };
    }
    #[cfg(not(all(target_os = "android", feature = "uac2")))]
    with_audio_engine(start)
}

fn validate_play_position(position_secs: Option<f64>) -> Result<Option<f64>, String> {
    if position_secs.is_some_and(|position| !position.is_finite() || position < 0.0) {
        return Err("Playback position must be finite and non-negative".into());
    }
    Ok(position_secs)
}

/// Play an audio file from an optional position relative to its CUE range.
pub fn audio_play(
    path: String,
    start_secs: Option<f64>,
    end_secs: Option<f64>,
    position_secs: Option<f64>,
) -> Result<SourceIdentity, String> {
    crate::assert_android_debug_logging();
    let position_secs = validate_play_position(position_secs)?;
    let path = PathBuf::from(&path);
    let range = playback_range_for_path(&path, start_secs, end_secs)?;
    match detect_file_type(&path) {
        crate::audio::decoder_handle::FileType::Dsd => {
            let (dsd_sample_rate, dsd_source_channels) = {
                let decoder = open_dsd_decoder(&path)
                    .map_err(|e| format!("Failed to probe DSD rate: {}", e))?;
                (decoder.sample_rate(), decoder.channels())
            };
            let dsd_rate = DsdRate::from_sample_rate(dsd_sample_rate)
                .ok_or_else(|| format!("Unsupported DSD sample rate: {dsd_sample_rate}"))?;
            set_dsd_track_rate(dsd_sample_rate);
            set_dsd_source_channels(dsd_source_channels);
            let negotiated = negotiate_dsd_playback(&path, dsd_rate, dsd_source_channels)?;
            let effective_mode = negotiated.effective_mode;
            let (source, thread) = DsdDecoderThread::spawn_with_seek(
                path,
                effective_mode,
                negotiated.output_sample_rate,
                negotiated.output_channels,
                position_secs,
            )
            .map_err(|e| format!("Failed to decode DSD: {}", e))?;
            let is_raw = matches!(effective_mode, DsdOutputMode::Dop | DsdOutputMode::Native);
            let completion = start_guarded_play(|handle| {
                handle.set_dop_override(is_raw)?;
                handle.play_prepared(source, DecoderHandle::Dsd(thread))
            })?;
            wait_for_play_start(completion)
        }
        crate::audio::decoder_handle::FileType::WavPack => {
            clear_dsd_track_rate();
            ensure_audio_engine(resolve_track_playback_output_sample_rate(
                crate::audio::wavpack_thread::wavpack_pcm_sample_rate(&path),
                true,
            )?)?;
            let (output_sample_rate, output_channels) =
                with_audio_engine(|handle| Ok((handle.sample_rate(), handle.channels())))?;
            let (source, handle) = WavpackDecoderThread::spawn_with_seek(
                path,
                output_sample_rate,
                output_channels,
                position_secs,
            )
            .map_err(|e| format!("Failed to decode WavPack: {}", e))?;
            start_guarded_play(|engine| {
                engine.set_dop_override(false)?;
                engine.play_prepared(source, handle)
            })
            .and_then(wait_for_play_start)
        }
        crate::audio::decoder_handle::FileType::Standard => {
            clear_dsd_track_rate();
            let probe_result = probe_file(path.as_path())
                .map_err(|error| format!("Failed to probe {}: {}", path.display(), error))?;
            ensure_audio_engine(resolve_track_playback_output_sample_rate(
                Some(probe_result.source_info.original_sample_rate),
                true,
            )?)?;
            let (output_sample_rate, output_channels) =
                with_audio_engine(|handle| Ok((handle.sample_rate(), handle.channels())))?;
            let file_rate = probe_result.source_info.original_sample_rate;
            if output_sample_rate != file_rate {
                log_warn!(
                    "[AUDIO] engine_sample_rate_hz={} decoded_file_sample_rate_hz={} — decoder resampling active",
                    output_sample_rate,
                    file_rate
                );
            } else {
                log_info!(
                    "[AUDIO] engine_sample_rate_hz matches decoded_file_sample_rate_hz ({} Hz); decoder resampling off",
                    file_rate
                );
            }
            let (source, decoder_thread) = DecoderThread::spawn_from_probe_result(
                probe_result,
                output_sample_rate,
                output_channels,
                position_secs,
                range,
            )
            .map_err(|error| format!("Failed to decode {}: {}", path.display(), error))?;
            start_guarded_play(|handle| {
                handle.set_dop_override(false)?;
                handle.play_prepared(source, DecoderHandle::Symphonia(decoder_thread))
            })
            .and_then(wait_for_play_start)
        }
    }
}

/// Queue the next track for gapless playback.
pub fn audio_queue_next(
    path: String,
    start_secs: Option<f64>,
    end_secs: Option<f64>,
) -> Result<(), String> {
    crate::assert_android_debug_logging();
    if ENGINE_MANAGER.is_repeat_one() {
        return Ok(());
    }
    let path = PathBuf::from(path);
    let range = playback_range_for_path(&path, start_secs, end_secs)?;
    if !audio_is_initialized() {
        // A gapless request dispatched just before idle teardown must not
        // recreate the output on its own.
        #[cfg(all(target_os = "android", feature = "uac2"))]
        if crate::uac2::has_usb_idle_resume() {
            return Ok(());
        }
        match detect_file_type(&path) {
            crate::audio::decoder_handle::FileType::Dsd => {
                let (dsd_sample_rate, dsd_source_channels) = {
                    let decoder = open_dsd_decoder(&path)
                        .map_err(|e| format!("Failed to probe DSD rate: {}", e))?;
                    (decoder.sample_rate(), decoder.channels())
                };
                let dsd_rate = DsdRate::from_sample_rate(dsd_sample_rate)
                    .ok_or_else(|| format!("Unsupported DSD sample rate: {dsd_sample_rate}"))?;
                set_dsd_track_rate(dsd_sample_rate);
                set_dsd_source_channels(dsd_source_channels);
                let negotiated = negotiate_dsd_playback(&path, dsd_rate, dsd_source_channels)?;
                let effective_mode = negotiated.effective_mode;
                let (source, thread) = DsdDecoderThread::spawn(
                    path,
                    effective_mode,
                    negotiated.output_sample_rate,
                    negotiated.output_channels,
                )
                .map_err(|e| format!("Failed to decode DSD: {}", e))?;
                let is_raw = matches!(effective_mode, DsdOutputMode::Dop | DsdOutputMode::Native);
                return with_audio_engine(|handle| {
                    handle.set_dop_override(is_raw)?;
                    handle.queue_next_prepared(source, DecoderHandle::Dsd(thread))
                });
            }
            crate::audio::decoder_handle::FileType::WavPack => {
                clear_dsd_track_rate();
                ensure_audio_engine(resolve_track_playback_output_sample_rate(
                    crate::audio::wavpack_thread::wavpack_pcm_sample_rate(&path),
                    true,
                )?)?;
                let (output_sample_rate, output_channels) =
                    with_audio_engine(|handle| Ok((handle.sample_rate(), handle.channels())))?;
                let (source, wh) =
                    WavpackDecoderThread::spawn(path, output_sample_rate, output_channels)
                        .map_err(|e| format!("Failed to decode WavPack: {}", e))?;
                return with_audio_engine(|engine| {
                    engine.set_dop_override(false)?;
                    engine.queue_next_prepared(source, wh)
                });
            }
            crate::audio::decoder_handle::FileType::Standard => {
                clear_dsd_track_rate();
                let probe_result = probe_file(path.as_path())
                    .map_err(|error| format!("Failed to probe {}: {}", path.display(), error))?;
                ensure_audio_engine(resolve_track_playback_output_sample_rate(
                    Some(probe_result.source_info.original_sample_rate),
                    true,
                )?)?;
                let (output_sample_rate, output_channels) =
                    with_audio_engine(|handle| Ok((handle.sample_rate(), handle.channels())))?;
                let file_rate = probe_result.source_info.original_sample_rate;
                if output_sample_rate != file_rate {
                    log_warn!(
                        "[AUDIO] engine_sample_rate_hz={} decoded_file_sample_rate_hz={} — decoder resampling active",
                        output_sample_rate,
                        file_rate
                    );
                } else {
                    log_info!(
                        "[AUDIO] engine_sample_rate_hz matches decoded_file_sample_rate_hz ({} Hz); decoder resampling off",
                        file_rate
                    );
                }
                let (source, decoder_thread) = DecoderThread::spawn_from_probe_result(
                    probe_result,
                    output_sample_rate,
                    output_channels,
                    None,
                    range,
                )
                .map_err(|error| format!("Failed to decode {}: {}", path.display(), error))?;
                return with_audio_engine(|handle| {
                    handle.set_dop_override(false)?;
                    handle.queue_next_prepared(source, DecoderHandle::Symphonia(decoder_thread))
                });
            }
        }
    }

    let plan = plan_track_engine_config(&path)?;
    let (output_sample_rate, output_channels, engine_dsd_mode, usb_dsd_change) =
        with_audio_engine(|handle| {
            let runtime = handle.output_runtime();
            Ok((
                handle.sample_rate(),
                handle.channels(),
                handle.dsd_output_mode(),
                runtime.direct_usb_active && runtime.dsd_source_rate != plan.dsd_source_rate,
            ))
        })?;
    // Even when the PCM wire clock is fixed, decimated DSD and ordinary PCM
    // have different processing and verification requirements.
    if usb_dsd_change {
        log_info!("[AUDIO] queue_next: renegotiation required at USB DSD boundary");
        return Ok(());
    }
    match decide_queue_plan(
        output_sample_rate,
        Some(engine_dsd_mode),
        &plan,
        CROSSFADE_PINS_OUTPUT_RATE.load(Ordering::Relaxed),
    ) {
        QueuePlanDecision::Compatible => {}
        QueuePlanDecision::PinResampleToEngineRate => {
            log_info!(
                "[AUDIO] queue_next: crossfade pin — {} is {} Hz, engine runs {} Hz; \
                 decoding at the engine rate (resampled) so the boundary can crossfade",
                path.display(),
                plan.sample_rate,
                output_sample_rate
            );
        }
        QueuePlanDecision::Skip => {
            log_info!(
                "[AUDIO] queue_next: skipping {} — needs {} Hz raw_dsd={}, engine runs {} Hz raw_dsd={}; \
                 the track-ended fallback will renegotiate the output",
                path.display(),
                plan.sample_rate,
                plan.is_raw,
                output_sample_rate,
                raw_wire_mode(Some(engine_dsd_mode)).is_some()
            );
            return Ok(());
        }
    }
    let (source, handle) = prepare_decoder_source(
        &path,
        plan.dsd_mode,
        output_sample_rate,
        output_channels,
        range,
    )?;
    with_audio_engine(|engine| {
        engine.set_dop_override(plan.is_raw)?;
        engine.queue_next_prepared(source, handle)
    })
}

/// Play a remote audio stream over HTTP. Range-support is assumed (caller
/// verifies `Accept-Ranges: bytes`); PCM only, no DSD/WavPack over HTTP.
/// Auth is carried via `headers` (e.g. WebDAV Basic) — Subsonic/Jellyfin embed
/// credentials in the URL query and pass an empty header map.
pub fn audio_play_from_http(
    url: String,
    headers: HashMap<String, String>,
    start_secs: Option<f64>,
    end_secs: Option<f64>,
    position_secs: Option<f64>,
) -> Result<SourceIdentity, String> {
    let position_secs = validate_play_position(position_secs)?;
    let range = PlaybackRange {
        start_secs: start_secs.unwrap_or(0.0),
        end_secs,
    }
    .validate()?;
    clear_dsd_track_rate();
    let probe_result =
        probe_http(&url, headers).map_err(|e| format!("Failed to probe HTTP stream: {}", e))?;
    let file_rate = probe_result.source_info.original_sample_rate;
    ensure_audio_engine(resolve_track_playback_output_sample_rate(
        Some(file_rate),
        true,
    )?)?;
    let (output_sample_rate, output_channels) =
        with_audio_engine(|handle| Ok((handle.sample_rate(), handle.channels())))?;
    if output_sample_rate != file_rate {
        log_warn!(
            "[AUDIO] http: engine_sample_rate_hz={} stream_sample_rate_hz={} — decoder resampling active",
            output_sample_rate,
            file_rate
        );
    }
    let (source, decoder_thread) = DecoderThread::spawn_from_probe_result(
        probe_result,
        output_sample_rate,
        output_channels,
        position_secs,
        range,
    )
    .map_err(|e| format!("Failed to decode HTTP stream: {}", e))?;
    start_guarded_play(|handle| {
        handle.set_dop_override(false)?;
        handle.play_prepared(source, DecoderHandle::Symphonia(decoder_thread))
    })
    .and_then(wait_for_play_start)
}

/// Queue a remote HTTP stream as the next track for gapless playback.
pub fn audio_queue_next_from_http(
    url: String,
    headers: HashMap<String, String>,
    start_secs: Option<f64>,
    end_secs: Option<f64>,
) -> Result<(), String> {
    if ENGINE_MANAGER.is_repeat_one() {
        return Ok(());
    }
    let range = PlaybackRange {
        start_secs: start_secs.unwrap_or(0.0),
        end_secs,
    }
    .validate()?;
    if !audio_is_initialized() {
        #[cfg(all(target_os = "android", feature = "uac2"))]
        if crate::uac2::has_usb_idle_resume() {
            return Ok(());
        }
        clear_dsd_track_rate();
        let probe_result =
            probe_http(&url, headers).map_err(|e| format!("Failed to probe HTTP stream: {}", e))?;
        let file_rate = probe_result.source_info.original_sample_rate;
        ensure_audio_engine(resolve_track_playback_output_sample_rate(
            Some(file_rate),
            true,
        )?)?;
        let (output_sample_rate, output_channels) =
            with_audio_engine(|handle| Ok((handle.sample_rate(), handle.channels())))?;
        let (source, decoder_thread) = DecoderThread::spawn_from_probe_result(
            probe_result,
            output_sample_rate,
            output_channels,
            None,
            range,
        )
        .map_err(|e| format!("Failed to decode HTTP stream: {}", e))?;
        return with_audio_engine(|handle| {
            handle.set_dop_override(false)?;
            handle.queue_next_prepared(source, DecoderHandle::Symphonia(decoder_thread))
        });
    }

    // Engine already live at a fixed rate: probe and only queue when the
    // stream needs the same clock/pipeline. A rate change or a raw-DSD
    // engine cannot be reused gaplessly — let the track-ended fallback
    // renegotiate instead of resampling the stream into the old config.
    let probe_result =
        probe_http(&url, headers).map_err(|e| format!("Failed to probe HTTP stream: {}", e))?;
    let planned_rate = resolve_track_playback_output_sample_rate(
        Some(probe_result.source_info.original_sample_rate),
        false,
    )?
    .unwrap_or(DEFAULT_ENGINE_SAMPLE_RATE);
    let (output_sample_rate, output_channels, engine_is_dsd) = with_audio_engine(|handle| {
        let runtime = handle.output_runtime();
        Ok((
            handle.sample_rate(),
            handle.channels(),
            handle.is_dop() || (runtime.direct_usb_active && runtime.dsd_source_rate.is_some()),
        ))
    })?;
    let crossfade_pin = CROSSFADE_PINS_OUTPUT_RATE.load(Ordering::Relaxed);
    if engine_is_dsd || (planned_rate != output_sample_rate && !crossfade_pin) {
        log_info!(
            "[AUDIO] queue_next(http): skipping {} — needs {} Hz, engine runs {} Hz dsd={}; \
             the track-ended fallback will renegotiate the output",
            url,
            planned_rate,
            output_sample_rate,
            engine_is_dsd
        );
        return Ok(());
    }
    if planned_rate != output_sample_rate {
        log_info!(
            "[AUDIO] queue_next(http): crossfade pin — {} is {} Hz, engine runs {} Hz; \
             decoding at the engine rate (resampled) so the boundary can crossfade",
            url,
            planned_rate,
            output_sample_rate
        );
    }
    let (source, decoder_thread) = DecoderThread::spawn_from_probe_result(
        probe_result,
        output_sample_rate,
        output_channels,
        None,
        range,
    )
    .map_err(|e| format!("Failed to decode HTTP stream: {}", e))?;
    with_audio_engine(|handle| {
        handle.set_dop_override(false)?;
        handle.queue_next_prepared(source, DecoderHandle::Symphonia(decoder_thread))
    })
}

/// Pause playback.
pub fn audio_pause() -> Result<(), String> {
    let completion = with_audio_engine(|handle| handle.pause())?;
    // FRB waits on its worker, without holding the engine manager lock. Focus
    // must not be abandoned until native output has actually suspended.
    wait_for_native_completion(completion, "Audio pause")
}

/// Resume playback after pause.
pub fn audio_resume() -> Result<(), String> {
    let completion = with_audio_engine(|handle| handle.resume())?;
    // The Dart progress timer reads the cached native state every 50 ms. Wait
    // until `Resume` has been applied so the optimistic "playing" state cannot
    // be overwritten by a stale "paused" snapshot.
    wait_for_native_completion(completion, "Audio resume")
}

/// Stop playback completely.
pub fn audio_stop() -> Result<(), String> {
    let context_generation = DSD_CONTEXT_GENERATION.load(Ordering::Acquire);
    let completion = with_audio_engine(|handle| handle.stop())?;
    wait_for_native_completion(completion, "Audio stop")?;
    // Retire only the context this stop observed. If `audio_play` installed
    // new DSD metadata while the transport was winding down, clearing here
    // would make that play open a plain PCM carrier instead of DoP.
    clear_dsd_context_if_generation(context_generation);
    Ok(())
}

pub(crate) fn wait_for_native_completion(
    completion: crossbeam_channel::Receiver<()>,
    action: &str,
) -> Result<(), String> {
    completion
        .recv_timeout(std::time::Duration::from_secs(5))
        .map_err(|error| format!("{action} did not complete: {error}"))
}

fn wait_for_play_start(
    (completion, source): (crossbeam_channel::Receiver<()>, SourceIdentity),
) -> Result<SourceIdentity, String> {
    wait_for_native_completion(completion, "Audio play")?;
    Ok(source)
}

/// Seek to a position in the current track.
pub fn audio_seek(position_secs: f64) -> Result<(), String> {
    with_audio_engine(|handle| handle.seek(position_secs))
}

/// Set the playback volume.
pub fn audio_set_volume(volume: f32) -> Result<(), String> {
    let clamped = volume.clamp(0.0, crate::audio::engine::MAX_VOLUME);
    set_pending_volume(clamped);
    let _ = with_audio_engine(|handle| handle.set_volume(clamped));
    Ok(())
}

/// Set the effective ReplayGain (dB) for the current track and as the default
/// for subsequently spawned sources (next track, seek re-spawn). 0.0 = off.
///
/// Callers compute the final value — mode gain (track/album) + preamp +
/// clipping-prevention reduction — before calling. The engine applies it as a
/// per-source linear gain; a non-zero value forces the DSP path.
pub fn audio_set_replaygain(gain_db: f32) -> Result<(), String> {
    let clamped = gain_db.clamp(-60.0, 30.0);
    with_audio_engine(|handle| handle.set_replaygain(clamped))
}

/// Set only the spawn-time default ReplayGain (dB): the running source keeps
/// its own gain while currently-playing. Used when pre-queueing the next
/// gapless track, whose gain is stamped on the newly spawned source.
pub fn audio_set_replaygain_default(gain_db: f32) -> Result<(), String> {
    let clamped = gain_db.clamp(-60.0, 30.0);
    with_audio_engine(|handle| handle.set_replaygain_default(clamped))
}

/// Set EQ: enabled, broadband preamp (dB) and a variable list of band specs
/// (real per-type biquads, up to 31 bands). Graphic mode is expressed as 10
/// peaking specs.
pub fn audio_set_equalizer(
    enabled: bool,
    preamp_db: f32,
    specs: Vec<EqBandSpec>,
) -> Result<(), String> {
    set_pending_equalizer(enabled, preamp_db, specs.clone());
    with_audio_engine(|handle| handle.set_equalizer(enabled, preamp_db, specs))
}

/// Set BS2B crossfeed level for the native audio engine.
/// 0 = Off, 1 = Default (BS2B middle preset), 2 = Crossfeed (high),
/// 3 = Crossfeed easy (gentle). 0 fully bypasses processing.
pub fn audio_set_crossfeed(level: u8) -> Result<(), String> {
    set_pending_crossfeed(level);
    with_audio_engine(|handle| handle.set_crossfeed(CrossfeedLevel::from_u8(level)))
}

/// Set pitch shift in semitones for the native audio engine (tempo preserved).
/// 0 = bypass. Range is clamped internally to ±12 semitones.
pub fn audio_set_pitch_shift_semitones(semitones: f32) -> Result<(), String> {
    log::info!("[PITCH] FFI audio_set_pitch_shift_semitones({semitones})");
    with_audio_engine(|handle| handle.set_pitch_shift(semitones))
}

/// Configure compressor settings for the native audio engine.
pub fn audio_set_compressor(
    enabled: bool,
    threshold_db: f32,
    ratio: f32,
    attack_ms: f32,
    release_ms: f32,
    makeup_gain_db: f32,
) -> Result<(), String> {
    with_audio_engine(|handle| {
        handle.set_compressor(
            enabled,
            threshold_db,
            ratio,
            attack_ms,
            release_ms,
            makeup_gain_db,
        )
    })
}

/// Configure limiter settings for the native audio engine.
pub fn audio_set_limiter(
    enabled: bool,
    input_gain_db: f32,
    ceiling_db: f32,
    release_ms: f32,
) -> Result<(), String> {
    with_audio_engine(|handle| handle.set_limiter(enabled, input_gain_db, ceiling_db, release_ms))
}

/// Configure spatial/time FX settings for the native audio engine.
#[allow(clippy::too_many_arguments)]
pub fn audio_set_fx(
    enabled: bool,
    balance: f32,
    tempo: f32,
    damp: f32,
    filter_hz: f32,
    delay_ms: f32,
    size: f32,
    mix: f32,
    feedback: f32,
    width: f32,
) -> Result<(), String> {
    with_audio_engine(|handle| {
        handle.set_fx(
            enabled, balance, tempo, damp, filter_hz, delay_ms, size, mix, feedback, width,
        )
    })
}

/// Enable/disable the impulse-response convolver and set its wet/dry mix
/// (0.0 = dry, 1.0 = full IR).
pub fn audio_set_convolver(enabled: bool, mix: f32) -> Result<(), String> {
    with_audio_engine(|handle| handle.set_convolver(enabled, mix))
}

/// Decode an impulse-response file, resample it to the engine rate and load it
/// into the convolver. Decoding runs on this thread (not the audio callback);
/// a failure leaves the previously-loaded IR untouched.
pub fn audio_load_ir(path: String) -> Result<(), String> {
    let rate = with_audio_engine(|handle| Ok(handle.sample_rate()))?;
    let coeffs = crate::audio::ir_loader::load_ir(std::path::Path::new(&path), rate)?;
    with_audio_engine(|handle| handle.set_convolver_ir(coeffs))
}

/// Drop any loaded IR and disable the convolver.
pub fn audio_clear_ir() -> Result<(), String> {
    with_audio_engine(|handle| {
        handle.send_command(crate::audio::commands::AudioCommand::ClearConvolverIr)
    })
}

/// Configure crossfade settings.
///
/// The engine's own `is_crossfade_allowed()` trigger gate (plus the Dart-side
/// processing policy) authoritatively decide whether crossfade runs; the old
/// passthrough guard here was redundant and self-defeating — it blocked the
/// very `crossfade_forces_dsp` flip that lets crossfade escape passthrough.
pub fn audio_set_crossfade(enabled: bool, duration_secs: f32) -> Result<(), String> {
    // While crossfade is on, keep the output clock pinned to the rate of the
    // track that started playback so mismatched-rate successors can still be
    // queued and faded; explicit plays still renegotiate to the native rate.
    CROSSFADE_PINS_OUTPUT_RATE.store(enabled, Ordering::Relaxed);
    set_pending_crossfade(enabled, duration_secs);
    with_audio_engine(|handle| handle.set_crossfade(enabled, duration_secs))
}

/// Enable/disable Repeat One in the native engine.
///
/// Complete any fade already underway and prevent new handoffs while enabled.
/// The manager retains the setting even when there is no live output engine.
pub fn audio_set_repeat_one(enabled: bool) -> Result<(), String> {
    ENGINE_MANAGER.set_repeat_one(enabled)
}

/// Skip to the next queued track.
pub fn audio_skip_to_next() -> Result<(), String> {
    with_audio_engine(|handle| handle.skip_to_next())
}

/// Set the playback speed.
pub fn audio_set_playback_speed(speed: f32) -> Result<(), String> {
    with_audio_engine(|handle| handle.set_playback_speed(speed))
}

/// Get the current playback speed.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_get_playback_speed() -> Option<f32> {
    read_audio_engine(|handle| handle.get_playback_speed())
}

/// Get the current playback state.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_get_state() -> String {
    let Some(handle_state) = read_audio_engine(|handle| handle.state()) else {
        return "uninitialized".to_string();
    };
    match handle_state {
        PlaybackState::Idle => "idle".to_string(),
        PlaybackState::Playing => "playing".to_string(),
        PlaybackState::Paused => "paused".to_string(),
        PlaybackState::Buffering => "buffering".to_string(),
        PlaybackState::Crossfading => "crossfading".to_string(),
        PlaybackState::Stopped => "stopped".to_string(),
    }
}

/// Get the current playback progress.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_get_progress() -> Option<AudioProgress> {
    read_audio_engine(|handle| handle.get_progress())
        .flatten()
        .map(|p| AudioProgress {
            position_secs: p.position_secs,
            duration_secs: p.duration_secs,
            buffer_level: p.buffer_level,
        })
}

/// Poll for audio events (non-blocking).
#[flutter_rust_bridge::frb(sync)]
pub fn audio_poll_event() -> Option<AudioEventType> {
    let event = read_audio_engine(|handle| handle.try_recv_event()).flatten()?;
    Some(match event {
        AudioEvent::StateChanged(state) => AudioEventType::StateChanged {
            state: match state {
                PlaybackState::Idle => "idle".to_string(),
                PlaybackState::Playing => "playing".to_string(),
                PlaybackState::Paused => "paused".to_string(),
                PlaybackState::Buffering => "buffering".to_string(),
                PlaybackState::Crossfading => "crossfading".to_string(),
                PlaybackState::Stopped => "stopped".to_string(),
            },
        },
        AudioEvent::Progress(p) => AudioEventType::Progress {
            position_secs: p.position_secs,
            duration_secs: p.duration_secs,
            buffer_level: p.buffer_level,
        },
        AudioEvent::TrackEnded {
            source,
            next_playback_id,
        } => AudioEventType::TrackEnded {
            source,
            next_playback_id,
        },
        AudioEvent::CrossfadeStarted { from, to } => AudioEventType::CrossfadeStarted { from, to },
        AudioEvent::Error { message } => AudioEventType::Error { message },
        AudioEvent::NextTrackReady { source } => AudioEventType::NextTrackReady { source },
    })
}

/// Set the crossfade curve type.
pub fn audio_set_crossfade_curve(curve: CrossfadeCurveType) -> Result<(), String> {
    let curve = match curve {
        CrossfadeCurveType::EqualPower => crate::audio::crossfader::CrossfadeCurve::EqualPower,
        CrossfadeCurveType::Linear => crate::audio::crossfader::CrossfadeCurve::Linear,
        CrossfadeCurveType::SquareRoot => crate::audio::crossfader::CrossfadeCurve::SquareRoot,
        CrossfadeCurveType::SCurve => crate::audio::crossfader::CrossfadeCurve::SCurve,
    };
    set_pending_crossfade_curve(curve);
    with_audio_engine(|handle| handle.set_crossfade_curve(curve))
}

/// Get the audio engine's sample rate.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_get_sample_rate() -> Option<u32> {
    read_audio_engine(|handle| handle.sample_rate())
}

/// Get the current track path.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_get_current_path() -> Option<String> {
    read_audio_engine(|handle| handle.get_current_path())
        .flatten()
        .map(|p| p.to_string_lossy().to_string())
}

/// Current logical track, including CUE bounds; follows the audible source
/// during a crossfade just like audio_get_progress.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_get_current_source() -> Option<SourceIdentity> {
    read_audio_engine(|handle| handle.get_current_source()).flatten()
}

/// Whether the native engine actually installed a successor.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_has_queued_next() -> bool {
    !ENGINE_MANAGER.is_repeat_one()
        && read_audio_engine(|handle| handle.has_queued_next()).unwrap_or(false)
}

/// Get the number of audio channels.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_get_channels() -> Option<usize> {
    read_audio_engine(|handle| handle.channels())
}

/// Shutdown the audio engine.
pub fn audio_shutdown() -> Result<(), String> {
    ENGINE_MANAGER.shutdown()
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::audio::crossfader::CrossfadeCurve;

    static CROSSFADE_TEST_LOCK: std::sync::Mutex<()> = std::sync::Mutex::new(());
    static DSD_CONTEXT_TEST_LOCK: std::sync::Mutex<()> = std::sync::Mutex::new(());

    #[test]
    fn dsd_output_mode_labels_distinguish_request_from_delivery() {
        assert_eq!(dsd_output_mode_label(DsdOutputMode::PcmDecimation), "pcm");
        assert_eq!(dsd_output_mode_label(DsdOutputMode::Dop), "dop");
        assert_eq!(dsd_output_mode_label(DsdOutputMode::Native), "native");
        assert_eq!(dsd_output_mode_label(DsdOutputMode::Auto), "auto");
    }

    #[test]
    fn dop_fallback_reason_reports_failed_verification_not_active_dop() {
        assert_eq!(
            dsd_fallback_reason(
                DsdOutputMode::Dop,
                Some("pcm"),
                Some("pcm"),
                &[OutputStrategy::DsdNative, OutputStrategy::DsdDoP],
            ),
            Some("dop_verification_failed")
        );
        assert_eq!(
            dsd_fallback_reason(DsdOutputMode::Dop, Some("pcm"), Some("pcm"), &[],),
            Some("dop_unavailable")
        );
        assert_eq!(
            dsd_fallback_reason(DsdOutputMode::Dop, Some("dop"), Some("dap-dop"), &[]),
            None
        );
        assert_eq!(
            dsd_fallback_reason(
                DsdOutputMode::Native,
                Some("dop"),
                Some("dap-dop"),
                &[OutputStrategy::DsdNative],
            ),
            Some("native_unavailable")
        );
        assert_eq!(
            dsd_fallback_reason(
                DsdOutputMode::Auto,
                Some("pcm"),
                Some("usb-pcm-folddown"),
                &[],
            ),
            Some("multichannel_folddown")
        );
        assert_eq!(
            dsd_fallback_reason(DsdOutputMode::Auto, Some("pcm"), Some("pcm"), &[],),
            None
        );
    }

    #[test]
    fn stop_does_not_retire_a_newer_dsd_context() {
        let _guard = DSD_CONTEXT_TEST_LOCK.lock().unwrap();
        clear_dsd_track_rate();
        set_dsd_track_rate(176_400);
        set_dsd_source_channels(2);
        let observed = DSD_CONTEXT_GENERATION.load(Ordering::Acquire);

        // A concurrent audio_play installs the next DSD track while the old
        // transport is still stopping.
        set_dsd_track_rate(352_800);
        set_dsd_source_channels(2);

        assert!(!clear_dsd_context_if_generation(observed));
        assert_eq!(current_dsd_track_rate(), Some(352_800));
        assert_eq!(current_dsd_source_channels(), Some(2));
        clear_dsd_track_rate();
    }

    #[test]
    fn stop_retires_the_context_it_observed() {
        let _guard = DSD_CONTEXT_TEST_LOCK.lock().unwrap();
        clear_dsd_track_rate();
        set_dsd_track_rate(176_400);
        set_dsd_source_channels(2);
        let observed = DSD_CONTEXT_GENERATION.load(Ordering::Acquire);

        assert!(clear_dsd_context_if_generation(observed));
        assert_eq!(current_dsd_track_rate(), None);
        assert_eq!(current_dsd_source_channels(), None);
    }

    #[test]
    fn usb_auto_multichannel_dsd_uses_pcm_fold_down_not_native_or_dop() {
        assert_eq!(
            usb_dsd_output_mode_for_channels(DsdOutputMode::Auto, true, Some(6)),
            DsdOutputMode::PcmDecimation
        );
        assert_eq!(
            usb_dsd_output_mode_for_channels(DsdOutputMode::Auto, false, Some(6)),
            DsdOutputMode::PcmDecimation
        );
        assert_eq!(
            usb_dsd_output_mode_for_channels(DsdOutputMode::Auto, true, Some(2)),
            DsdOutputMode::Native
        );
        assert_eq!(
            usb_dsd_output_mode_for_channels(DsdOutputMode::Auto, false, Some(2)),
            DsdOutputMode::Dop
        );
        assert_eq!(
            usb_dsd_output_mode_for_channels(DsdOutputMode::Native, false, Some(6)),
            DsdOutputMode::Dop
        );
        assert_eq!(
            usb_dsd_output_mode_for_channels(DsdOutputMode::Native, true, Some(6)),
            DsdOutputMode::Native
        );
        assert_eq!(
            usb_dsd_output_mode_for_channels(DsdOutputMode::Dop, true, Some(6)),
            DsdOutputMode::Dop
        );
        assert_eq!(
            usb_dsd_output_mode_for_channels(DsdOutputMode::PcmDecimation, true, Some(6)),
            DsdOutputMode::PcmDecimation
        );
    }

    #[test]
    fn pending_crossfade_round_trip() {
        let _guard = CROSSFADE_TEST_LOCK.lock().unwrap();
        let _ = take_pending_crossfade();

        set_pending_crossfade(true, 5.0);
        set_pending_crossfade_curve(CrossfadeCurve::Linear);
        let (enabled, dur, curve) = take_pending_crossfade().expect("pending set");
        assert!(enabled);
        assert!((dur - 5.0).abs() < 1e-6);
        assert_eq!(curve, CrossfadeCurve::Linear);
        assert!(take_pending_crossfade().is_none(), "take must clear");

        set_pending_crossfade(false, 12.5);
        let (enabled, dur, _) = take_pending_crossfade().unwrap();
        assert!(!enabled, "disabled state must round-trip");
        assert!((dur - 12.5).abs() < 1e-6);
    }

    #[test]
    fn pending_crossfade_all_curves() {
        let _guard = CROSSFADE_TEST_LOCK.lock().unwrap();
        for (curve, expect) in [
            (CrossfadeCurve::EqualPower, CrossfadeCurve::EqualPower),
            (CrossfadeCurve::Linear, CrossfadeCurve::Linear),
            (CrossfadeCurve::SquareRoot, CrossfadeCurve::SquareRoot),
            (CrossfadeCurve::SCurve, CrossfadeCurve::SCurve),
        ] {
            let _ = take_pending_crossfade();
            set_pending_crossfade(true, 3.0);
            set_pending_crossfade_curve(curve);
            let (_, _, got) = take_pending_crossfade().unwrap();
            assert_eq!(got, expect, "curve {:?} did not round-trip", curve);
        }
    }

    #[test]
    fn pending_equalizer_round_trip() {
        let _ = take_pending_equalizer();

        let specs = vec![EqBandSpec {
            band_type: crate::audio::equalizer::EqBandType::Peaking,
            freq_hz: 1000.0,
            gain_db: 4.5,
            q: 1.2,
        }];
        set_pending_equalizer(true, -7.5, specs.clone());
        let (enabled, preamp_db, got) = take_pending_equalizer().expect("pending set");
        assert!(enabled);
        assert_eq!(preamp_db, -7.5);
        assert_eq!(got.len(), 1);
        assert_eq!(got[0].freq_hz, 1000.0);
        assert_eq!(got[0].gain_db, 4.5);
        assert!(take_pending_equalizer().is_none(), "take must clear");

        set_pending_equalizer(false, 0.0, Vec::new());
        let (enabled, preamp_db, got) = take_pending_equalizer().unwrap();
        assert!(!enabled, "disabled state must round-trip");
        assert_eq!(preamp_db, 0.0);
        assert!(got.is_empty());
    }

    #[test]
    fn queue_compat_rejects_pcm_track_on_dsd_engine() {
        // The original bug: after a DSF track the engine is raw at the DSD
        // carrier/byte rate; queueing a FLAC onto it would resample the PCM
        // into the DSD wire pipeline → distortion.
        let flac_plan = TrackEnginePlan {
            sample_rate: 44_100,
            is_raw: false,
            dsd_mode: None,
            dsd_source_rate: None,
        };
        assert!(!queue_compatible_with_engine(
            176_400,
            Some(DsdOutputMode::Dop),
            &flac_plan
        ));
        assert!(!queue_compatible_with_engine(
            2_822_400,
            Some(DsdOutputMode::Native),
            &flac_plan
        ));
    }

    #[test]
    fn queue_compat_rejects_dsd_track_on_pcm_engine() {
        // The reverse direction: a queued DSF cannot ride a PCM engine.
        let dsd_plan = TrackEnginePlan {
            sample_rate: 2_822_400,
            is_raw: true,
            dsd_mode: Some(DsdOutputMode::Native),
            dsd_source_rate: Some(DsdRate::Dsd64.sample_rate()),
        };
        assert!(!queue_compatible_with_engine(44_100, None, &dsd_plan));
        assert!(!queue_compatible_with_engine(176_400, None, &dsd_plan));
    }

    #[test]
    fn queue_compat_accepts_matching_configs() {
        let pcm = TrackEnginePlan {
            sample_rate: 44_100,
            is_raw: false,
            dsd_mode: None,
            dsd_source_rate: None,
        };
        assert!(queue_compatible_with_engine(44_100, None, &pcm));

        let dop = TrackEnginePlan {
            sample_rate: 176_400,
            is_raw: true,
            dsd_mode: Some(DsdOutputMode::Dop),
            dsd_source_rate: Some(DsdRate::Dsd64.sample_rate()),
        };
        assert!(queue_compatible_with_engine(
            176_400,
            Some(DsdOutputMode::Dop),
            &dop
        ));
    }

    #[test]
    fn queue_compat_distinguishes_native_and_dop_at_the_same_clock() {
        // DSD1024 DoP and DSD2048 native (32-bit slot) can both run at
        // 2,822,400 Hz. The numeric clock alone is not a transport contract.
        let dsd1024_dop = TrackEnginePlan {
            sample_rate: 2_822_400,
            is_raw: true,
            dsd_mode: Some(DsdOutputMode::Dop),
            dsd_source_rate: Some(DsdRate::Dsd1024.sample_rate()),
        };
        assert!(queue_compatible_with_engine(
            2_822_400,
            Some(DsdOutputMode::Dop),
            &dsd1024_dop
        ));
        assert!(
            !queue_compatible_with_engine(2_822_400, Some(DsdOutputMode::Native), &dsd1024_dop),
            "native-vs-DoP must rebuild even at the same numeric clock"
        );
    }

    #[test]
    fn queue_compat_allows_decimated_dsd_and_pcm_at_same_clock() {
        let pcm_176 = TrackEnginePlan {
            sample_rate: 176_400,
            is_raw: false,
            dsd_mode: None,
            dsd_source_rate: None,
        };
        let dsd_pcm = TrackEnginePlan {
            sample_rate: 176_400,
            is_raw: false,
            dsd_mode: Some(DsdOutputMode::PcmDecimation),
            dsd_source_rate: Some(DsdRate::Dsd64.sample_rate()),
        };
        assert!(queue_compatible_with_engine(
            176_400,
            Some(DsdOutputMode::PcmDecimation),
            &pcm_176
        ));
        assert!(queue_compatible_with_engine(
            176_400,
            Some(DsdOutputMode::PcmDecimation),
            &dsd_pcm
        ));
        assert!(
            !queue_compatible_with_engine(176_400, Some(DsdOutputMode::Native), &dsd_pcm),
            "raw DSD payload must not be reused for PCM decimation"
        );
        assert!(
            !queue_compatible_with_engine(176_400, Some(DsdOutputMode::Dop), &pcm_176),
            "raw DoP payload must not be reused for ordinary PCM"
        );
    }

    #[test]
    fn explicit_pcm_policy_never_resolves_to_raw_dsd() {
        assert_eq!(
            effective_dsd_output_mode_for_rate_and_channels(
                DsdOutputMode::PcmDecimation,
                Some(DsdRate::Dsd64),
                Some(2),
            ),
            DsdOutputMode::PcmDecimation
        );
        assert_eq!(
            effective_dsd_output_mode_for_rate_and_channels(
                DsdOutputMode::PcmDecimation,
                Some(DsdRate::Dsd512),
                Some(2),
            ),
            DsdOutputMode::PcmDecimation
        );
    }

    #[test]
    fn queue_compat_rejects_rate_change_and_raw_flip() {
        let pcm_96 = TrackEnginePlan {
            sample_rate: 96_000,
            is_raw: false,
            dsd_mode: None,
            dsd_source_rate: None,
        };
        assert!(
            !queue_compatible_with_engine(44_100, None, &pcm_96),
            "rate change must skip"
        );

        let dop = TrackEnginePlan {
            sample_rate: 44_100,
            is_raw: true,
            dsd_mode: Some(DsdOutputMode::Dop),
            dsd_source_rate: Some(DsdRate::Dsd64.sample_rate()),
        };
        assert!(
            !queue_compatible_with_engine(44_100, None, &dop),
            "raw flip must skip"
        );
    }

    #[test]
    fn decide_queue_plan_pins_pcm_rate_change_when_crossfading() {
        let pcm_96 = TrackEnginePlan {
            sample_rate: 96_000,
            is_raw: false,
            dsd_mode: None,
            dsd_source_rate: None,
        };
        assert_eq!(
            decide_queue_plan(44_100, None, &pcm_96, true),
            QueuePlanDecision::PinResampleToEngineRate,
            "crossfade must be able to queue a rate-changing PCM successor"
        );

        let pcm_44 = TrackEnginePlan {
            sample_rate: 44_100,
            is_raw: false,
            dsd_mode: None,
            dsd_source_rate: None,
        };
        assert_eq!(
            decide_queue_plan(44_100, None, &pcm_44, true),
            QueuePlanDecision::Compatible
        );
        assert_eq!(
            decide_queue_plan(44_100, None, &pcm_96, false),
            QueuePlanDecision::Skip,
            "without the pin a rate change must still renegotiate"
        );
    }

    #[test]
    fn decide_queue_plan_never_pins_dsd_or_raw_engines() {
        let dsd_plan = TrackEnginePlan {
            sample_rate: 176_400,
            is_raw: true,
            dsd_mode: Some(DsdOutputMode::Dop),
            dsd_source_rate: Some(DsdRate::Dsd64.sample_rate()),
        };
        assert_eq!(
            decide_queue_plan(44_100, None, &dsd_plan, true),
            QueuePlanDecision::Skip,
            "DSD boundaries hard-cut instead of pinning"
        );

        let dsd_pcm = TrackEnginePlan {
            sample_rate: 44_100,
            is_raw: false,
            dsd_mode: Some(DsdOutputMode::PcmDecimation),
            dsd_source_rate: Some(DsdRate::Dsd64.sample_rate()),
        };
        assert_eq!(
            decide_queue_plan(96_000, None, &dsd_pcm, true),
            QueuePlanDecision::Skip
        );

        let pcm = TrackEnginePlan {
            sample_rate: 44_100,
            is_raw: false,
            dsd_mode: None,
            dsd_source_rate: None,
        };
        assert_eq!(
            decide_queue_plan(176_400, Some(DsdOutputMode::Native), &pcm, true),
            QueuePlanDecision::Skip,
            "a raw engine cannot take a PCM pin"
        );
    }

    fn write_test_wav(path: &std::path::Path, sample_rate: u32, channels: u16, frames: u32) {
        let bits: u16 = 16;
        let block_align = channels * bits / 8;
        let data_len = frames * u32::from(block_align);
        let mut wav = Vec::new();
        wav.extend_from_slice(b"RIFF");
        wav.extend_from_slice(&(36 + data_len).to_le_bytes());
        wav.extend_from_slice(b"WAVEfmt ");
        wav.extend_from_slice(&16u32.to_le_bytes());
        wav.extend_from_slice(&1u16.to_le_bytes());
        wav.extend_from_slice(&channels.to_le_bytes());
        wav.extend_from_slice(&sample_rate.to_le_bytes());
        wav.extend_from_slice(&(sample_rate * u32::from(block_align)).to_le_bytes());
        wav.extend_from_slice(&block_align.to_le_bytes());
        wav.extend_from_slice(&bits.to_le_bytes());
        wav.extend_from_slice(b"data");
        wav.extend_from_slice(&data_len.to_le_bytes());
        wav.resize(wav.len() + data_len as usize, 0);
        std::fs::write(path, &wav).expect("write wav");
    }

    #[test]
    fn plan_pcm_file_targets_file_rate_without_raw() {
        let dir = std::env::temp_dir().join(format!("flick_plan_test_{}", std::process::id()));
        std::fs::create_dir_all(&dir).expect("temp dir");
        let path = dir.join("tone.wav");
        write_test_wav(&path, 44_100, 2, 64);

        let plan = plan_track_engine_config(&path).expect("plan");
        assert!(!plan.is_raw);
        assert_eq!(plan.dsd_mode, None);
        #[cfg(not(target_os = "android"))]
        assert_eq!(plan.sample_rate, 44_100);

        let _ = std::fs::remove_dir_all(&dir);
    }
}
