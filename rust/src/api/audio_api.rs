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
use serde::Serialize;
use std::collections::HashMap;
use std::path::PathBuf;

pub use crate::audio::core::dsd_context::{
    clear_dsd_native_failure, clear_dsd_track_rate, current_dsd_output_mode,
    current_dsd_source_channels, current_dsd_track_rate, effective_dsd_output_mode,
    effective_dsd_output_mode_for_rate, last_dsd_native_failure, set_dsd_source_channels,
    set_dsd_track_rate,
};
pub(crate) use crate::audio::core::dsd_context::{
    dsd_fallback_reason, dsd_output_mode_label, effective_dsd_output_mode_for_rate_and_channels,
    record_dsd_native_failure,
};
pub(crate) use crate::audio::core::engine_access::{
    ensure_audio_engine, ensure_dsd_audio_engine, read_audio_engine, wait_for_native_completion,
    with_audio_engine,
};
use crate::audio::core::engine_slot::engine_manager;
pub use crate::audio::core::usb_session::set_android_usb_reconnect_target;
pub(crate) use crate::audio::core::usb_session::start_guarded_play;
pub use crate::audio::core::usb_session::{
    audio_arm_usb_idle_resume, audio_finish_usb_idle_resume, audio_release_paused_usb_output,
};

fn clear_dsd_context_if_generation(expected: u32) -> bool {
    crate::audio::core::dsd_context::clear_dsd_context_if_generation(expected)
}

fn sync_engine_dsd_metadata(
    source_rate: Option<u32>,
    requested: Option<DsdOutputMode>,
    excluded_strategies: &[OutputStrategy],
) {
    let _ = engine_manager().with_rust_handle_mut(|handle| {
        handle.set_dsd_runtime_context(source_rate, requested, excluded_strategies);
        Ok(())
    });
}

pub fn set_pending_volume(volume: f32) {
    engine_manager()
        .playback_settings()
        .set_pending_volume(volume);
}

pub fn take_pending_volume() -> Option<f32> {
    engine_manager().playback_settings().take_pending_volume()
}

pub fn last_volume() -> f32 {
    engine_manager().playback_settings().last_volume()
}

pub fn set_pending_crossfade(enabled: bool, duration_secs: f32) {
    engine_manager()
        .playback_settings()
        .set_pending_crossfade(enabled, duration_secs);
}

pub fn set_pending_crossfade_curve(curve: crate::audio::crossfader::CrossfadeCurve) {
    engine_manager()
        .playback_settings()
        .set_pending_crossfade_curve(curve);
}

pub fn take_pending_crossfade() -> Option<(bool, f32, crate::audio::crossfader::CrossfadeCurve)> {
    engine_manager()
        .playback_settings()
        .take_pending_crossfade()
}

pub fn set_pending_equalizer(enabled: bool, preamp_db: f32, specs: Vec<EqBandSpec>) {
    engine_manager()
        .playback_settings()
        .set_pending_equalizer(enabled, preamp_db, specs);
}

pub fn take_pending_equalizer() -> Option<(bool, f32, Vec<EqBandSpec>)> {
    engine_manager()
        .playback_settings()
        .take_pending_equalizer()
}

pub fn set_pending_crossfeed(level: u8) {
    engine_manager()
        .playback_settings()
        .set_pending_crossfeed(level);
}

pub fn take_pending_crossfeed() -> Option<u8> {
    engine_manager()
        .playback_settings()
        .take_pending_crossfeed()
}

pub(crate) use crate::audio::core::playback::{
    negotiate_dsd_playback, playback_range_for_path, resolve_dsd_engine_sample_rate,
    resolve_pcm_output_sample_rate, resolve_track_playback_output_sample_rate,
    validate_play_position, verify_dop_passthrough, verify_dsd_engine_rate, NegotiatedDsdPlayback,
};
use crate::audio::core::playback::{play_local, wait_for_play_start};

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
    engine_manager().init();
    Ok(())
}

/// Check if the audio engine is initialized.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_is_initialized() -> bool {
    engine_manager().is_rust_initialized()
}

/// Enable or disable high-res mode. When enabled, the Rust engine is allowed
/// to initialize even if a DAC is not currently detected.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_set_high_res_mode(enabled: bool) {
    engine_manager().set_high_res_mode(enabled);
    #[cfg(all(feature = "uac2", target_os = "android"))]
    crate::uac2::set_android_direct_usb_enabled(!enabled);
}

/// Sync the Bit-perfect (DAP Internal) preference from Dart so the Rust engine manager
/// can factor it into engine selection and reuse decisions.
/// When toggled at runtime, the running engine's pipeline mode is switched
/// between Passthrough (bit-perfect) and Dsp (full processing) on DAP devices.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_set_dap_bit_perfect_enabled(enabled: bool) {
    engine_manager().set_dap_bit_perfect_enabled(enabled);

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
    engine_manager().set_audio_api_preference(preference);
}

/// Read the currently-staged Android audio-API preference. Returns the string
/// key ("auto" / "aaudio" / "opensles") so Dart can mirror UI selection without
/// importing the generated enum mirror.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_get_audio_api() -> String {
    engine_manager()
        .get_audio_api_preference()
        .as_str()
        .to_string()
}

/// Toggle experimental 432 Hz tuning. When enabled the engine leaves bit-perfect
/// passthrough, runs the DSP path, and pins playback speed at 432/440.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_set_432hz_tuning_enabled(enabled: bool) {
    engine_manager().set_432hz_tuning_enabled(enabled);
}

/// Set the DSD output mode from Dart. 0 = PCM decimation, 1 = DoP, 2 = Native, 3 = Auto.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_set_dsd_output_mode(mode: u8) {
    let mode = match mode.min(3) {
        1 => DsdOutputMode::Dop,
        2 => DsdOutputMode::Native,
        3 => DsdOutputMode::Auto,
        _ => DsdOutputMode::PcmDecimation,
    };
    crate::audio::core::dsd_context::set_dsd_output_mode(mode);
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
    engine_manager().set_capability_snapshot(info.into());
}

/// Inspect the current capability snapshot after native detection and platform hints are merged.
pub fn audio_get_capability_info(
    preferred_sample_rate: Option<u32>,
) -> Result<AudioCapabilityInfo, String> {
    engine_manager()
        .capability_snapshot(preferred_sample_rate)
        .map(Into::into)
}

/// Return the currently selected engine.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_get_active_engine() -> String {
    match engine_manager().current_engine() {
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
    engine_manager().is_dac_available(preferred_sample_rate)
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

/// Play an audio file from an optional position relative to its CUE range.
pub fn audio_play(
    path: String,
    start_secs: Option<f64>,
    end_secs: Option<f64>,
    position_secs: Option<f64>,
) -> Result<SourceIdentity, String> {
    crate::assert_android_debug_logging();
    play_local(PathBuf::from(path), start_secs, end_secs, position_secs)
}

/// Queue the next track for gapless playback.
pub fn audio_queue_next(
    path: String,
    start_secs: Option<f64>,
    end_secs: Option<f64>,
) -> Result<(), String> {
    crate::assert_android_debug_logging();
    if engine_manager().is_repeat_one() {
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
        engine_manager()
            .playback_settings()
            .crossfade_pins_output_rate(),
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
    if engine_manager().is_repeat_one() {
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
    let crossfade_pin = engine_manager()
        .playback_settings()
        .crossfade_pins_output_rate();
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
    let context_generation = crate::audio::core::dsd_context::dsd_context().generation();
    let completion = with_audio_engine(|handle| handle.stop())?;
    wait_for_native_completion(completion, "Audio stop")?;
    // Retire only the context this stop observed. If `audio_play` installed
    // new DSD metadata while the transport was winding down, clearing here
    // would make that play open a plain PCM carrier instead of DoP.
    clear_dsd_context_if_generation(context_generation);
    Ok(())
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
    engine_manager()
        .playback_settings()
        .set_crossfade_pins_output_rate(enabled);
    set_pending_crossfade(enabled, duration_secs);
    with_audio_engine(|handle| handle.set_crossfade(enabled, duration_secs))
}

/// Enable/disable Repeat One in the native engine.
///
/// Complete any fade already underway and prevent new handoffs while enabled.
/// The manager retains the setting even when there is no live output engine.
pub fn audio_set_repeat_one(enabled: bool) -> Result<(), String> {
    engine_manager().set_repeat_one(enabled)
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
    !engine_manager().is_repeat_one()
        && read_audio_engine(|handle| handle.has_queued_next()).unwrap_or(false)
}

/// Get the number of audio channels.
#[flutter_rust_bridge::frb(sync)]
pub fn audio_get_channels() -> Option<usize> {
    read_audio_engine(|handle| handle.channels())
}

/// Shutdown the audio engine.
pub fn audio_shutdown() -> Result<(), String> {
    engine_manager().shutdown()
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
        let observed = crate::audio::core::dsd_context::dsd_context().generation();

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
        let observed = crate::audio::core::dsd_context::dsd_context().generation();

        assert!(clear_dsd_context_if_generation(observed));
        assert_eq!(current_dsd_track_rate(), None);
        assert_eq!(current_dsd_source_channels(), None);
    }

    #[test]
    fn usb_auto_multichannel_dsd_uses_pcm_fold_down_not_native_or_dop() {
        assert_eq!(
            crate::audio::core::dsd_context::usb_dsd_output_mode_for_channels(
                DsdOutputMode::Auto,
                true,
                Some(6)
            ),
            DsdOutputMode::PcmDecimation
        );
        assert_eq!(
            crate::audio::core::dsd_context::usb_dsd_output_mode_for_channels(
                DsdOutputMode::Auto,
                false,
                Some(6)
            ),
            DsdOutputMode::PcmDecimation
        );
        assert_eq!(
            crate::audio::core::dsd_context::usb_dsd_output_mode_for_channels(
                DsdOutputMode::Auto,
                true,
                Some(2)
            ),
            DsdOutputMode::Native
        );
        assert_eq!(
            crate::audio::core::dsd_context::usb_dsd_output_mode_for_channels(
                DsdOutputMode::Auto,
                false,
                Some(2)
            ),
            DsdOutputMode::Dop
        );
        assert_eq!(
            crate::audio::core::dsd_context::usb_dsd_output_mode_for_channels(
                DsdOutputMode::Native,
                false,
                Some(6)
            ),
            DsdOutputMode::Dop
        );
        assert_eq!(
            crate::audio::core::dsd_context::usb_dsd_output_mode_for_channels(
                DsdOutputMode::Native,
                true,
                Some(6)
            ),
            DsdOutputMode::Native
        );
        assert_eq!(
            crate::audio::core::dsd_context::usb_dsd_output_mode_for_channels(
                DsdOutputMode::Dop,
                true,
                Some(6)
            ),
            DsdOutputMode::Dop
        );
        assert_eq!(
            crate::audio::core::dsd_context::usb_dsd_output_mode_for_channels(
                DsdOutputMode::PcmDecimation,
                true,
                Some(6)
            ),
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
