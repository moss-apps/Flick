//! Shared access helpers for the process-wide engine manager.

use crate::audio::core::engine_slot::engine_manager;
use crate::audio::dsd_engine::dsd::DsdOutputMode;
use crate::audio::engine::AudioEngineHandle;
use crate::audio::strategy::OutputStrategy;

pub fn with_audio_engine<T>(
    f: impl FnOnce(&AudioEngineHandle) -> Result<T, String>,
) -> Result<T, String> {
    engine_manager().with_rust_handle(f)
}

pub fn read_audio_engine<T>(f: impl FnOnce(&AudioEngineHandle) -> T) -> Option<T> {
    engine_manager().read_rust_handle(f)
}

pub fn ensure_audio_engine(preferred_sample_rate: Option<u32>) -> Result<(), String> {
    engine_manager().ensure_rust_engine(preferred_sample_rate, vec![], None)
}

pub fn ensure_dsd_audio_engine(
    preferred_sample_rate: Option<u32>,
    excluded: Vec<OutputStrategy>,
    dsd_mode: DsdOutputMode,
) -> Result<(), String> {
    engine_manager().ensure_rust_engine(preferred_sample_rate, excluded, Some(dsd_mode))
}

pub fn wait_for_native_completion(
    completion: crossbeam_channel::Receiver<()>,
    action: &str,
) -> Result<(), String> {
    completion
        .recv_timeout(std::time::Duration::from_secs(5))
        .map_err(|error| format!("{action} did not complete: {error}"))
}
