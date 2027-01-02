//! Local file playback planning, negotiation and start.
//!
//! Extracted from the Flutter adapter so the public Rust engine API can play
//! files without any Flutter Rust Bridge dependency.

use crate::audio::core::dsd_context::{
    clear_dsd_native_failure, clear_dsd_track_rate, current_dsd_output_mode,
    effective_dsd_output_mode_for_rate_and_channels, record_dsd_native_failure,
    set_dsd_source_channels, set_dsd_track_rate,
};
use crate::audio::core::engine_access::{
    ensure_audio_engine, ensure_dsd_audio_engine, read_audio_engine, wait_for_native_completion,
    with_audio_engine,
};
use crate::audio::core::engine_slot::engine_manager;
use crate::audio::core::usb_session::start_guarded_play;
use crate::audio::decoder::{probe_file, DecoderThread};
use crate::audio::decoder_handle::{detect_file_type, DecoderHandle};
#[cfg(target_os = "android")]
use crate::audio::device::current_device_profile;
use crate::audio::dsd_engine::dsd::{resolve_dsd_pcm_sample_rate, DsdOutputMode, DsdRate};
use crate::audio::dsd_engine::format::open_dsd_decoder;
use crate::audio::dsd_engine::DsdDecoderThread;
use crate::audio::source::{PlaybackRange, SourceIdentity};
use crate::audio::strategy::OutputStrategy;
use crate::audio::wavpack_thread::WavpackDecoderThread;
use log::{info as log_info, warn as log_warn};
use std::path::PathBuf;

pub(crate) fn resolve_pcm_output_sample_rate(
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

pub(crate) fn resolve_track_playback_output_sample_rate(
    preferred_sample_rate: Option<u32>,
    negotiate_wire: bool,
) -> Result<Option<u32>, String> {
    // Lying container headers (1 Hz ALAC stsd) must not become output configs.
    let preferred_sample_rate =
        preferred_sample_rate.filter(|rate| crate::audio::decoder::plausible_sample_rate(*rate));

    #[cfg(target_os = "android")]
    {
        let route_type = engine_manager().capability_route_type();
        #[cfg(feature = "uac2")]
        let usb_direct_active = crate::uac2::android_direct_usb_enabled();
        #[cfg(not(feature = "uac2"))]
        let usb_direct_active = false;
        let should_preserve_existing_rate = !engine_manager().is_high_res_mode_enabled()
            && !engine_manager().get_dap_bit_perfect_enabled()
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
pub(crate) fn resolve_dsd_engine_sample_rate(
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

pub(crate) fn verify_dsd_engine_rate(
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

pub(crate) fn verify_dop_passthrough(engine_rate: u32) -> Result<(), String> {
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

pub(crate) struct NegotiatedDsdPlayback {
    pub(crate) effective_mode: DsdOutputMode,
    pub(crate) output_sample_rate: u32,
    pub(crate) output_channels: usize,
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
pub(crate) fn negotiate_dsd_playback(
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

pub(crate) fn playback_range_for_path(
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

pub(crate) fn validate_play_position(position_secs: Option<f64>) -> Result<Option<f64>, String> {
    if position_secs.is_some_and(|position| !position.is_finite() || position < 0.0) {
        return Err("Playback position must be finite and non-negative".into());
    }
    Ok(position_secs)
}

pub fn play_local(
    path: PathBuf,
    start_secs: Option<f64>,
    end_secs: Option<f64>,
    position_secs: Option<f64>,
) -> Result<SourceIdentity, String> {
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

pub(crate) fn wait_for_play_start(
    (completion, source): (crossbeam_channel::Receiver<()>, SourceIdentity),
) -> Result<SourceIdentity, String> {
    wait_for_native_completion(completion, "Audio play")?;
    Ok(source)
}
