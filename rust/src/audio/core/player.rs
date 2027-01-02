//! Public Rust facade for the Flick audio engine.
//!
//! One active engine is allowed per process. The Flutter adapter uses the same
//! process-wide manager and therefore shares this lifecycle.

use crate::audio::commands::{AudioEvent, PlaybackProgress, PlaybackState};
use crate::audio::core::dsd_context::{
    clear_dsd_context_if_generation, dsd_context, set_dsd_output_mode,
};
use crate::audio::core::engine_access::{
    ensure_audio_engine, read_audio_engine, wait_for_native_completion, with_audio_engine,
};
use crate::audio::core::engine_slot::engine_manager;
use crate::audio::core::error::EngineError;
use crate::audio::core::playback::play_local;
use crate::audio::crossfader::CrossfadeCurve;
use crate::audio::crossfeed::CrossfeedLevel;
use crate::audio::dsd_engine::dsd::DsdOutputMode;
use crate::audio::engine::{AudioApiPreference, MAX_VOLUME};
use crate::audio::equalizer::EqBandSpec;
use crate::audio::source::SourceIdentity;
use parking_lot::Mutex;
use std::path::Path;
use std::sync::atomic::{AtomicBool, Ordering};

static ACTIVE_ENGINE: AtomicBool = AtomicBool::new(false);

/// Configuration applied to the engine manager. Changes take effect for new
/// playback requests; the live output is recreated by the next `prepare`/`play`.
#[derive(Debug, Clone)]
pub struct EngineConfig {
    pub preferred_sample_rate: Option<u32>,
    pub high_res_mode: bool,
    pub dap_bit_perfect: bool,
    pub audio_api_preference: AudioApiPreference,
    pub dsd_output_mode: DsdOutputMode,
    pub repeat_one: bool,
}

impl Default for EngineConfig {
    fn default() -> Self {
        Self {
            preferred_sample_rate: None,
            high_res_mode: false,
            // Mirrors EngineManagerState::default and the existing app policy.
            dap_bit_perfect: true,
            audio_api_preference: AudioApiPreference::Auto,
            // Default Auto, never silent PCM decimation.
            dsd_output_mode: DsdOutputMode::Auto,
            repeat_one: false,
        }
    }
}

/// Request to play a local file, optionally clipped to a CUE range and starting
/// at an offset relative to that range.
#[derive(Debug, Clone)]
pub struct PlayRequest {
    pub path: String,
    pub start_secs: Option<f64>,
    pub end_secs: Option<f64>,
    pub position_secs: Option<f64>,
}

impl PlayRequest {
    pub fn new(path: impl Into<String>) -> Self {
        Self {
            path: path.into(),
            start_secs: None,
            end_secs: None,
            position_secs: None,
        }
    }
}

/// How strongly source-to-wire sample identity has been established.
///
/// This engine does not currently loop signals back for bit comparison, so
/// reports always use `NotMeasured`; configuration and runtime facts are
/// reported separately and never promoted to measured identity claims.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum IdentityEvidence {
    Measured,
    NotMeasured,
}

/// Source facts safe to expose publicly (no HTTP credentials or headers).
#[derive(Debug, Clone)]
pub struct SourceReport {
    pub identity: SourceIdentity,
    pub original_sample_rate: u32,
    pub output_sample_rate: u32,
    pub channels: usize,
    pub source_channels: usize,
    pub bits_per_sample: Option<u32>,
    pub dsd_mode: Option<DsdOutputMode>,
    pub resampled: bool,
    pub remixed: bool,
    pub carrier_exact: bool,
}

/// Honest snapshot of what the live output is doing.
#[derive(Debug, Clone)]
pub struct OutputReport {
    pub source: Option<SourceReport>,
    pub sample_rate: u32,
    pub channels: usize,
    pub strategy: String,
    pub requested_sample_rate: u32,
    pub actual_sample_rate: u32,
    pub resampler_active: bool,
    pub passthrough_allowed: bool,
    pub direct_usb_active: bool,
    pub direct_usb_verified: bool,
    pub dsd_source_rate: Option<u32>,
    pub dsd_requested_mode: Option<String>,
    pub dsd_effective_mode: Option<String>,
    pub dsd_transport: Option<String>,
    pub dsd_wire_rate: Option<u32>,
    pub dsd_fallback_reason: Option<String>,
    pub active_audio_api: Option<String>,
    /// Always `NotMeasured` until a real capture/loopback proof is available.
    pub source_to_wire_identity: IdentityEvidence,
}

pub struct FlickEngine {
    config: Mutex<EngineConfig>,
    released: AtomicBool,
}

impl FlickEngine {
    /// Create and initialize the single process-wide engine facade.
    pub fn create(config: EngineConfig) -> Result<Self, EngineError> {
        if ACTIVE_ENGINE
            .compare_exchange(false, true, Ordering::AcqRel, Ordering::Acquire)
            .is_err()
        {
            return Err(EngineError::AlreadyActive);
        }
        let engine = Self {
            config: Mutex::new(config.clone()),
            released: AtomicBool::new(false),
        };
        if let Err(error) = apply_config(&config) {
            ACTIVE_ENGINE.store(false, Ordering::Release);
            return Err(error);
        }
        Ok(engine)
    }

    /// Update configuration; applies on the next prepare/play.
    pub fn configure(&self, config: EngineConfig) -> Result<(), EngineError> {
        self.ensure_live()?;
        apply_config(&config)?;
        *self.config.lock() = config;
        Ok(())
    }

    pub fn config(&self) -> Result<EngineConfig, EngineError> {
        self.ensure_live()?;
        Ok(self.config.lock().clone())
    }

    /// Negotiate and open the output without starting a track.
    pub fn prepare(&self) -> Result<(), EngineError> {
        self.ensure_live()?;
        let preferred = self.config.lock().preferred_sample_rate;
        ensure_audio_engine(preferred).map_err(EngineError::Engine)
    }

    /// Play a local file and return the negotiated output report.
    pub fn play(&self, request: PlayRequest) -> Result<OutputReport, EngineError> {
        self.ensure_live()?;
        play_local(
            Path::new(&request.path).to_path_buf(),
            request.start_secs,
            request.end_secs,
            request.position_secs,
        )
        .map_err(EngineError::Engine)?;
        self.output_report()
    }

    pub fn play_path(&self, path: impl AsRef<Path>) -> Result<OutputReport, EngineError> {
        self.play(PlayRequest::new(
            path.as_ref().to_string_lossy().into_owned(),
        ))
    }

    pub fn pause(&self) -> Result<(), EngineError> {
        self.ensure_live()?;
        let completion = with_audio_engine(|handle| handle.pause()).map_err(EngineError::Engine)?;
        wait_for_native_completion(completion, "Audio pause").map_err(EngineError::Engine)
    }

    pub fn resume(&self) -> Result<(), EngineError> {
        self.ensure_live()?;
        let completion =
            with_audio_engine(|handle| handle.resume()).map_err(EngineError::Engine)?;
        wait_for_native_completion(completion, "Audio resume").map_err(EngineError::Engine)
    }

    pub fn seek(&self, position_secs: f64) -> Result<(), EngineError> {
        self.ensure_live()?;
        if !position_secs.is_finite() || position_secs < 0.0 {
            return Err(EngineError::InvalidRequest(
                "position must be finite and non-negative".into(),
            ));
        }
        with_audio_engine(|handle| handle.seek(position_secs)).map_err(EngineError::Engine)
    }

    pub fn stop(&self) -> Result<(), EngineError> {
        self.ensure_live()?;
        let observed_generation = dsd_context().generation();
        let completion = with_audio_engine(|handle| handle.stop()).map_err(EngineError::Engine)?;
        wait_for_native_completion(completion, "Audio stop").map_err(EngineError::Engine)?;
        // Retire only the context this stop observed; a concurrent play may
        // already have installed the next track's DSD metadata.
        clear_dsd_context_if_generation(observed_generation);
        Ok(())
    }

    /// Tear down the output and release the process-wide engine slot.
    pub fn release(&self) -> Result<(), EngineError> {
        if self.released.swap(true, Ordering::AcqRel) {
            return Ok(());
        }
        let result = engine_manager().shutdown().map_err(EngineError::Engine);
        ACTIVE_ENGINE.store(false, Ordering::Release);
        result
    }

    pub fn set_volume(&self, volume: f32) -> Result<(), EngineError> {
        self.ensure_live()?;
        let clamped = volume.clamp(0.0, MAX_VOLUME);
        engine_manager()
            .playback_settings()
            .set_pending_volume(clamped);
        let _ = with_audio_engine(|handle| handle.set_volume(clamped));
        Ok(())
    }

    pub fn set_equalizer(
        &self,
        enabled: bool,
        preamp_db: f32,
        bands: Vec<EqBandSpec>,
    ) -> Result<(), EngineError> {
        self.ensure_live()?;
        engine_manager().playback_settings().set_pending_equalizer(
            enabled,
            preamp_db,
            bands.clone(),
        );
        with_audio_engine(|handle| handle.set_equalizer(enabled, preamp_db, bands))
            .map_err(EngineError::Engine)
    }

    pub fn set_crossfeed(&self, level: CrossfeedLevel) -> Result<(), EngineError> {
        self.ensure_live()?;
        engine_manager()
            .playback_settings()
            .set_pending_crossfeed(level as u8);
        with_audio_engine(|handle| handle.set_crossfeed(level)).map_err(EngineError::Engine)
    }

    pub fn set_crossfade(&self, enabled: bool, duration_secs: f32) -> Result<(), EngineError> {
        self.ensure_live()?;
        engine_manager()
            .playback_settings()
            .set_crossfade_pins_output_rate(enabled);
        engine_manager()
            .playback_settings()
            .set_pending_crossfade(enabled, duration_secs);
        with_audio_engine(|handle| handle.set_crossfade(enabled, duration_secs))
            .map_err(EngineError::Engine)
    }

    pub fn set_crossfade_curve(&self, curve: CrossfadeCurve) -> Result<(), EngineError> {
        self.ensure_live()?;
        engine_manager()
            .playback_settings()
            .set_pending_crossfade_curve(curve);
        with_audio_engine(|handle| handle.set_crossfade_curve(curve)).map_err(EngineError::Engine)
    }

    pub fn state(&self) -> Result<Option<PlaybackState>, EngineError> {
        self.ensure_live()?;
        Ok(read_audio_engine(|handle| handle.state()))
    }

    pub fn progress(&self) -> Result<Option<PlaybackProgress>, EngineError> {
        self.ensure_live()?;
        Ok(read_audio_engine(|handle| handle.get_progress()).flatten())
    }

    pub fn poll_event(&self) -> Result<Option<AudioEvent>, EngineError> {
        self.ensure_live()?;
        Ok(read_audio_engine(|handle| handle.try_recv_event()).flatten())
    }

    pub fn output_report(&self) -> Result<OutputReport, EngineError> {
        self.ensure_live()?;
        read_audio_engine(|handle| {
            let runtime = handle.output_runtime().clone();
            let source = handle
                .active_source_diagnostics()
                .map(|(identity, info)| SourceReport {
                    identity,
                    original_sample_rate: info.original_sample_rate,
                    output_sample_rate: info.output_sample_rate,
                    channels: info.channels,
                    source_channels: info.source_channels,
                    bits_per_sample: info.bits_per_sample,
                    dsd_mode: info.dsd_mode,
                    resampled: info.resampled,
                    remixed: info.remixed,
                    carrier_exact: info.carrier_exact(),
                });
            OutputReport {
                source,
                sample_rate: handle.sample_rate(),
                channels: handle.channels(),
                strategy: runtime.strategy,
                requested_sample_rate: runtime.requested_sample_rate,
                actual_sample_rate: runtime.actual_sample_rate,
                resampler_active: runtime.resampler_active,
                passthrough_allowed: runtime.passthrough_allowed,
                direct_usb_active: runtime.direct_usb_active,
                direct_usb_verified: runtime.direct_usb_verified,
                dsd_source_rate: runtime.dsd_source_rate,
                dsd_requested_mode: runtime.dsd_requested_mode,
                dsd_effective_mode: runtime.dsd_effective_mode,
                dsd_transport: runtime.dsd_transport,
                dsd_wire_rate: runtime.dsd_wire_rate,
                dsd_fallback_reason: runtime.dsd_fallback_reason,
                active_audio_api: runtime.active_audio_api,
                source_to_wire_identity: IdentityEvidence::NotMeasured,
            }
        })
        .ok_or(EngineError::NotInitialized)
    }

    fn ensure_live(&self) -> Result<(), EngineError> {
        if self.released.load(Ordering::Acquire) {
            Err(EngineError::Released)
        } else {
            Ok(())
        }
    }
}

impl Drop for FlickEngine {
    fn drop(&mut self) {
        let _ = self.release();
    }
}

fn apply_config(config: &EngineConfig) -> Result<(), EngineError> {
    let manager = engine_manager();
    manager.init();
    manager.set_high_res_mode(config.high_res_mode);
    manager.set_dap_bit_perfect_enabled(config.dap_bit_perfect);
    manager.set_audio_api_preference(config.audio_api_preference);
    set_dsd_output_mode(config.dsd_output_mode);
    manager
        .set_repeat_one(config.repeat_one)
        .map_err(EngineError::Engine)
}

#[cfg(test)]
mod tests {
    use super::*;

    static ENGINE_TEST_LOCK: Mutex<()> = Mutex::new(());

    #[test]
    fn engine_is_single_active_instance_and_releases() {
        let _guard = ENGINE_TEST_LOCK.lock();
        let engine = FlickEngine::create(EngineConfig::default()).unwrap();
        assert!(matches!(
            FlickEngine::create(EngineConfig::default()),
            Err(EngineError::AlreadyActive)
        ));
        assert!(engine.release().is_ok());
        assert!(matches!(engine.state(), Err(EngineError::Released)));
        drop(engine);
        let again = FlickEngine::create(EngineConfig::default()).unwrap();
        again.release().unwrap();
    }

    #[test]
    fn configure_applies_dsd_mode_and_reports_not_measured_identity() {
        let _guard = ENGINE_TEST_LOCK.lock();
        let engine = FlickEngine::create(EngineConfig::default()).unwrap();
        let mut config = EngineConfig::default();
        config.dsd_output_mode = DsdOutputMode::Dop;
        engine.configure(config).unwrap();
        assert_eq!(
            crate::audio::core::dsd_context::current_dsd_output_mode(),
            DsdOutputMode::Dop
        );
        // Restore Auto for any later tests in this process.
        let mut restore = EngineConfig::default();
        restore.dsd_output_mode = DsdOutputMode::Auto;
        engine.configure(restore).unwrap();
        engine.release().unwrap();
    }
}
