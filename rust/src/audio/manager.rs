use crate::audio::core::state::PlaybackSettings;
use crate::audio::engine::{
    create_audio_engine, desired_output_signature_for_dsd_mode, AudioApiPreference,
    AudioEngineHandle, TUNING_432HZ_ENABLED,
};
use crate::audio::strategy::OutputStrategy;

use crate::audio::dsd_engine::dsd::DsdOutputMode;
use parking_lot::Mutex;
use std::sync::OnceLock;
use tokio::runtime::{Builder, Runtime};
use tokio::sync::Mutex as AsyncMutex;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AudioCapability {
    UsbDac,
    HiResInternal,
    Standard,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AudioEngine {
    Default,
    Rust,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AudioCapabilitySnapshot {
    pub capabilities: Vec<AudioCapability>,
    pub route_type: String,
    pub route_label: Option<String>,
    pub max_sample_rate: Option<u32>,
}

impl Default for AudioCapabilitySnapshot {
    fn default() -> Self {
        Self::standard()
    }
}

impl AudioCapabilitySnapshot {
    pub fn standard() -> Self {
        Self {
            capabilities: vec![AudioCapability::Standard],
            route_type: "unknown".to_string(),
            route_label: None,
            max_sample_rate: None,
        }
    }

    pub fn normalize(mut self) -> Self {
        let mut deduped = Vec::with_capacity(self.capabilities.len());
        for capability in self.capabilities {
            if !deduped.contains(&capability) {
                deduped.push(capability);
            }
        }

        deduped.retain(|capability| *capability != AudioCapability::Standard);
        if deduped.is_empty() {
            deduped.push(AudioCapability::Standard);
        } else {
            deduped.sort_by_key(|capability| capability_priority(*capability));
        }

        self.capabilities = deduped;
        self
    }

    pub fn has_capability(&self, capability: AudioCapability) -> bool {
        self.capabilities.contains(&capability)
    }

    pub fn prefers_rust_engine(&self) -> bool {
        self.has_capability(AudioCapability::UsbDac)
            || self.has_capability(AudioCapability::HiResInternal)
    }

    pub fn primary_capability(&self) -> AudioCapability {
        self.capabilities
            .iter()
            .copied()
            .min_by_key(|capability| capability_priority(*capability))
            .unwrap_or(AudioCapability::Standard)
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct EngineSelection {
    pub engine: AudioEngine,
    pub primary_capability: AudioCapability,
    pub capabilities: Vec<AudioCapability>,
    pub high_res_mode: bool,
}

struct EngineManagerState {
    current: Option<AudioEngine>,
    rust_handle: Option<AudioEngineHandle>,
    repeat_one: bool,
    high_res_mode: bool,
    dap_bit_perfect_enabled: bool,
    audio_api_preference: AudioApiPreference,
    capability_snapshot: AudioCapabilitySnapshot,
}

impl Default for EngineManagerState {
    fn default() -> Self {
        Self {
            current: None,
            rust_handle: None,
            repeat_one: false,
            high_res_mode: false,
            dap_bit_perfect_enabled: true,
            audio_api_preference: AudioApiPreference::Auto,
            capability_snapshot: AudioCapabilitySnapshot::default(),
        }
    }
}

impl EngineManagerState {
    fn install_rust_handle(&mut self, handle: AudioEngineHandle) -> Result<(), String> {
        // A play can replace the engine to switch rates or output strategies.
        // Enqueue the latest guard before exposing the handle to play/queue calls.
        if self.repeat_one {
            handle.set_repeat_one(true)?;
        }
        self.current = Some(AudioEngine::Rust);
        self.rust_handle = Some(handle);
        Ok(())
    }
}

pub struct EngineManager {
    runtime: OnceLock<Runtime>,
    init_gate: AsyncMutex<()>,
    state: Mutex<EngineManagerState>,
    playback: PlaybackSettings,
}

impl EngineManager {
    pub fn new() -> Self {
        Self {
            runtime: OnceLock::new(),
            init_gate: AsyncMutex::new(()),
            state: Mutex::new(EngineManagerState::default()),
            playback: PlaybackSettings::new(),
        }
    }

    pub fn playback_settings(&self) -> &PlaybackSettings {
        &self.playback
    }

    fn runtime(&self) -> &Runtime {
        self.runtime.get_or_init(|| {
            Builder::new_multi_thread()
                .worker_threads(2)
                .thread_name("audio-engine-manager")
                .enable_all()
                .build()
                .expect("failed to create engine manager runtime")
        })
    }

    pub fn init(&self) {
        let mut state = self.state.lock();
        if state.current.is_none() {
            state.current = Some(AudioEngine::Default);
        }
    }

    pub fn set_high_res_mode(&self, enabled: bool) {
        let mut state = self.state.lock();
        state.high_res_mode = enabled;
        if !enabled && state.rust_handle.is_none() {
            state.current = Some(AudioEngine::Default);
        }
    }

    pub fn is_high_res_mode_enabled(&self) -> bool {
        self.state.lock().high_res_mode
    }

    pub fn set_dap_bit_perfect_enabled(&self, enabled: bool) {
        self.state.lock().dap_bit_perfect_enabled = enabled;
    }

    pub fn get_dap_bit_perfect_enabled(&self) -> bool {
        self.state.lock().dap_bit_perfect_enabled
    }

    /// Set the preferred Android audio API (AAudio / OpenSL ES / Auto). The
    /// running engine is NOT restarted eagerly; the change applies on the next
    /// `ensure_rust_engine`, where the preference is compared against the value
    /// the live engine was built with to decide whether to reopen the stream.
    pub fn set_audio_api_preference(&self, preference: AudioApiPreference) {
        self.state.lock().audio_api_preference = preference;
    }

    pub fn get_audio_api_preference(&self) -> AudioApiPreference {
        self.state.lock().audio_api_preference
    }

    pub fn set_432hz_tuning_enabled(&self, enabled: bool) {
        TUNING_432HZ_ENABLED.store(enabled, std::sync::atomic::Ordering::Relaxed);
        let _ = self.with_rust_handle(|handle| {
            handle.set_432hz_tuning_enabled(enabled);
            Ok(())
        });
    }

    pub fn capability_route_type(&self) -> String {
        self.state.lock().capability_snapshot.route_type.clone()
    }

    pub fn set_capability_snapshot(&self, snapshot: AudioCapabilitySnapshot) {
        self.state.lock().capability_snapshot = snapshot.normalize();
    }

    pub fn current_engine(&self) -> Option<AudioEngine> {
        self.state.lock().current
    }

    pub fn is_rust_initialized(&self) -> bool {
        self.state.lock().rust_handle.is_some()
    }

    pub fn set_repeat_one(&self, enabled: bool) -> Result<(), String> {
        let mut state = self.state.lock();
        state.repeat_one = enabled;
        match state.rust_handle.as_ref() {
            Some(handle) => handle.set_repeat_one(enabled),
            None => Ok(()),
        }
    }

    pub fn is_repeat_one(&self) -> bool {
        self.state.lock().repeat_one
    }

    pub fn selection(&self, preferred_sample_rate: Option<u32>) -> Result<EngineSelection, String> {
        self.runtime()
            .block_on(self.selection_async(preferred_sample_rate))
    }

    pub fn capability_snapshot(
        &self,
        preferred_sample_rate: Option<u32>,
    ) -> Result<AudioCapabilitySnapshot, String> {
        self.runtime()
            .block_on(self.capability_snapshot_async(preferred_sample_rate))
    }

    pub fn is_dac_available(&self, preferred_sample_rate: Option<u32>) -> Result<bool, String> {
        self.capability_snapshot(preferred_sample_rate)
            .map(|snapshot| snapshot.has_capability(AudioCapability::UsbDac))
    }

    pub fn ensure_rust_engine(
        &self,
        preferred_sample_rate: Option<u32>,
        excluded_strategies: Vec<OutputStrategy>,
        resolved_dsd_mode: Option<DsdOutputMode>,
    ) -> Result<(), String> {
        self.runtime().block_on(self.ensure_rust_engine_async(
            preferred_sample_rate,
            excluded_strategies,
            resolved_dsd_mode,
        ))
    }

    pub fn with_rust_handle<T>(
        &self,
        f: impl FnOnce(&AudioEngineHandle) -> Result<T, String>,
    ) -> Result<T, String> {
        let state = self.state.lock();
        let handle = state
            .rust_handle
            .as_ref()
            .ok_or_else(|| "Rust audio engine is not initialized".to_string())?;
        f(handle)
    }

    pub fn read_rust_handle<T>(&self, f: impl FnOnce(&AudioEngineHandle) -> T) -> Option<T> {
        let state = self.state.lock();
        state.rust_handle.as_ref().map(f)
    }

    pub fn with_rust_handle_mut<T>(
        &self,
        f: impl FnOnce(&mut AudioEngineHandle) -> Result<T, String>,
    ) -> Result<T, String> {
        let mut state = self.state.lock();
        let handle = state
            .rust_handle
            .as_mut()
            .ok_or_else(|| "Rust audio engine is not initialized".to_string())?;
        f(handle)
    }

    pub fn shutdown(&self) -> Result<(), String> {
        self.runtime().block_on(self.shutdown_async())
    }

    async fn selection_async(
        &self,
        preferred_sample_rate: Option<u32>,
    ) -> Result<EngineSelection, String> {
        let high_res_mode = self.state.lock().high_res_mode;
        let capability_snapshot = self
            .capability_snapshot_async(preferred_sample_rate)
            .await?;
        Ok(selection_from_snapshot(capability_snapshot, high_res_mode))
    }

    async fn capability_snapshot_async(
        &self,
        preferred_sample_rate: Option<u32>,
    ) -> Result<AudioCapabilitySnapshot, String> {
        let capability_hint = self.state.lock().capability_snapshot.clone();
        tokio::task::spawn_blocking(move || {
            detect_capabilities_blocking(preferred_sample_rate, capability_hint)
        })
        .await
        .map_err(|error| format!("Audio capability detection task failed: {}", error))
    }

    async fn ensure_rust_engine_async(
        &self,
        preferred_sample_rate: Option<u32>,
        excluded_strategies: Vec<OutputStrategy>,
        resolved_dsd_mode: Option<DsdOutputMode>,
    ) -> Result<(), String> {
        let _gate = self.init_gate.lock().await;
        let selection = self.selection_async(preferred_sample_rate).await?;

        if selection.engine != AudioEngine::Rust {
            self.state.lock().current = Some(AudioEngine::Default);
            return Err(
                "Rust audio engine initialization skipped: no high-capability output path is available and high-res mode is disabled"
                    .to_string(),
            );
        }

        let allow_dap_native = selection.high_res_mode;
        let dap_bit_perfect_enabled = self.state.lock().dap_bit_perfect_enabled;
        let audio_api_preference = self.state.lock().audio_api_preference;
        let desired_signature =
            desired_output_signature_for_dsd_mode(preferred_sample_rate, resolved_dsd_mode);
        let desired_payload_mode = desired_payload_mode(resolved_dsd_mode);
        {
            let mut state = self.state.lock();
            let should_reuse = state.rust_handle.as_ref().is_some_and(|handle| {
                // A dead command thread drops the channel receiver, so every
                // later command fails with "disconnected channel" and the
                // engine can never recover. Never reuse a dead handle.
                if !handle.is_alive() {
                    crate::dev_eprintln!(
                        "[MANAGER] rust engine command thread is dead; forcing recreation"
                    );
                    return false;
                }

                // Payload encoding is fixed for an engine's lifetime. PCM at
                // 176.4k/352.8k and raw DSD can share the same clock, so rate
                // equality alone must never allow a cross-mode reuse.
                if handle.dsd_output_mode() != desired_payload_mode {
                    crate::dev_eprintln!(
                        "[MANAGER] rust engine payload mode {:?} != desired {:?}; forcing recreation",
                        handle.dsd_output_mode(),
                        desired_payload_mode
                    );
                    return false;
                }

                #[cfg(target_os = "android")]
                {
                    let strategy = handle.output_runtime().strategy.as_str();
                    // A caller-provided exclusion (e.g. the DoP -> PCM
                    // decimation fallback) must force a recreate even when
                    // the rate/strategy checks below would reuse the handle.
                    if excluded_strategies
                        .iter()
                        .any(|excluded| excluded.as_str() == strategy)
                    {
                        crate::dev_eprintln!(
                            "[MANAGER] rust engine strategy={} is caller-excluded; forcing recreation",
                            strategy
                        );
                        return false;
                    }

                    if handle.output_signature() == desired_signature {
                        return true;
                    }
                    if desired_signature.starts_with("android-uac2:") {
                        return false;
                    }

                    // Don't reuse across DSD mode changes (Dop vs native
                    // backends corrupt the bitstream).
                    let desired_dsd_dop = desired_signature.contains(":dsd-dop:");
                    let desired_dsd_native = desired_signature.contains(":dsd-native:");
                    if (desired_dsd_dop && strategy != "dsd_dop")
                        || (desired_dsd_native && strategy != "dsd_native")
                    {
                        return false;
                    }

                    let requested_rate = preferred_sample_rate.unwrap_or(48_000);
                    // android-direct: never reuse — the DIRECT AudioTrack
                    // doesn't survive track transitions (restoreTrack_l churn
                    // on the sole direct slot); recreate instead.
                    return (handle.output_signature().starts_with("android-shared:")
                        || handle.output_signature().starts_with("android-alsa:"))
                        && handle.sample_rate() == requested_rate
                        && (allow_dap_native || strategy != "dap_native")
                        && dap_bit_perfect_enabled == (strategy == "dap_native")
                        && handle.audio_api_pref() == audio_api_preference;
                }

                #[cfg(not(target_os = "android"))]
                return handle.output_signature() == desired_signature;
            });

            if should_reuse {
                state.current = Some(AudioEngine::Rust);
                return Ok(());
            }
        }

        let previous_handle = {
            let mut state = self.state.lock();
            state.current = None;
            state.rust_handle.take()
        };

        if let Some(handle) = previous_handle {
            tokio::task::spawn_blocking(move || handle.shutdown())
                .await
                .map_err(|error| format!("Existing engine shutdown task failed: {}", error))??;
        }

        #[cfg(all(feature = "uac2", target_os = "android"))]
        crate::uac2::force_release_usb_session();

        let new_handle = tokio::task::spawn_blocking(move || {
            create_audio_engine(
                preferred_sample_rate,
                allow_dap_native,
                dap_bit_perfect_enabled,
                excluded_strategies,
                audio_api_preference,
                resolved_dsd_mode,
            )
        })
        .await
        .map_err(|error| format!("Rust engine initialization task failed: {}", error))??;

        let mut state = self.state.lock();
        state.install_rust_handle(new_handle)?;
        if let Some(volume) = self
            .playback
            .take_pending_volume()
            .or_else(|| Some(self.playback.last_volume()))
        {
            if let Some(handle) = state.rust_handle.as_ref() {
                let _ = handle.set_volume(volume);
            }
        }
        if let Some((enabled, duration_secs, curve)) = self.playback.take_pending_crossfade() {
            if let Some(handle) = state.rust_handle.as_ref() {
                let _ = handle.set_crossfade(enabled, duration_secs);
                let _ = handle.set_crossfade_curve(curve);
            }
        }
        if let Some((enabled, preamp_db, specs)) = self.playback.take_pending_equalizer() {
            if let Some(handle) = state.rust_handle.as_ref() {
                let _ = handle.set_equalizer(enabled, preamp_db, specs);
            }
        }
        if let Some(level) = self.playback.take_pending_crossfeed() {
            if let Some(handle) = state.rust_handle.as_ref() {
                let _ =
                    handle.set_crossfeed(crate::audio::crossfeed::CrossfeedLevel::from_u8(level));
            }
        }
        Ok(())
    }

    async fn shutdown_async(&self) -> Result<(), String> {
        let _gate = self.init_gate.lock().await;
        let previous_handle = {
            let mut state = self.state.lock();
            state.current = None;
            state.rust_handle.take()
        };

        if let Some(handle) = previous_handle {
            tokio::task::spawn_blocking(move || handle.shutdown())
                .await
                .map_err(|error| format!("Rust engine shutdown task failed: {}", error))??;
        }

        #[cfg(all(feature = "uac2", target_os = "android"))]
        crate::uac2::force_release_usb_session();

        Ok(())
    }
}

fn desired_payload_mode(resolved_dsd_mode: Option<DsdOutputMode>) -> DsdOutputMode {
    match resolved_dsd_mode {
        Some(DsdOutputMode::Dop) => DsdOutputMode::Dop,
        Some(DsdOutputMode::Native) => DsdOutputMode::Native,
        _ => DsdOutputMode::PcmDecimation,
    }
}

fn selection_from_snapshot(
    capability_snapshot: AudioCapabilitySnapshot,
    high_res_mode: bool,
) -> EngineSelection {
    EngineSelection {
        engine: AudioEngine::Rust,
        primary_capability: capability_snapshot.primary_capability(),
        capabilities: capability_snapshot.capabilities,
        high_res_mode,
    }
}

fn capability_priority(capability: AudioCapability) -> u8 {
    match capability {
        AudioCapability::UsbDac => 0,
        AudioCapability::HiResInternal => 1,
        AudioCapability::Standard => 2,
    }
}

#[cfg(target_os = "android")]
fn merge_android_device_profile(mut snapshot: AudioCapabilitySnapshot) -> AudioCapabilitySnapshot {
    let Some(profile) = crate::audio::device::current_device_profile() else {
        return snapshot.normalize();
    };

    let internal_route = matches!(
        snapshot.route_type.as_str(),
        "unknown" | "internal" | "wired"
    );
    if internal_route && (profile.confirmed_bit_perfect || profile.max_sample_rate > 48_000) {
        snapshot.capabilities.push(AudioCapability::HiResInternal);
    }

    if snapshot.route_type == "unknown" && profile.is_dap() {
        snapshot.route_type = "internal".to_string();
    }

    if profile.max_sample_rate > snapshot.max_sample_rate.unwrap_or_default() {
        snapshot.max_sample_rate = Some(profile.max_sample_rate);
    }

    if snapshot.route_label.is_none() && internal_route {
        if let crate::audio::device::DeviceKind::Dap(brand) = profile.kind {
            snapshot.route_label = Some(format!("{} internal DAC", brand));
        }
    }

    snapshot.normalize()
}

fn detect_capabilities_blocking(
    preferred_sample_rate: Option<u32>,
    capability_hint: AudioCapabilitySnapshot,
) -> AudioCapabilitySnapshot {
    let snapshot = {
        #[cfg(target_os = "android")]
        {
            merge_android_device_profile(capability_hint)
        }

        #[cfg(not(target_os = "android"))]
        {
            capability_hint.normalize()
        }
    };

    #[cfg(all(feature = "uac2", target_os = "android"))]
    {
        let mut snapshot = snapshot;
        if crate::uac2::android_direct_output_signature(preferred_sample_rate).is_some()
            && !snapshot.has_capability(AudioCapability::UsbDac)
        {
            snapshot.capabilities.push(AudioCapability::UsbDac);
        }
        return snapshot.normalize();
    }

    #[cfg(all(feature = "uac2", not(target_os = "android")))]
    {
        let _ = preferred_sample_rate;
        if crate::uac2::enumerate_uac2_devices()
            .map(|devices| !devices.is_empty())
            .unwrap_or(false)
        {
            return AudioCapabilitySnapshot {
                capabilities: vec![AudioCapability::UsbDac],
                route_type: "usb".to_string(),
                route_label: Some("USB DAC".to_string()),
                max_sample_rate: None,
            }
            .normalize();
        }

        return snapshot;
    }

    #[cfg(not(feature = "uac2"))]
    {
        let _ = preferred_sample_rate;
        snapshot
    }
}

#[cfg(test)]
mod tests {
    use super::{
        desired_payload_mode, selection_from_snapshot, AudioCapability, AudioCapabilitySnapshot,
        AudioEngine, DsdOutputMode, EngineManager,
    };
    use crate::audio::{commands::AudioCommand, engine::AudioEngineHandle};

    #[test]
    fn init_marks_default_without_loading_rust_engine() {
        let manager = EngineManager::new();
        manager.init();

        assert_eq!(manager.current_engine(), Some(AudioEngine::Default));
        assert!(!manager.is_rust_initialized());
    }

    #[test]
    fn repeat_one_is_queued_before_play_on_each_replacement_engine() {
        let manager = EngineManager::new();
        manager.set_repeat_one(true).unwrap();
        let mut latest_commands = None;
        for rate in [44_100, 48_000] {
            let (handle, commands) = AudioEngineHandle::without_output_for_test(rate);
            manager.state.lock().install_rust_handle(handle).unwrap();
            manager
                .with_rust_handle(|handle| handle.play("track.wav".into()))
                .unwrap();
            assert!(matches!(
                commands.try_recv(),
                Ok(AudioCommand::SetRepeatOne { enabled: true })
            ));
            assert!(matches!(commands.try_recv(), Ok(AudioCommand::Play { .. })));
            latest_commands = Some(commands);
        }
        manager.set_repeat_one(false).unwrap();
        assert!(matches!(
            latest_commands.unwrap().try_recv(),
            Ok(AudioCommand::SetRepeatOne { enabled: false })
        ));
        let (handle, commands) = AudioEngineHandle::without_output_for_test(96_000);
        manager.state.lock().install_rust_handle(handle).unwrap();
        assert!(commands.try_recv().is_err());
    }

    #[test]
    fn selection_uses_rust_when_only_standard_capability_exists() {
        let selection = selection_from_snapshot(AudioCapabilitySnapshot::standard(), false);
        assert_eq!(selection.engine, AudioEngine::Rust);
        assert_eq!(selection.primary_capability, AudioCapability::Standard);
        assert!(!selection.high_res_mode);
    }

    #[test]
    fn selection_prefers_rust_when_high_res_internal_is_detected() {
        let selection = selection_from_snapshot(
            AudioCapabilitySnapshot {
                capabilities: vec![AudioCapability::HiResInternal],
                route_type: "internal".to_string(),
                route_label: Some("HiBy internal DAC".to_string()),
                max_sample_rate: Some(192_000),
            },
            false,
        );
        assert_eq!(selection.engine, AudioEngine::Rust);
        assert_eq!(selection.primary_capability, AudioCapability::HiResInternal);
        assert!(!selection.high_res_mode);
    }

    #[test]
    fn selection_prefers_rust_when_high_res_mode_is_enabled() {
        let selection = selection_from_snapshot(AudioCapabilitySnapshot::standard(), true);
        assert_eq!(selection.engine, AudioEngine::Rust);
        assert_eq!(selection.primary_capability, AudioCapability::Standard);
        assert!(selection.high_res_mode);
    }

    #[test]
    fn desired_payload_mode_requires_explicit_raw_dsd() {
        assert_eq!(
            desired_payload_mode(None),
            DsdOutputMode::PcmDecimation,
            "ordinary PCM must never request a raw DSD handle"
        );
        assert_eq!(
            desired_payload_mode(Some(DsdOutputMode::PcmDecimation)),
            DsdOutputMode::PcmDecimation
        );
        assert_eq!(
            desired_payload_mode(Some(DsdOutputMode::Native)),
            DsdOutputMode::Native
        );
        assert_eq!(
            desired_payload_mode(Some(DsdOutputMode::Dop)),
            DsdOutputMode::Dop
        );
    }
}
