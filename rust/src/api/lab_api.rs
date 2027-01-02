//! Flutter Rust Bridge API for the offline Listening Lab.
//!
//! Decoding and loudness matching happen once when the user prepares a
//! comparison. Playback is then sample-accurate inside Flick's Rust engine:
//! selecting A, B or the hidden X only changes which pre-decoded buffer the
//! lab source reads at the current sample position.

use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicU64, AtomicU8, Ordering};
use std::sync::{Arc, Mutex};
use std::time::{SystemTime, UNIX_EPOCH};

use once_cell::sync::Lazy;

use crate::audio::commands::PlaybackState;
use crate::audio::core::engine_access::{
    ensure_audio_engine, read_audio_engine, wait_for_native_completion, with_audio_engine,
};
use crate::audio::core::usb_session::start_guarded_play;
use crate::audio::decoder::plausible_sample_rate;
use crate::audio::decoder_handle::DecoderHandle;
use crate::audio::lab::{
    apply_lab_eq, bias_loudness, decode_excerpt, match_loudness, opus_roundtrip, prepare_version,
    protect_peak, quantize_tpdf, reduce_sample_rate, LabPlayback,
};
use crate::audio::source::{AudioSource, PlaybackRange, SourceInfo};

const LAB_TRIALS: u32 = 10;
const LAB_CHANNELS: usize = 2;

#[derive(Debug, Clone)]
pub struct LabPrepareInfo {
    pub duration_secs: f64,
    pub sample_rate: u32,
    pub loudness_matched: bool,
    pub loudness_target_lufs: f64,
    pub gain_a_db: f64,
    pub gain_b_db: f64,
}

#[derive(Debug, Clone)]
pub struct LabResult {
    pub identified: u32,
    pub total: u32,
}

#[derive(Debug, Clone)]
pub struct LabProgress {
    pub position_secs: f64,
    pub duration_secs: f64,
    pub playing: bool,
}

struct PreparedLab {
    versions: [Arc<Vec<f32>>; 2],
    frames: usize,
    sample_rate: u32,
    duration_secs: f64,
}

struct AbxState {
    trial: u32,
    x_is_b: bool,
    answered: bool,
    score: u32,
}

struct LabState {
    prepared: Option<PreparedLab>,
    selector: Arc<AtomicU8>,
    abx: Option<AbxState>,
    preference_open: bool,
}

static LAB: Lazy<Mutex<LabState>> = Lazy::new(|| {
    Mutex::new(LabState {
        prepared: None,
        selector: Arc::new(AtomicU8::new(0)),
        abx: None,
        preference_open: false,
    })
});

static RNG_STATE: AtomicU64 = AtomicU64::new(0);

fn next_random_bool() -> bool {
    let mut x = RNG_STATE.load(Ordering::Relaxed);
    if x == 0 {
        let seed = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .map(|d| d.as_nanos() as u64)
            .unwrap_or(0x9e3779b97f4a7c15)
            ^ (std::process::id() as u64).rotate_left(17);
        x = seed.max(1);
    }
    loop {
        let mut next = x;
        next ^= next << 13;
        next ^= next >> 7;
        next ^= next << 17;
        match RNG_STATE.compare_exchange_weak(x, next, Ordering::Relaxed, Ordering::Relaxed) {
            Ok(_) => return (next & 1) == 1,
            Err(actual) => x = actual,
        }
    }
}

fn stop_lab_audio() -> Result<(), String> {
    let alive = read_audio_engine(|handle| handle.is_alive()).unwrap_or(false);
    if !alive {
        return Ok(());
    }
    let completion = with_audio_engine(|handle| handle.stop())?;
    wait_for_native_completion(completion, "Listening Lab stop")
}

fn start_lab_audio(prepared: &PreparedLab, selector: Arc<AtomicU8>) -> Result<(), String> {
    ensure_audio_engine(Some(prepared.sample_rate))?;
    let versions = [
        Arc::clone(&prepared.versions[0]),
        Arc::clone(&prepared.versions[1]),
    ];
    let frames = prepared.frames;
    let sample_rate = prepared.sample_rate;
    let duration_secs = prepared.duration_secs;

    let (completion, _identity) = start_guarded_play(|handle| {
        if handle.sample_rate() != sample_rate || handle.channels() != LAB_CHANNELS {
            return Err("lab_output_changed".to_string());
        }
        handle.set_dop_override(false)?;
        let info = SourceInfo {
            path: PathBuf::from("listening-lab://excerpt"),
            range: PlaybackRange::default(),
            original_sample_rate: sample_rate,
            output_sample_rate: sample_rate,
            channels: LAB_CHANNELS,
            source_channels: LAB_CHANNELS,
            bits_per_sample: Some(32),
            dsd_mode: None,
            resampled: false,
            remixed: false,
            total_samples: frames as u64 * LAB_CHANNELS as u64,
            duration_secs,
            http_origin: None,
        };
        let playback = LabPlayback::new(versions, selector, LAB_CHANNELS);
        let source = AudioSource::new_lab(info, playback);
        handle.play_prepared(source, DecoderHandle::Lab)
    })?;
    wait_for_native_completion(completion, "Listening Lab play")
}

/// Decode two excerpts, bring both to the engine output format, and attenuate
/// the louder one to match the quieter one. No boosts, no DSP.
pub fn lab_prepare(
    path_a: String,
    path_b: String,
    start_secs: f64,
    duration_secs: f64,
) -> Result<LabPrepareInfo, String> {
    if path_a.trim().is_empty() || path_b.trim().is_empty() {
        return Err("missing_file".to_string());
    }
    if !duration_secs.is_finite() || duration_secs <= 0.0 || duration_secs > 120.0 {
        return Err("invalid_duration".to_string());
    }
    if !start_secs.is_finite() || start_secs < 0.0 {
        return Err("invalid_start".to_string());
    }

    let _ = stop_lab_audio();
    reset_lab_state();
    let target_rate = resolve_target_rate()?;

    let decoded_a = decode_excerpt(Path::new(&path_a), start_secs, duration_secs)?;
    let decoded_b = decode_excerpt(Path::new(&path_b), start_secs, duration_secs)?;
    let mut a = prepare_version(&decoded_a, target_rate, duration_secs)?;
    let mut b = prepare_version(&decoded_b, target_rate, duration_secs)?;

    let frames = (a.len() / LAB_CHANNELS).min(b.len() / LAB_CHANNELS);
    if frames == 0 {
        return Err("empty_excerpt".to_string());
    }
    let samples = frames * LAB_CHANNELS;
    a.truncate(samples);
    b.truncate(samples);

    let (target_lufs, gain_a_db, gain_b_db) =
        match_loudness(&mut a, &mut b, LAB_CHANNELS, target_rate);
    let actual_duration_secs = frames as f64 / target_rate as f64;
    let info = LabPrepareInfo {
        duration_secs: actual_duration_secs,
        sample_rate: target_rate,
        loudness_matched: target_lufs.is_some(),
        loudness_target_lufs: target_lufs.unwrap_or(0.0),
        gain_a_db,
        gain_b_db,
    };

    let mut state = LAB.lock().unwrap_or_else(|p| p.into_inner());
    state.prepared = Some(PreparedLab {
        versions: [Arc::new(a), Arc::new(b)],
        frames,
        sample_rate: target_rate,
        duration_secs: actual_duration_secs,
    });
    Ok(info)
}

/// Decode two excerpts starting at independent positions (for library tracks
/// with CUE offsets), then match loudness and store them for blind playback.
pub fn lab_prepare_versions(
    path_a: String,
    path_b: String,
    start_a_secs: f64,
    start_b_secs: f64,
    duration_secs: f64,
) -> Result<LabPrepareInfo, String> {
    if path_a.trim().is_empty() || path_b.trim().is_empty() {
        return Err("missing_file".to_string());
    }
    if !duration_secs.is_finite() || duration_secs <= 0.0 || duration_secs > 120.0 {
        return Err("invalid_duration".to_string());
    }
    if !start_a_secs.is_finite()
        || start_a_secs < 0.0
        || !start_b_secs.is_finite()
        || start_b_secs < 0.0
    {
        return Err("invalid_start".to_string());
    }

    let _ = stop_lab_audio();
    reset_lab_state();
    let target_rate = resolve_target_rate()?;

    let decoded_a = decode_excerpt(Path::new(&path_a), start_a_secs, duration_secs)?;
    let decoded_b = decode_excerpt(Path::new(&path_b), start_b_secs, duration_secs)?;
    let mut a = prepare_version(&decoded_a, target_rate, duration_secs)?;
    let mut b = prepare_version(&decoded_b, target_rate, duration_secs)?;

    let frames = (a.len() / LAB_CHANNELS).min(b.len() / LAB_CHANNELS);
    if frames == 0 {
        return Err("empty_excerpt".to_string());
    }
    let samples = frames * LAB_CHANNELS;
    a.truncate(samples);
    b.truncate(samples);

    let (target_lufs, gain_a_db, gain_b_db) =
        match_loudness(&mut a, &mut b, LAB_CHANNELS, target_rate);
    let actual_duration_secs = frames as f64 / target_rate as f64;
    let info = LabPrepareInfo {
        duration_secs: actual_duration_secs,
        sample_rate: target_rate,
        loudness_matched: target_lufs.is_some(),
        loudness_target_lufs: target_lufs.unwrap_or(0.0),
        gain_a_db,
        gain_b_db,
    };

    let mut state = LAB.lock().unwrap_or_else(|p| p.into_inner());
    state.prepared = Some(PreparedLab {
        versions: [Arc::new(a), Arc::new(b)],
        frames,
        sample_rate: target_rate,
        duration_secs: actual_duration_secs,
    });
    Ok(info)
}

fn reset_lab_state() {
    let mut state = LAB.lock().unwrap_or_else(|p| p.into_inner());
    state.prepared = None;
    state.abx = None;
    state.preference_open = false;
    state.selector.store(0, Ordering::Relaxed);
}

fn resolve_target_rate() -> Result<u32, String> {
    let mut target_rate =
        read_audio_engine(|handle| handle.sample_rate()).filter(|r| plausible_sample_rate(*r));
    if target_rate.is_none() {
        ensure_audio_engine(None)?;
        target_rate = read_audio_engine(|handle| handle.sample_rate());
    }
    Ok(target_rate
        .filter(|r| plausible_sample_rate(*r))
        .unwrap_or(48_000))
}

/// Prepare a guided experiment from one recording. Version A is the reference
/// excerpt and version B is the same excerpt after the requested transform.
/// Non-loudness experiments are loudness-matched by attenuation.
pub fn lab_prepare_experiment(
    path: String,
    start_secs: f64,
    duration_secs: f64,
    experiment: String,
    parameter: f64,
) -> Result<LabPrepareInfo, String> {
    if path.trim().is_empty() {
        return Err("missing_file".to_string());
    }
    if !duration_secs.is_finite() || duration_secs <= 0.0 || duration_secs > 120.0 {
        return Err("invalid_duration".to_string());
    }
    if !start_secs.is_finite() || start_secs < 0.0 {
        return Err("invalid_start".to_string());
    }
    if !parameter.is_finite() {
        return Err("invalid_parameter".to_string());
    }
    let _ = stop_lab_audio();
    reset_lab_state();
    let target_rate = resolve_target_rate()?;
    let decoded = decode_excerpt(Path::new(&path), start_secs, duration_secs)?;

    let mut a = prepare_version(&decoded, target_rate, duration_secs)?;
    let mut b = match experiment.as_str() {
        "lossy" => {
            #[cfg(feature = "native_audio")]
            {
                opus_roundtrip(&a, target_rate, parameter.round().clamp(0.0, 512.0) as u32)?
            }
            #[cfg(not(feature = "native_audio"))]
            {
                return Err("unsupported_experiment".to_string());
            }
        }
        "sample_rate" => {
            let rate = parameter.round();
            if rate < 8_000.0 || rate > 384_000.0 {
                return Err("invalid_parameter".to_string());
            }
            reduce_sample_rate(&a, target_rate, rate as u32)?
        }
        "bit_depth" => {
            let bits = parameter.round();
            if !(4.0..=24.0).contains(&bits) {
                return Err("invalid_parameter".to_string());
            }
            let mut b = a.clone();
            quantize_tpdf(&mut b, bits as u32)?;
            b
        }
        "eq" => {
            let mut b = a.clone();
            apply_lab_eq(&mut b, target_rate, parameter as f32)?;
            b
        }
        "loudness" => {
            let mut b = a.clone();
            let _ = bias_loudness(&mut b, parameter as f32)?;
            b
        }
        _ => return Err("unsupported_experiment".to_string()),
    };

    let frames = (a.len() / LAB_CHANNELS).min(b.len() / LAB_CHANNELS);
    if frames == 0 {
        return Err("empty_excerpt".to_string());
    }
    let samples = frames * LAB_CHANNELS;
    a.truncate(samples);
    b.truncate(samples);

    let (target_lufs, gain_a_db, gain_b_db, loudness_matched) = if experiment == "loudness" {
        let gain_b = -(parameter as f64);
        let trim = protect_peak(&mut a, &mut b);
        (None, trim, gain_b + trim, false)
    } else {
        let (target, gain_a, gain_b) = match_loudness(&mut a, &mut b, LAB_CHANNELS, target_rate);
        (target, gain_a, gain_b, target.is_some())
    };
    let actual_duration_secs = frames as f64 / target_rate as f64;
    let info = LabPrepareInfo {
        duration_secs: actual_duration_secs,
        sample_rate: target_rate,
        loudness_matched,
        loudness_target_lufs: target_lufs.unwrap_or(0.0),
        gain_a_db,
        gain_b_db,
    };
    let mut state = LAB.lock().unwrap_or_else(|p| p.into_inner());
    state.prepared = Some(PreparedLab {
        versions: [Arc::new(a), Arc::new(b)],
        frames,
        sample_rate: target_rate,
        duration_secs: actual_duration_secs,
    });
    Ok(info)
}

/// Play a prepared version from the beginning without starting a trial.
pub fn lab_preview(choice: String) -> Result<(), String> {
    let version = match choice.as_str() {
        "a" => 0u8,
        "b" => 1u8,
        _ => return Err("invalid_choice".to_string()),
    };
    let (prepared, selector) = {
        let state = LAB.lock().unwrap_or_else(|p| p.into_inner());
        let Some(prepared) = state.prepared.as_ref() else {
            return Err("nothing_prepared".to_string());
        };
        let selector = Arc::clone(&state.selector);
        selector.store(version, Ordering::Relaxed);
        (clone_prepared(prepared), selector)
    };
    start_lab_audio(&prepared, selector)
}

/// Stop preview playback while keeping the prepared comparison.
pub fn lab_preview_stop() -> Result<(), String> {
    stop_lab_audio()
}

/// Start a preference-only listening pass (used by the loudness-bias reveal).
pub fn lab_start_preference() -> Result<(), String> {
    let (prepared, selector) = {
        let mut state = LAB.lock().unwrap_or_else(|p| p.into_inner());
        let prepared = match state.prepared.as_ref() {
            Some(prepared) => clone_prepared(prepared),
            None => return Err("nothing_prepared".to_string()),
        };
        let selector = Arc::clone(&state.selector);
        selector.store(0, Ordering::Relaxed);
        state.abx = None;
        state.preference_open = true;
        (prepared, selector)
    };
    start_lab_audio(&prepared, selector)
}

/// Stop the preference pass and return to the prepared screen.
pub fn lab_finish_preference() -> Result<(), String> {
    {
        let mut state = LAB.lock().unwrap_or_else(|p| p.into_inner());
        state.preference_open = false;
    }
    stop_lab_audio()
}

/// Begin a ten-trial blind ABX test on the prepared comparison.
pub fn lab_start() -> Result<(), String> {
    let (prepared, selector) = {
        let mut state = LAB.lock().unwrap_or_else(|p| p.into_inner());
        let prepared = match state.prepared.as_ref() {
            Some(prepared) => clone_prepared(prepared),
            None => return Err("nothing_prepared".to_string()),
        };
        let selector = Arc::clone(&state.selector);
        selector.store(0, Ordering::Relaxed);
        state.preference_open = false;
        state.abx = Some(AbxState {
            trial: 1,
            x_is_b: next_random_bool(),
            answered: false,
            score: 0,
        });
        (prepared, selector)
    };
    start_lab_audio(&prepared, selector)
}

/// Replay the current trial from the beginning.
pub fn lab_replay() -> Result<(), String> {
    let (prepared, selector) = {
        let state = LAB.lock().unwrap_or_else(|p| p.into_inner());
        let Some(prepared) = state.prepared.as_ref() else {
            return Err("nothing_prepared".to_string());
        };
        if !state.preference_open {
            let Some(abx) = state.abx.as_ref() else {
                return Err("test_not_started".to_string());
            };
            if abx.answered {
                return Err("trial_finished".to_string());
            }
        }
        (clone_prepared(prepared), Arc::clone(&state.selector))
    };
    start_lab_audio(&prepared, selector)
}

fn clone_prepared(prepared: &PreparedLab) -> PreparedLab {
    PreparedLab {
        versions: [
            Arc::clone(&prepared.versions[0]),
            Arc::clone(&prepared.versions[1]),
        ],
        frames: prepared.frames,
        sample_rate: prepared.sample_rate,
        duration_secs: prepared.duration_secs,
    }
}

/// Select A, B, or the hidden X for the current trial.
pub fn lab_select(choice: String) -> Result<(), String> {
    let state = LAB.lock().unwrap_or_else(|p| p.into_inner());
    if state.preference_open {
        let version = match choice.as_str() {
            "a" => 0u8,
            "b" => 1u8,
            _ => return Err("invalid_choice".to_string()),
        };
        state.selector.store(version, Ordering::Relaxed);
        return Ok(());
    }
    let Some(abx) = state.abx.as_ref() else {
        return Err("test_not_started".to_string());
    };
    if abx.answered {
        return Err("trial_finished".to_string());
    }
    let version = match choice.as_str() {
        "a" => 0u8,
        "b" => 1u8,
        "x" => {
            if abx.x_is_b {
                1
            } else {
                0
            }
        }
        _ => return Err("invalid_choice".to_string()),
    };
    state.selector.store(version, Ordering::Relaxed);
    Ok(())
}

/// Submit whether X was A or B. Returns the final result after trial 10.
pub fn lab_answer(choice: String) -> Result<Option<LabResult>, String> {
    let result = {
        let mut state = LAB.lock().unwrap_or_else(|p| p.into_inner());
        let Some(abx) = state.abx.as_mut() else {
            return Err("test_not_started".to_string());
        };
        if abx.answered {
            return Err("trial_finished".to_string());
        }
        let said_b = match choice.as_str() {
            "a" => false,
            "b" => true,
            _ => return Err("invalid_choice".to_string()),
        };
        if said_b == abx.x_is_b {
            abx.score += 1;
        }
        abx.answered = true;
        if abx.trial >= LAB_TRIALS {
            Some(LabResult {
                identified: abx.score,
                total: LAB_TRIALS,
            })
        } else {
            None
        }
    };
    let stop_result = stop_lab_audio();
    if let Err(error) = stop_result {
        return Err(error);
    }
    Ok(result)
}

/// Start the next trial after an answer, with a fresh hidden X mapping.
pub fn lab_next_trial() -> Result<(), String> {
    let (prepared, selector) = {
        let mut state = LAB.lock().unwrap_or_else(|p| p.into_inner());
        let prepared = match state.prepared.as_ref() {
            Some(prepared) => clone_prepared(prepared),
            None => return Err("nothing_prepared".to_string()),
        };
        let selector = Arc::clone(&state.selector);
        let Some(abx) = state.abx.as_mut() else {
            return Err("test_not_started".to_string());
        };
        if !abx.answered {
            return Err("answer_current_trial".to_string());
        }
        if abx.trial >= LAB_TRIALS {
            return Err("test_complete".to_string());
        }
        abx.trial += 1;
        abx.x_is_b = next_random_bool();
        abx.answered = false;
        selector.store(0, Ordering::Relaxed);
        (prepared, selector)
    };
    start_lab_audio(&prepared, selector)
}

/// Stop lab audio and release the prepared comparison. Call when leaving.
pub fn lab_dispose() -> Result<(), String> {
    let result = stop_lab_audio();
    let mut state = LAB.lock().unwrap_or_else(|p| p.into_inner());
    state.prepared = None;
    state.abx = None;
    state.preference_open = false;
    state.selector.store(0, Ordering::Relaxed);
    result
}

/// Current position and playing state for the UI's progress display.
#[flutter_rust_bridge::frb(sync)]
pub fn lab_get_progress() -> LabProgress {
    let duration_secs = LAB
        .lock()
        .unwrap_or_else(|p| p.into_inner())
        .prepared
        .as_ref()
        .map(|p| p.duration_secs)
        .unwrap_or(0.0);
    let (progress, playing) = read_audio_engine(|handle| {
        (
            handle.get_progress(),
            handle.state() == PlaybackState::Playing,
        )
    })
    .unwrap_or((None, false));
    LabProgress {
        position_secs: progress.map(|p| p.position_secs).unwrap_or(0.0),
        duration_secs,
        playing,
    }
}

/// Whether an ABX trial is currently awaiting an answer.
#[flutter_rust_bridge::frb(sync)]
pub fn lab_is_trial_open() -> bool {
    LAB.lock()
        .unwrap_or_else(|p| p.into_inner())
        .abx
        .as_ref()
        .is_some_and(|abx| !abx.answered && abx.trial > 0)
}
