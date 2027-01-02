//! Core audio engine with cpal output and lock-free architecture.
//!
//! The engine manages the audio output stream, handles commands from Dart,
//! and coordinates decoding, resampling, and crossfading.

use crate::dev_eprintln;

use crate::audio::commands::{AudioCommand, AudioEvent, PlaybackProgress, PlaybackState};
use crate::audio::convolver::Convolver;
use crate::audio::crossfader::Crossfader;
use crate::audio::crossfeed::{Crossfeed, CrossfeedLevel};
use crate::audio::decoder::{probe_http, DecoderThread};
use crate::audio::decoder_handle::{detect_file_type, DecoderHandle, FileType};
#[cfg(target_os = "android")]
use crate::audio::device::current_device_profile;
use crate::audio::dsd_engine::DsdDecoderThread;
use crate::audio::dynamics::DynamicsChain;
use crate::audio::equalizer::{EqBandSpec, EqParams, Equalizer};
use crate::audio::fx::SpatialFx;
#[cfg(target_os = "android")]
use crate::audio::managed_stream_lifecycle::{ManagedOutputStream, ManagedStreamLifecycle};
use crate::audio::pitch_shifter::PitchShifter;
use crate::audio::source::{
    AudioSource, PlaybackRange, SourceIdentity, SourceInfo, SourceProvider,
};
use crate::audio::strategy::OutputStrategy;
#[cfg(any(target_os = "android", test))]
use crate::audio::strategy::TrackInfo;
#[cfg(target_os = "android")]
use crate::audio::strategy::{select_strategy_excluded, DeviceCaps};
#[cfg(target_os = "android")]
use crate::audio::verifier::OutputVerification;
use crate::audio::visualizer::{VisualizerFrame, VisualizerTap};
use crate::audio::wavpack_thread::WavpackDecoderThread;
#[cfg(all(feature = "uac2", target_os = "android"))]
use crate::uac2::{
    android_direct_debug_state, android_direct_output_signature, android_direct_pcm_passthrough,
    android_direct_playback_format, android_direct_volume_only, create_android_usb_backend,
    validate_android_direct_request, DsdTransportMode,
};

#[cfg(not(target_os = "android"))]
use cpal::traits::{DeviceTrait, HostTrait, StreamTrait};
#[cfg(not(target_os = "android"))]
use cpal::{SampleRate, StreamConfig};
use crossbeam_channel::{bounded, Receiver, Sender};
#[cfg(target_os = "android")]
use oboe::{
    AudioApi, AudioDeviceDirection, AudioDeviceInfo, AudioDeviceType, AudioFormat,
    AudioOutputCallback, AudioOutputStream, AudioOutputStreamSafe, AudioStream, AudioStreamAsync,
    AudioStreamBase, AudioStreamSafe, ChannelCount, ContentType, DataCallbackResult, Output,
    PerformanceMode, SampleRateConversionQuality, SharingMode, Stereo, Usage,
};
use parking_lot::Mutex;
use serde::Serialize;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, AtomicU32, AtomicU64, AtomicU8, AtomicUsize, Ordering};
use std::sync::Arc;
use std::thread;

pub static XRUN_COUNT: AtomicU64 = AtomicU64::new(0);

/// Global 432 Hz tuning override. When enabled the engine leaves bit-perfect
/// passthrough and runs the DSP path at 432/440 speed. This is experimental
/// and intentionally breaks strict bit-perfect delivery.
pub static TUNING_432HZ_ENABLED: AtomicBool = AtomicBool::new(false);
const TUNING_432HZ_RATIO: f32 = 432.0 / 440.0;

/// Maximum linear volume slider value. Extended-volume boost (200 %) is
/// applied above 1.0; gain scales linearly to 2.0 (+6 dB) at the cap.
pub const MAX_VOLUME: f32 = 2.0;

/// User-facing preference for the Android low-level audio API that Oboe wraps.
/// `Auto` lets Oboe choose (AAudio then OpenSL ES); the explicit variants force
/// that API first, with `Unspecified` as a safety net so audio still plays if the
/// chosen API is unavailable (e.g. AAudio on API 26). Bluetooth always defers to
/// Oboe's default since exclusive mode is wrong for the mixer path.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AudioApiPreference {
    Auto,
    AAudio,
    OpenSLES,
}

impl AudioApiPreference {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Auto => "auto",
            Self::AAudio => "aaudio",
            Self::OpenSLES => "opensles",
        }
    }

    pub fn from_str(value: &str) -> Self {
        match value {
            "aaudio" => Self::AAudio,
            "opensles" => Self::OpenSLES,
            _ => Self::Auto,
        }
    }
}

#[derive(Debug, Clone, Serialize)]
pub struct AudioOutputRuntimeState {
    pub strategy: String,
    pub requested_sample_rate: u32,
    pub actual_sample_rate: u32,
    pub resampler_active: bool,
    pub passthrough_allowed: bool,
    pub verification_reason: Option<String>,
    pub direct_usb_active: bool,
    pub direct_usb_verified: bool,
    pub dsd_source_rate: Option<u32>,
    pub dsd_effective_mode: Option<String>,
    pub dsd_wire_rate: Option<u32>,
    pub dsd_transport: Option<String>,
    /// DSD preference active when this engine was configured. Emitted as a
    /// label (`pcm`, `dop`, `native`, `auto`), never as the delivered mode.
    pub dsd_requested_mode: Option<String>,
    /// Structured reason DSD delivery differs from the requested preference,
    /// e.g. `dop_verification_failed`, `dop_unavailable`, `native_unavailable`,
    /// or `multichannel_folddown`.
    pub dsd_fallback_reason: Option<String>,
    pub active_audio_api: Option<String>,
}

/// Pipeline mode: set once at engine creation time, never toggled at runtime.
///
/// Like USB direct, when the engine runs in Passthrough mode the audio
/// callback skips ALL DSP (EQ, dynamics, speed, crossfade). The only
/// processing applied is gain — which is a no-op when DAC hardware
/// volume is available.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
#[repr(u8)]
pub(crate) enum PipelineMode {
    Passthrough = 0,
    Dsp = 1,
    Dop = 2,
    /// Bypass DSP for volume-only Direct USB: the Direct USB writer applies
    /// master gain once, and output verification never treats this as bit-perfect.
    VolumeOnly = 3,
}

/// Payload format the DSD decoder pipeline must emit into the live engine.
///
/// This is the *encoding*, not a processing flag: a DAP-native engine runs
/// [`PipelineMode::Dop`] (raw bypass) while still consuming raw native-DSD
/// bytes. In-engine respawns (seek, next track, requeue) must therefore read
/// the payload format fixed when the engine was created instead of inferring
/// it from the pipeline mode — inferring DoP from [`PipelineMode::Dop`] spawns
/// a DoP decoder into a native stream, whose wire bytes are all zero.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
#[repr(u8)]
pub(crate) enum EngineDsdMode {
    Pcm = 0,
    Dop = 1,
    Native = 2,
}

impl From<crate::audio::dsd_engine::dsd::DsdOutputMode> for EngineDsdMode {
    fn from(mode: crate::audio::dsd_engine::dsd::DsdOutputMode) -> Self {
        use crate::audio::dsd_engine::dsd::DsdOutputMode;
        match mode {
            DsdOutputMode::Native | DsdOutputMode::Auto => EngineDsdMode::Native,
            DsdOutputMode::Dop => EngineDsdMode::Dop,
            DsdOutputMode::PcmDecimation => EngineDsdMode::Pcm,
        }
    }
}

/// Cumulative counters from the real-time PCM/DSP callback. Published through
/// atomics so diagnostics can inspect the live path without logging from (or
/// taking locks in) the audio callback.
#[allow(dead_code)] // fields are consumed by Android diagnostics and tests
#[derive(Debug, Clone, Copy, Default)]
pub(crate) struct PcmCallbackStats {
    pub source_lock_misses: u64,
    pub crossfader_lock_misses: u64,
    pub mix_buffer_lock_misses: u64,
    pub speed_lock_misses: u64,
    pub starved_samples: u64,
    pub skipped_pitch: u64,
    pub skipped_eq: u64,
    pub skipped_crossfeed: u64,
    pub skipped_fx: u64,
    pub skipped_convolver: u64,
    pub skipped_dynamics: u64,
    pub peak: f32,
    pub clipped_samples: u64,
    pub non_finite_samples: u64,
}

/// Managed Oboe stream configuration and xrun counters, sampled from the
/// control thread (never from the audio callback).
#[allow(dead_code)] // fields are consumed by Android diagnostics and tests
#[derive(Debug, Clone, Copy, Default)]
pub(crate) struct ManagedOutputStats {
    pub callback_count: u64,
    pub callback_frames_total: u64,
    pub callback_duration_us_max: u64,
    pub callback_overruns: u64,
    pub burst_frames_max: u32,
    pub burst_chunked_count: u64,
    pub xrun_count_supported: bool,
    pub xrun_count: Option<u32>,
    pub frames_per_burst: u32,
    pub buffer_size_frames: u32,
    pub buffer_capacity_frames: u32,
}

/// Audio callback data shared between engine and audio thread.
///
/// Progress and diagnostics use atomics. Mutable render state is protected by
/// non-blocking callback locks; control-side contention must be kept out of it.
pub struct AudioCallbackData {
    /// Volume level (0.0 to 1.0)
    volume: std::sync::atomic::AtomicU32, // Using AtomicU32 for f32 bit pattern
    /// Playback speed (0.5 to 2.0)
    playback_speed: std::sync::atomic::AtomicU32, // Using AtomicU32 for f32 bit pattern
    /// Pause state
    paused: AtomicBool,
    /// Direct USB drops queued samples whenever the command thread changes this.
    output_flush_generation: AtomicU64,
    /// Serialize direct USB rendering with commands that pause or replace a
    /// source. The USB writer doesn't take this lock and keeps the bus running.
    usb_render_gate: Mutex<()>,
    /// Pipeline mode (Passthrough or Dsp) — immutable after creation.
    /// Stored as AtomicU8 for lock-free reads from the audio callback.
    pipeline_mode: AtomicU8,
    /// Base pipeline mode saved before Dop override. Restored when DoP track ends.
    base_pipeline_mode: AtomicU8,
    /// Output channel count
    channels: usize,
    /// Crossfader state
    crossfader: Mutex<Crossfader>,
    /// Source provider (provides samples from current/next track)
    sources: Mutex<SourceProvider>,
    /// Pre-allocated mix buffer for crossfading
    mix_buffer_a: Mutex<Vec<f32>>,
    mix_buffer_b: Mutex<Vec<f32>>,
    /// Pre-allocated speed processing buffer
    speed_buffer: Mutex<Vec<f32>>,
    /// Fractional sample position for speed interpolation
    speed_frac_pos: Mutex<f64>,
    /// Live EQ filter state, mutated only on the render side.
    equalizer: Mutex<Equalizer>,
    /// Latest precomputed EQ update. A busy mailbox defers the update, not the
    /// active EQ processing. Coalescing avoids unbounded slider-update queues.
    pending_equalizer: Mutex<Option<EqParams>>,
    equalizer_update_pending: AtomicBool,
    /// Creative spatial/time FX.
    fx: Mutex<SpatialFx>,
    /// BS2B (Bauer stereophonic-to-binaural) crossfeed. Reduces headphone ear
    /// fatigue by blending a low-passed opposite-channel signal into each
    /// channel. Runs in Dsp mode like the other FX.
    crossfeed: Mutex<Crossfeed>,
    /// Impulse-response convolver (room reverb, crossfeed, cabinet/correction
    /// IRs). Loaded off-callback; runs only in Dsp mode like the other FX.
    convolver: Mutex<Convolver>,
    /// Lightweight compressor + limiter chain.
    dynamics: Mutex<DynamicsChain>,
    /// Pitch shifter (semitone offset, tempo preserved). Runs at the head of
    /// the DSP chain. try_lock in callback to avoid blocking.
    pitch_shifter: Mutex<PitchShifter>,
    /// Lock-free mirror of `pitch_shifter.semitones() != 0`. Forces the
    /// callback out of passthrough so shifting runs even on a verified
    /// bit-perfect output (same trick as crossfade_forces_dsp).
    pitch_shift_forces_dsp: AtomicBool,
    /// Lock-free mirror of an active EQ. Forces the callback out of
    /// passthrough so the biquads run even on a verified bit-perfect USB
    /// output (same trick as crossfade/pitch_shift_forces_dsp). Without
    /// this, EQ is silently dropped on bit-perfect pipelines.
    eq_forces_dsp: AtomicBool,
    /// Lock-free mirror of an active crossfeed. Forces the callback out of
    /// passthrough so the BS2B filters run even on a verified bit-perfect USB
    /// output (same trick as EQ).
    crossfeed_forces_dsp: AtomicBool,
    /// Lock-free mirrors of effects that are enabled but have no dedicated
    /// passthrough override. The callback uses these to avoid contending on
    /// inactive effect mutexes and to distinguish an active stage skipped by
    /// lock contention from an effect that is simply bypassed.
    fx_enabled: AtomicBool,
    convolver_enabled: AtomicBool,
    compressor_enabled: AtomicBool,
    limiter_enabled: AtomicBool,
    /// Effective ReplayGain for the current track (dB, f32 bits). New sources
    /// are stamped with this value at spawn; [AudioCommand::SetReplayGain]
    /// updates it live. ReplayGain != 0 dB needs the DSP path, so this also
    /// mirrors into [replaygain_forces_dsp].
    replaygain_db: AtomicU32,
    /// Lock-free mirror of a non-neutral ReplayGain. Forces the callback out
    /// of passthrough so per-source gain runs even on bit-perfect outputs.
    replaygain_forces_dsp: AtomicBool,
    /// Channel for sending finished tracks to command thread
    finished_tracks: Sender<FinishedTrack>,
    /// Experimental 432 Hz tuning override. When enabled the callback leaves
    /// passthrough and uses the DSP path at 432/440 speed.
    tuning_432hz_enabled: AtomicBool,
    /// Set when crossfade is enabled. Forces the callback out of passthrough so
    /// the DSP/crossfade mix path runs — even when the engine verified a
    /// bit-perfect output (e.g. MixerBitPerfect on a phone whose speaker
    /// natively supports the track rate). Without this, crossfade is silently
    /// skipped because is_passthrough() returns true.
    crossfade_forces_dsp: AtomicBool,
    /// Lock-free mirror of `crossfader.is_active()`. The command thread polls
    /// this instead of locking the crossfader so the real-time callback's
    /// `try_lock` never collides mid-fade (a collision drops the fade gains and
    /// emits the outgoing track at full volume = audible chopping).
    crossfade_active: AtomicBool,
    /// Lock-free mirror of `crossfader.is_enabled()`. Lets the command loop
    /// skip disabled-crossfade checks without taking the source/crossfader
    /// locks that the real-time callback needs.
    crossfade_configured: AtomicBool,
    /// Lock-free mirror of the configured crossfade duration in seconds. The
    /// command loop uses it with the published progress snapshot to avoid
    /// taking the realtime locks until the current track is near its end.
    crossfade_configured_secs_bits: AtomicU32,
    /// Repeat One guard. While set, the command loop clears any queued
    /// successor, refuses to install a new one, and auto-crossfade stays
    /// disabled. Replaying the current track must not preserve a successor
    /// queued before the loop mode changed.
    repeat_one: AtomicBool,
    /// Latches a reported [AudioEvent::NextTrackReady] for the queued
    /// successor. Starts `true` ("nothing to report"); queueing arms it, and
    /// the command loop reports only once the successor actually holds audio.
    /// Install time is not readiness: a successor whose decoder dies after
    /// install must not look ready to the Dart queue bookkeeping.
    next_ready_reported: AtomicBool,
    /// Set by the Oboe error callback when the output stream is disconnected
    /// (audio focus loss, phone call, route change). The command loop reopens
    /// the stream so playback resumes at the interrupted position instead of
    /// jumping to another time.
    stream_needs_restart: AtomicBool,
    /// Payload format of the DSD stream this engine was created for. Fixed
    /// for the lifetime of the engine (the format is burned into the stream),
    /// so respawned DSD decoders can match it. See [`EngineDsdMode`].
    engine_dsd_mode: AtomicU8,
    /// Native-DSD transport active: silence fills emit the SACD silence byte
    /// 0x69 (a 0.0 f32 packs to wire 0x00 = DC = pops).
    dsd_wire_silence: AtomicBool,
    /// DoP transport active: silence fills carry 0x05/0xFA marker framing
    /// (zero words desync the DAC's marker detector and click).
    dop_wire_silence: AtomicBool,
    /// Phase for the alternating 0x05/0xFA DoP silence marker.
    dop_marker_phase: AtomicBool,
    /// Source-carrier facts for honest bit-perfect claiming. Updated from the
    /// active source at each render. A resampled, remixed, or known >24-bit
    /// carrier cannot cross the f32 ring and unity USB quantizer exactly.
    source_present: AtomicBool,
    source_bit_depth: AtomicU32,
    source_resampled: AtomicBool,
    source_remixed: AtomicBool,
    /// Telemetry: DSD silence samples injected due to short ring reads.
    dsd_starved_samples: AtomicU64,
    /// Telemetry: callbacks silenced by `sources` lock contention.
    dsd_lock_misses: AtomicU64,
    /// Telemetry: PCM callbacks whose entire block was silenced because the
    /// source provider lock was busy. This is the DSP-path counterpart of
    /// `dsd_lock_misses`.
    pcm_source_lock_misses: AtomicU64,
    /// Telemetry: PCM callbacks that could not acquire crossfader state.
    pcm_crossfader_lock_misses: AtomicU64,
    /// Telemetry: PCM callbacks that could not acquire the crossfade mix or
    /// speed scratch buffers.
    pcm_mix_buffer_lock_misses: AtomicU64,
    pcm_speed_lock_misses: AtomicU64,
    /// Telemetry: samples zero-filled because a live PCM source ran short.
    pcm_starved_samples: AtomicU64,
    /// Telemetry: DSP blocks where an active effect was bypassed because its
    /// control lock was busy.
    dsp_skipped_pitch: AtomicU64,
    dsp_skipped_eq: AtomicU64,
    dsp_skipped_crossfeed: AtomicU64,
    dsp_skipped_fx: AtomicU64,
    dsp_skipped_convolver: AtomicU64,
    dsp_skipped_dynamics: AtomicU64,
    /// Telemetry: highest absolute output sample after the final volume stage
    /// (f32 bits), and the number of samples outside [-1, 1] or non-finite.
    output_peak_bits: AtomicU32,
    output_clipped_samples: AtomicU64,
    output_nonfinite_samples: AtomicU64,
    /// Telemetry sampled from the managed Oboe stream control path.
    managed_callback_count: AtomicU64,
    managed_callback_frames_total: AtomicU64,
    managed_callback_duration_us_max: AtomicU64,
    managed_callback_overruns: AtomicU64,
    managed_xrun_count_supported: AtomicBool,
    managed_xrun_count_available: AtomicBool,
    managed_xrun_count: AtomicU32,
    managed_frames_per_burst: AtomicU32,
    managed_buffer_size_frames: AtomicU32,
    managed_buffer_capacity_frames: AtomicU32,
    /// Lock-free playback progress snapshot. `progress_seq` is a seqlock
    /// generation: odd while the callback publishes, even when stable.
    progress_seq: AtomicU64,
    progress_position_secs_bits: AtomicU64,
    progress_duration_secs_bits: AtomicU64,
    progress_buffer_level_bits: AtomicU32,
    progress_has_source: AtomicBool,
    /// Latches the first persistent-silence report (zero channels, undersized
    /// mix buffers) so the RT callback emits a single "output lost" event
    /// instead of spamming the channel every callback.
    output_loss_reported: AtomicBool,
    /// Telemetry: largest device-provided output burst seen, in frames.
    oboe_burst_frames_max: AtomicU32,
    /// Telemetry: bursts that exceeded the scratch capacity and had to be
    /// rendered in multiple bounded chunks.
    oboe_burst_chunked_count: AtomicU64,
    /// Largest frame count the internal DSP mix buffers can process in a single
    /// callback chunk. Chunked rendering never exceeds this, so the crossfade
    /// and speed scratch buffers stay in range even when a Bluetooth mixer
    /// hands out huge bursts.
    dsp_burst_frames_cap: AtomicUsize,
    /// Read-only PCM tap for the live visualizer. Inactive until Dart asks for
    /// bars, so it costs one relaxed atomic load per callback otherwise.
    visualizer: VisualizerTap,
}

/// Scratch-buffer samples for the DSP path. PCM keeps the historical
/// one-second/0.1-second sizing; raw DSD/DoP wire modes bypass the mix and
/// speed buffers, so they only need the callback floor.
fn scratch_buffer_size(sample_rate: u32, channels: usize, dsd_mode: EngineDsdMode) -> usize {
    let channels = channels.max(1);
    if dsd_mode == EngineDsdMode::Pcm {
        (sample_rate as usize * channels).max(8192 * channels)
    } else {
        8192 * channels
    }
}

impl AudioCallbackData {
    pub(crate) fn new(
        sample_rate: u32,
        channels: usize,
        finished_tracks: Sender<FinishedTrack>,
        pipeline_mode: PipelineMode,
        engine_dsd_mode: EngineDsdMode,
    ) -> Self {
        // Pre-allocate mix buffers for 1 second of audio — large enough
        // for any platform's output callback (cpal can deliver up to 8k
        // frames; Oboe typically ~1k). The floor keeps a bogus sample rate
        // from collapsing the scratch buffers to callback-hostile sizes.
        // Raw DSD/DoP pipelines bypass these buffers entirely, so a one-second
        // allocation at a multi-MHz wire rate would reserve hundreds of MiB
        // for nothing. Keep only the callback floor for wire modes.
        let buffer_size = scratch_buffer_size(sample_rate, channels, engine_dsd_mode);
        // Speed buffer needs to be larger to handle 2x speed (need 2x input for 1x output)
        let speed_buffer_size = buffer_size * 3;

        let tuning_enabled = TUNING_432HZ_ENABLED.load(Ordering::Relaxed);
        let initial_speed = if tuning_enabled {
            TUNING_432HZ_RATIO
        } else {
            1.0f32
        };

        Self {
            volume: std::sync::atomic::AtomicU32::new(1.0f32.to_bits()),
            playback_speed: std::sync::atomic::AtomicU32::new(initial_speed.to_bits()),
            paused: AtomicBool::new(false),
            output_flush_generation: AtomicU64::new(0),
            usb_render_gate: Mutex::new(()),
            pipeline_mode: AtomicU8::new(pipeline_mode as u8),
            base_pipeline_mode: AtomicU8::new(pipeline_mode as u8),
            channels,
            crossfader: Mutex::new(Crossfader::disabled(sample_rate)),
            sources: Mutex::new(SourceProvider::new(sample_rate, channels)),
            mix_buffer_a: Mutex::new(vec![0.0; buffer_size]),
            mix_buffer_b: Mutex::new(vec![0.0; buffer_size]),
            speed_buffer: Mutex::new(vec![0.0; speed_buffer_size]),
            speed_frac_pos: Mutex::new(0.0),
            equalizer: Mutex::new(Equalizer::new()),
            pending_equalizer: Mutex::new(None),
            equalizer_update_pending: AtomicBool::new(false),
            fx: Mutex::new(SpatialFx::new(sample_rate)),
            crossfeed: Mutex::new(Crossfeed::new(sample_rate)),
            convolver: Mutex::new(Convolver::new(sample_rate)),
            dynamics: Mutex::new(DynamicsChain::new(sample_rate)),
            pitch_shifter: Mutex::new(PitchShifter::new(sample_rate, channels)),
            pitch_shift_forces_dsp: AtomicBool::new(false),
            eq_forces_dsp: AtomicBool::new(false),
            crossfeed_forces_dsp: AtomicBool::new(false),
            fx_enabled: AtomicBool::new(false),
            convolver_enabled: AtomicBool::new(false),
            compressor_enabled: AtomicBool::new(false),
            limiter_enabled: AtomicBool::new(false),
            replaygain_db: AtomicU32::new(0.0f32.to_bits()),
            replaygain_forces_dsp: AtomicBool::new(false),
            finished_tracks,
            tuning_432hz_enabled: AtomicBool::new(tuning_enabled),
            crossfade_forces_dsp: AtomicBool::new(false),
            crossfade_active: AtomicBool::new(false),
            crossfade_configured: AtomicBool::new(false),
            crossfade_configured_secs_bits: AtomicU32::new(0.0f32.to_bits()),
            repeat_one: AtomicBool::new(false),
            next_ready_reported: AtomicBool::new(true),
            stream_needs_restart: AtomicBool::new(false),
            engine_dsd_mode: AtomicU8::new(engine_dsd_mode as u8),
            dsd_wire_silence: AtomicBool::new(false),
            dop_wire_silence: AtomicBool::new(false),
            dop_marker_phase: AtomicBool::new(false),
            source_present: AtomicBool::new(false),
            source_bit_depth: AtomicU32::new(0),
            source_resampled: AtomicBool::new(false),
            source_remixed: AtomicBool::new(false),
            dsd_starved_samples: AtomicU64::new(0),
            dsd_lock_misses: AtomicU64::new(0),
            pcm_source_lock_misses: AtomicU64::new(0),
            pcm_crossfader_lock_misses: AtomicU64::new(0),
            pcm_mix_buffer_lock_misses: AtomicU64::new(0),
            pcm_speed_lock_misses: AtomicU64::new(0),
            pcm_starved_samples: AtomicU64::new(0),
            dsp_skipped_pitch: AtomicU64::new(0),
            dsp_skipped_eq: AtomicU64::new(0),
            dsp_skipped_crossfeed: AtomicU64::new(0),
            dsp_skipped_fx: AtomicU64::new(0),
            dsp_skipped_convolver: AtomicU64::new(0),
            dsp_skipped_dynamics: AtomicU64::new(0),
            output_peak_bits: AtomicU32::new(0.0f32.to_bits()),
            output_clipped_samples: AtomicU64::new(0),
            output_nonfinite_samples: AtomicU64::new(0),
            managed_callback_count: AtomicU64::new(0),
            managed_callback_frames_total: AtomicU64::new(0),
            managed_callback_duration_us_max: AtomicU64::new(0),
            managed_callback_overruns: AtomicU64::new(0),
            managed_xrun_count_supported: AtomicBool::new(false),
            managed_xrun_count_available: AtomicBool::new(false),
            managed_xrun_count: AtomicU32::new(0),
            managed_frames_per_burst: AtomicU32::new(0),
            managed_buffer_size_frames: AtomicU32::new(0),
            managed_buffer_capacity_frames: AtomicU32::new(0),
            progress_seq: AtomicU64::new(0),
            progress_position_secs_bits: AtomicU64::new(0.0f64.to_bits()),
            progress_duration_secs_bits: AtomicU64::new(0.0f64.to_bits()),
            progress_buffer_level_bits: AtomicU32::new(0.0f32.to_bits()),
            progress_has_source: AtomicBool::new(false),
            output_loss_reported: AtomicBool::new(false),
            oboe_burst_frames_max: AtomicU32::new(0),
            oboe_burst_chunked_count: AtomicU64::new(0),
            dsp_burst_frames_cap: AtomicUsize::new((buffer_size / channels.max(1)).max(1)),
            visualizer: VisualizerTap::new(sample_rate, channels),
        }
    }

    /// Payload format the live engine consumes: native DSD bytes, DoP
    /// carrier words, or the PCM-decimation fallback.
    #[inline]
    pub(crate) fn engine_dsd_mode(&self) -> EngineDsdMode {
        match self.engine_dsd_mode.load(Ordering::Relaxed) {
            1 => EngineDsdMode::Dop,
            2 => EngineDsdMode::Native,
            _ => EngineDsdMode::Pcm,
        }
    }

    /// Feed final PCM to the visualizer tap. Native DSD and DoP carry raw DSD
    /// bytes/words rather than PCM, so they are never tapped.
    #[inline]
    pub(crate) fn capture_visualizer(&self, output: &[f32]) {
        if self.engine_dsd_mode() == EngineDsdMode::Pcm {
            self.visualizer.push(output, self.channels);
        }
    }

    pub(crate) fn visualizer_frame(&self) -> Option<VisualizerFrame> {
        self.visualizer.frame()
    }

    pub(crate) fn set_visualizer_active(&self, active: bool) {
        self.visualizer.set_active(active);
    }

    /// Managed by the DSD native backend around its render thread (see
    /// [Self::fill_silence]).
    #[inline]
    pub(crate) fn set_dsd_wire_silence(&self, enabled: bool) {
        self.dsd_wire_silence.store(enabled, Ordering::Relaxed);
    }

    /// Managed around DoP render loops (see [Self::fill_silence]).
    #[inline]
    pub(crate) fn set_dop_wire_silence(&self, enabled: bool) {
        self.dop_wire_silence.store(enabled, Ordering::Relaxed);
    }

    /// Transport-appropriate silence: DSD wire gets byte 0x69 (0.0 packs to
    /// DC and pops), DoP wire gets marker-framed words, PCM gets 0.0.
    #[inline]
    pub(crate) fn fill_silence(&self, output: &mut [f32]) {
        if self.dsd_wire_silence.load(Ordering::Relaxed) {
            output.fill(f32::from_bits(0x69));
        } else if self.dop_wire_silence.load(Ordering::Relaxed) {
            let mut marker_is_fa = self.dop_marker_phase.load(Ordering::Relaxed);
            output.fill(f32::from_bits(0x00696900));
            crate::audio::dsd_engine::dsd::dop::frame_dop_f32(
                output,
                self.channels,
                &mut marker_is_fa,
            );
            self.dop_marker_phase.store(marker_is_fa, Ordering::Relaxed);
        } else {
            output.fill(0.0);
        }
    }

    /// try_lock for `sources` that yield-retries briefly — a plain miss in
    /// the RT callback would silence a whole DSD chunk = audible pop.
    pub(crate) fn lock_sources_rt(&self) -> Option<parking_lot::MutexGuard<'_, SourceProvider>> {
        for attempt in 0..64 {
            if let Some(guard) = self.sources.try_lock() {
                return Some(guard);
            }
            if attempt < 63 {
                std::thread::yield_now();
            }
        }
        None
    }

    /// Report a persistent silence condition on the shared event channel.
    /// Latches after the first hit: respawning the engine resets the latch,
    /// and `player_service.dart` reacts to the "audio engine output lost"
    /// marker with revive / fallback. RT-safe after the first report
    /// (only an atomic swap; the initial `format!` happens once).
    #[inline]
    fn report_output_lost(&self, event_tx: &Sender<AudioEvent>, detail: &str) {
        if self.output_loss_reported.swap(true, Ordering::Relaxed) {
            return;
        }
        let message = audio_output_lost_message(detail);
        log::error!("{}", message);
        let _ = event_tx.try_send(AudioEvent::Error { message });
    }

    /// (starved samples, lock misses) telemetry snapshot for the DSD render
    /// loop's warn-on-change logging.
    #[allow(dead_code)] // consumed by the Android-only SAS render loop
    pub(crate) fn dsd_starve_stats(&self) -> (u64, u64) {
        (
            self.dsd_starved_samples.load(Ordering::Relaxed),
            self.dsd_lock_misses.load(Ordering::Relaxed),
        )
    }

    /// Publish the current source's UI progress through the lock-free snapshot.
    /// Callers must hold the `sources` lock so the source cannot be replaced
    /// between selection and publication.
    pub(crate) fn publish_progress_snapshot(&self, sources: &SourceProvider) {
        let source = progress_source(self.crossfade_active.load(Ordering::Relaxed), sources);

        self.progress_seq.fetch_add(1, Ordering::Relaxed);
        // Publish the odd generation before any payload stores. The reader's
        // acquire fence before rechecking the generation pairs with this fence.
        std::sync::atomic::fence(Ordering::Release);
        match source {
            Some(source) => {
                self.progress_position_secs_bits
                    .store(source.position_secs().to_bits(), Ordering::Relaxed);
                self.progress_duration_secs_bits
                    .store(source.info.duration_secs.to_bits(), Ordering::Relaxed);
                self.progress_buffer_level_bits
                    .store(source.buffer_level().to_bits(), Ordering::Relaxed);
                self.progress_has_source.store(true, Ordering::Relaxed);
            }
            None => {
                self.progress_position_secs_bits
                    .store(0.0f64.to_bits(), Ordering::Relaxed);
                self.progress_duration_secs_bits
                    .store(0.0f64.to_bits(), Ordering::Relaxed);
                self.progress_buffer_level_bits
                    .store(0.0f32.to_bits(), Ordering::Relaxed);
                self.progress_has_source.store(false, Ordering::Relaxed);
            }
        }
        self.progress_seq.fetch_add(1, Ordering::Release);
    }

    /// Clear the progress snapshot when playback is explicitly stopped or the
    /// engine is shutting down. Callers must hold the `sources` lock so this
    /// cannot interleave with a callback publishing a newer snapshot.
    pub(crate) fn clear_progress_snapshot(&self) {
        self.progress_seq.fetch_add(1, Ordering::Relaxed);
        std::sync::atomic::fence(Ordering::Release);
        self.progress_position_secs_bits
            .store(0.0f64.to_bits(), Ordering::Relaxed);
        self.progress_duration_secs_bits
            .store(0.0f64.to_bits(), Ordering::Relaxed);
        self.progress_buffer_level_bits
            .store(0.0f32.to_bits(), Ordering::Relaxed);
        self.progress_has_source.store(false, Ordering::Relaxed);
        self.progress_seq.fetch_add(1, Ordering::Release);
    }

    /// Read the lock-free progress snapshot. Never takes the sources lock.
    pub(crate) fn progress_snapshot(&self) -> Option<PlaybackProgress> {
        for _ in 0..4 {
            let seq_before = self.progress_seq.load(Ordering::Acquire);
            if seq_before & 1 != 0 {
                continue;
            }
            let has_source = self.progress_has_source.load(Ordering::Relaxed);
            let position_bits = self.progress_position_secs_bits.load(Ordering::Relaxed);
            let duration_bits = self.progress_duration_secs_bits.load(Ordering::Relaxed);
            let buffer_level_bits = self.progress_buffer_level_bits.load(Ordering::Relaxed);
            std::sync::atomic::fence(Ordering::Acquire);
            let seq_after = self.progress_seq.load(Ordering::Relaxed);
            if seq_before != seq_after {
                continue;
            }
            if !has_source {
                return None;
            }
            return Some(PlaybackProgress {
                position_secs: f64::from_bits(position_bits),
                duration_secs: Some(f64::from_bits(duration_bits)),
                buffer_level: f32::from_bits(buffer_level_bits),
            });
        }
        None
    }

    /// Lock-free source-presence mirror maintained by the callback's progress
    /// publication. The managed-output supervisor uses this instead of taking
    /// the realtime sources lock from the control thread.
    pub(crate) fn has_playback_source(&self) -> bool {
        self.progress_has_source.load(Ordering::Relaxed)
    }

    /// Cumulative PCM/DSP callback path counters.
    pub(crate) fn pcm_callback_stats(&self) -> PcmCallbackStats {
        PcmCallbackStats {
            source_lock_misses: self.pcm_source_lock_misses.load(Ordering::Relaxed),
            crossfader_lock_misses: self.pcm_crossfader_lock_misses.load(Ordering::Relaxed),
            mix_buffer_lock_misses: self.pcm_mix_buffer_lock_misses.load(Ordering::Relaxed),
            speed_lock_misses: self.pcm_speed_lock_misses.load(Ordering::Relaxed),
            starved_samples: self.pcm_starved_samples.load(Ordering::Relaxed),
            skipped_pitch: self.dsp_skipped_pitch.load(Ordering::Relaxed),
            skipped_eq: self.dsp_skipped_eq.load(Ordering::Relaxed),
            skipped_crossfeed: self.dsp_skipped_crossfeed.load(Ordering::Relaxed),
            skipped_fx: self.dsp_skipped_fx.load(Ordering::Relaxed),
            skipped_convolver: self.dsp_skipped_convolver.load(Ordering::Relaxed),
            skipped_dynamics: self.dsp_skipped_dynamics.load(Ordering::Relaxed),
            peak: f32::from_bits(self.output_peak_bits.load(Ordering::Relaxed)),
            clipped_samples: self.output_clipped_samples.load(Ordering::Relaxed),
            non_finite_samples: self.output_nonfinite_samples.load(Ordering::Relaxed),
        }
    }

    /// Publish the active source's carrier facts for the direct-USB verifier.
    /// Called from the render callback, so reads are plain relaxed stores.
    #[inline]
    pub(crate) fn note_source_carrier(&self, source: Option<&AudioSource>) {
        match source {
            Some(source) => {
                self.source_present.store(true, Ordering::Relaxed);
                self.source_bit_depth
                    .store(source.info.bits_per_sample.unwrap_or(0), Ordering::Relaxed);
                self.source_resampled
                    .store(source.info.resampled, Ordering::Relaxed);
                self.source_remixed
                    .store(source.info.remixed, Ordering::Relaxed);
            }
            None => {
                self.source_present.store(false, Ordering::Relaxed);
                self.source_bit_depth.store(0, Ordering::Relaxed);
                self.source_resampled.store(false, Ordering::Relaxed);
                self.source_remixed.store(false, Ordering::Relaxed);
            }
        }
    }

    /// Whether the current source can be claimed exact through the f32 ring.
    /// Unknown bit depth keeps legacy behavior; known 32-bit is withheld.
    #[inline]
    pub(crate) fn source_carrier_exact(&self) -> bool {
        let bit_depth = self.source_bit_depth.load(Ordering::Relaxed);
        self.source_present.load(Ordering::Relaxed)
            && !self.source_resampled.load(Ordering::Relaxed)
            && !self.source_remixed.load(Ordering::Relaxed)
            && (bit_depth == 0 || bit_depth <= 24)
    }

    #[inline]
    pub(crate) fn source_bit_depth(&self) -> Option<u32> {
        match self.source_bit_depth.load(Ordering::Relaxed) {
            0 => None,
            bits => Some(bits),
        }
    }

    #[inline]
    pub(crate) fn source_resampled(&self) -> bool {
        self.source_resampled.load(Ordering::Relaxed)
    }

    #[inline]
    pub(crate) fn source_remixed(&self) -> bool {
        self.source_remixed.load(Ordering::Relaxed)
    }

    /// Record the output peak and clipping/non-finite sample counts after the
    /// final volume stage. RT-safe: only positive-float bit comparisons and
    /// atomic updates.
    #[inline]
    pub(crate) fn note_output_peak(&self, peak: f32, clipped: u64, non_finite: u64) {
        if peak > 0.0 {
            self.output_peak_bits
                .fetch_max(peak.to_bits(), Ordering::Relaxed);
        }
        if clipped > 0 {
            self.output_clipped_samples
                .fetch_add(clipped, Ordering::Relaxed);
        }
        if non_finite > 0 {
            self.output_nonfinite_samples
                .fetch_add(non_finite, Ordering::Relaxed);
        }
    }

    /// Telemetry: execution time for one whole device burst (including bounded
    /// rendering and output conversion). An overrun is not an OS xrun count.
    #[inline]
    pub(crate) fn note_managed_callback(
        &self,
        frames: usize,
        elapsed: std::time::Duration,
        sample_rate: u32,
    ) {
        self.managed_callback_count.fetch_add(1, Ordering::Relaxed);
        self.managed_callback_frames_total
            .fetch_add(frames as u64, Ordering::Relaxed);
        self.managed_callback_duration_us_max.fetch_max(
            elapsed.as_micros().min(u64::MAX as u128) as u64,
            Ordering::Relaxed,
        );
        if sample_rate > 0
            && frames > 0
            && elapsed.as_nanos() > frames as u128 * 1_000_000_000 / sample_rate as u128
        {
            self.managed_callback_overruns
                .fetch_add(1, Ordering::Relaxed);
        }
    }

    /// Publish managed-stream configuration and xrun counters sampled from the
    /// control thread. An unavailable reading must not look like zero underruns
    /// or a stale reading from a previously opened stream.
    #[allow(clippy::too_many_arguments)]
    pub(crate) fn note_managed_telemetry(
        &self,
        xrun_supported: bool,
        xrun_count: Option<u32>,
        frames_per_burst: u32,
        buffer_size_frames: u32,
        buffer_capacity_frames: u32,
    ) {
        self.managed_xrun_count_supported
            .store(xrun_supported, Ordering::Relaxed);
        if let Some(count) = xrun_count {
            self.managed_xrun_count.store(count, Ordering::Relaxed);
        }
        self.managed_xrun_count_available
            .store(xrun_supported && xrun_count.is_some(), Ordering::Relaxed);
        self.managed_frames_per_burst
            .store(frames_per_burst, Ordering::Relaxed);
        self.managed_buffer_size_frames
            .store(buffer_size_frames, Ordering::Relaxed);
        self.managed_buffer_capacity_frames
            .store(buffer_capacity_frames, Ordering::Relaxed);
    }

    /// Snapshot of managed-stream and burst telemetry.
    pub(crate) fn managed_output_stats(&self) -> ManagedOutputStats {
        ManagedOutputStats {
            callback_count: self.managed_callback_count.load(Ordering::Relaxed),
            callback_frames_total: self.managed_callback_frames_total.load(Ordering::Relaxed),
            callback_duration_us_max: self
                .managed_callback_duration_us_max
                .load(Ordering::Relaxed),
            callback_overruns: self.managed_callback_overruns.load(Ordering::Relaxed),
            burst_frames_max: self.oboe_burst_frames_max.load(Ordering::Relaxed),
            burst_chunked_count: self.oboe_burst_chunked_count.load(Ordering::Relaxed),
            xrun_count_supported: self.managed_xrun_count_supported.load(Ordering::Relaxed),
            xrun_count: self
                .managed_xrun_count_available
                .load(Ordering::Relaxed)
                .then(|| self.managed_xrun_count.load(Ordering::Relaxed)),
            frames_per_burst: self.managed_frames_per_burst.load(Ordering::Relaxed),
            buffer_size_frames: self.managed_buffer_size_frames.load(Ordering::Relaxed),
            buffer_capacity_frames: self.managed_buffer_capacity_frames.load(Ordering::Relaxed),
        }
    }

    /// Telemetry: record a managed-output device burst and the number of
    /// bounded chunks it was rendered in (see `render_managed_burst`).
    #[allow(dead_code)] // consumed by the Android-only managed output callbacks
    pub(crate) fn note_oboe_burst(&self, frames: usize, chunks: usize) {
        self.oboe_burst_frames_max
            .fetch_max(frames as u32, Ordering::Relaxed);
        if chunks > 1 {
            self.oboe_burst_chunked_count
                .fetch_add(1, Ordering::Relaxed);
        }
    }

    /// Telemetry: (largest device burst in frames, bursts that needed chunking).
    #[allow(dead_code)] // consumed by the Android diagnostics JSON
    pub(crate) fn oboe_burst_stats(&self) -> (u32, u64) {
        (
            self.oboe_burst_frames_max.load(Ordering::Relaxed),
            self.oboe_burst_chunked_count.load(Ordering::Relaxed),
        )
    }

    /// Frames the DSP mix buffers can process per callback chunk.
    #[allow(dead_code)] // consumed by the Android-only managed output callbacks
    pub(crate) fn dsp_burst_frames_cap(&self) -> usize {
        self.dsp_burst_frames_cap.load(Ordering::Relaxed)
    }

    /// Publish already prepared coefficients without touching the live EQ.
    /// Replacing an unconsumed update is intentional: the latest slider value wins.
    fn queue_equalizer_params(&self, params: EqParams) {
        let mut pending = self.pending_equalizer.lock();
        *pending = Some(params);
        self.equalizer_update_pending.store(true, Ordering::Release);
    }

    /// Apply the latest EQ settings at a render block boundary. If the producer
    /// is publishing, leave the old settings active and retry next block. Neither
    /// a mailbox collision nor coefficient computation can bypass an active EQ.
    fn apply_pending_equalizer(&self) {
        if !self.equalizer_update_pending.load(Ordering::Acquire) {
            return;
        }
        let Some(mut pending) = self.pending_equalizer.try_lock() else {
            return;
        };
        let Some(mut eq) = self.equalizer.try_lock() else {
            return;
        };
        if let Some(params) = pending.take() {
            eq.apply_params(params);
            self.eq_forces_dsp.store(
                params.enabled
                    && (params.active_bands > 0
                        || (params.preamp_linear - 1.0).abs() > f32::EPSILON),
                Ordering::Relaxed,
            );
        }
        self.equalizer_update_pending
            .store(false, Ordering::Release);
    }

    #[inline]
    pub fn channels(&self) -> usize {
        self.channels
    }

    #[inline]
    pub fn get_volume(&self) -> f32 {
        f32::from_bits(self.volume.load(Ordering::Relaxed))
    }

    /// Perceptual gain from linear slider value (0-1).
    /// Maps to ≈[-60 dB, 0 dB] so 50 % slider sounds like half loudness.
    #[inline]
    pub fn get_gain(&self) -> f32 {
        volume_to_gain(self.get_volume())
    }

    #[inline]
    pub fn set_volume(&self, volume: f32) {
        debug_assert!(
            (0.0..=MAX_VOLUME).contains(&volume) || volume.is_nan(),
            "Volume out of range: {volume}"
        );
        self.volume.store(volume.to_bits(), Ordering::Relaxed);
    }

    #[inline]
    pub fn get_playback_speed(&self) -> f32 {
        f32::from_bits(self.playback_speed.load(Ordering::Relaxed))
    }

    #[inline]
    pub fn set_playback_speed(&self, speed: f32) {
        self.playback_speed
            .store(speed.clamp(0.5, 2.0).to_bits(), Ordering::Relaxed);
    }

    /// Effective ReplayGain (dB) applied to sources spawned afterwards.
    #[inline]
    pub fn get_replaygain_db(&self) -> f32 {
        f32::from_bits(self.replaygain_db.load(Ordering::Relaxed))
    }

    #[inline]
    pub fn set_replaygain_db(&self, gain_db: f32) {
        self.replaygain_db
            .store(gain_db.to_bits(), Ordering::Relaxed);
        self.replaygain_forces_dsp
            .store(gain_db != 0.0, Ordering::Relaxed);
    }

    /// Toggle experimental 432 Hz tuning. This switches the effective pipeline
    /// out of passthrough and pins playback speed to 432/440.
    #[inline]
    pub fn set_432hz_tuning_enabled(&self, enabled: bool) {
        self.tuning_432hz_enabled.store(enabled, Ordering::Relaxed);
        let speed = if enabled { TUNING_432HZ_RATIO } else { 1.0f32 };
        self.playback_speed
            .store(speed.to_bits(), Ordering::Relaxed);
        *self.speed_frac_pos.lock() = 0.0;
        // The crossfade mix bypasses speed resampling, so an in-progress fade
        // would emit audio at the wrong pitch under the pinned 432/440 speed.
        if enabled {
            self.crossfader.lock().reset();
            self.crossfade_active.store(false, Ordering::Relaxed);
        }
    }

    #[inline]
    pub fn is_paused(&self) -> bool {
        self.paused.load(Ordering::Acquire)
    }

    #[inline]
    pub fn set_paused(&self, paused: bool) {
        self.paused.store(paused, Ordering::Release);
    }

    /// Called under `usb_render_gate` before replacing the source, so the USB
    /// writer drops old audio while the renderer waits for the replacement.
    fn request_output_flush(&self) {
        self.output_flush_generation.fetch_add(1, Ordering::Release);
    }

    fn flush_held_usb_audio(&self) -> Option<parking_lot::MutexGuard<'_, ()>> {
        self.is_paused().then(|| {
            let guard = self.usb_render_gate.lock();
            self.request_output_flush();
            guard
        })
    }

    #[inline]
    pub(crate) fn output_flush_generation(&self) -> u64 {
        self.output_flush_generation.load(Ordering::Acquire)
    }

    /// Render without applying master gain: queued PCM gets the current gain
    /// when it is sent to USB. Never wait for a command on the render thread.
    #[cfg(any(all(feature = "uac2", target_os = "android"), test))]
    pub(crate) fn render_for_direct_usb(
        &self,
        output: &mut [f32],
        event_tx: &Sender<AudioEvent>,
        generation: u64,
        wait_for_decoder: bool,
    ) -> bool {
        let Some(_guard) = self.usb_render_gate.try_lock() else {
            return false;
        };
        if self.is_paused() || self.output_flush_generation() != generation {
            return false;
        }
        if wait_for_decoder {
            let speed = self.get_playback_speed();
            let channels = self.channels();
            let min_samples = if channels > 0
                && !self.is_dop()
                && !self.is_passthrough()
                && !self.crossfade_active.load(Ordering::Relaxed)
                && (speed - 1.0).abs() >= 0.001
            {
                speed_input_samples(output.len() / channels, channels, speed)
            } else {
                output.len()
            };
            let decoder_ready = self.sources.try_lock().is_some_and(|sources| {
                sources.current().is_some_and(|source| {
                    source.has_buffered_samples_or_decoder_finished(min_samples)
                })
            });
            if !decoder_ready {
                return false;
            }
        }
        audio_callback_unpaused(output, self, event_tx, true);
        true
    }

    #[inline]
    pub fn set_repeat_one(&self, enabled: bool) {
        self.repeat_one.store(enabled, Ordering::Relaxed);
    }

    #[inline]
    pub fn is_repeat_one(&self) -> bool {
        self.repeat_one.load(Ordering::Relaxed)
    }

    /// Mark the Oboe output stream as disconnected so the command loop reopens
    /// it and resumes playback at the interrupted position.
    #[inline]
    pub fn request_stream_restart(&self) {
        self.stream_needs_restart.store(true, Ordering::Release);
    }

    #[inline]
    pub fn stream_restart_requested(&self) -> bool {
        self.stream_needs_restart.load(Ordering::Acquire)
    }

    #[inline]
    pub fn clear_stream_restart_request(&self) {
        self.stream_needs_restart.store(false, Ordering::Release);
    }

    #[inline]
    pub fn is_passthrough(&self) -> bool {
        let mode = self.pipeline_mode.load(Ordering::Relaxed);
        let tuning = self.tuning_432hz_enabled.load(Ordering::Relaxed);
        let crossfade = self.crossfade_forces_dsp.load(Ordering::Relaxed);
        let pitch = self.pitch_shift_forces_dsp.load(Ordering::Relaxed);
        let eq = self.eq_forces_dsp.load(Ordering::Relaxed);
        let crossfeed = self.crossfeed_forces_dsp.load(Ordering::Relaxed);
        let replaygain = self.replaygain_forces_dsp.load(Ordering::Relaxed);
        mode == PipelineMode::Passthrough as u8
            && !tuning
            && !crossfade
            && !pitch
            && !eq
            && !crossfeed
            && !replaygain
    }

    /// Whether crossfade may run. Crossfade requires the DSP path (not
    /// passthrough) AND must be suppressed under 432 Hz tuning, because the
    /// crossfade mix branch bypasses the speed resampler and would emit audio
    /// at the wrong pitch while the engine is pinned to 432/440.
    #[inline]
    pub fn is_crossfade_allowed(&self) -> bool {
        !self.is_passthrough() && !self.tuning_432hz_enabled.load(Ordering::Relaxed)
    }

    #[inline]
    pub fn is_dop(&self) -> bool {
        self.pipeline_mode.load(Ordering::Relaxed) == PipelineMode::Dop as u8
    }

    #[inline]
    pub fn is_volume_only(&self) -> bool {
        self.pipeline_mode.load(Ordering::Relaxed) == PipelineMode::VolumeOnly as u8
    }

    #[inline]
    pub(crate) fn tuning_432hz_active(&self) -> bool {
        self.tuning_432hz_enabled.load(Ordering::Relaxed)
    }

    #[inline]
    pub(crate) fn replaygain_forces_dsp(&self) -> bool {
        self.replaygain_forces_dsp.load(Ordering::Relaxed)
    }

    #[inline]
    pub(crate) fn pitch_shift_forces_dsp(&self) -> bool {
        self.pitch_shift_forces_dsp.load(Ordering::Relaxed)
    }

    #[inline]
    pub(crate) fn eq_forces_dsp(&self) -> bool {
        self.eq_forces_dsp.load(Ordering::Relaxed)
    }

    #[inline]
    pub(crate) fn crossfeed_forces_dsp(&self) -> bool {
        self.crossfeed_forces_dsp.load(Ordering::Relaxed)
    }

    #[inline]
    pub(crate) fn crossfade_forces_dsp(&self) -> bool {
        self.crossfade_forces_dsp.load(Ordering::Relaxed)
    }

    #[inline]
    pub(crate) fn set_pipeline_mode(&self, mode: PipelineMode) {
        self.pipeline_mode.store(mode as u8, Ordering::Relaxed);
    }

    fn set_base_pipeline_mode(&self, mode: PipelineMode) {
        self.base_pipeline_mode.store(mode as u8, Ordering::Relaxed);
        if !self.is_dop() {
            self.set_pipeline_mode(mode);
        }
    }

    fn set_dop_override(&self, active: bool) {
        if active {
            self.set_pipeline_mode(PipelineMode::Dop);
        } else {
            let base_mode = self.base_pipeline_mode.load(Ordering::Relaxed);
            self.pipeline_mode.store(base_mode, Ordering::Relaxed);
        }
        self.set_dop_wire_silence(active);
    }

    pub fn reconfigure_sample_rate(&self, sample_rate: u32) {
        // Floor keeps a bogus rate from collapsing the scratch buffers below
        // a usable callback size (see the buffer guard in the callback).
        // Wire-mode engines only need callback-sized scratch; the DSP path is
        // never reached for raw DSD/DoP payloads.
        let buffer_size = if self.engine_dsd_mode() == EngineDsdMode::Pcm {
            ((sample_rate as usize / 10) * self.channels).max(8192 * self.channels.max(1))
        } else {
            scratch_buffer_size(sample_rate, self.channels, self.engine_dsd_mode())
        };
        let speed_buffer_size = buffer_size * 3;

        self.dsp_burst_frames_cap.store(
            (buffer_size / self.channels.max(1)).max(1),
            Ordering::Relaxed,
        );
        self.crossfader.lock().rebind_sample_rate(sample_rate);
        self.crossfade_active.store(false, Ordering::Relaxed);
        {
            let mut sources = self.sources.lock();
            *sources = SourceProvider::new(sample_rate, self.channels);
            self.clear_progress_snapshot();
        }
        *self.mix_buffer_a.lock() = vec![0.0; buffer_size];
        *self.mix_buffer_b.lock() = vec![0.0; buffer_size];
        *self.speed_buffer.lock() = vec![0.0; speed_buffer_size];
        *self.speed_frac_pos.lock() = 0.0;
        self.fx.lock().reconfigure_sample_rate(sample_rate);
        self.crossfeed.lock().rebind_sample_rate(sample_rate);
        self.convolver.lock().reconfigure_sample_rate(sample_rate);
        *self.dynamics.lock() = DynamicsChain::new(sample_rate);
        self.compressor_enabled.store(false, Ordering::Relaxed);
        self.limiter_enabled.store(false, Ordering::Relaxed);
        let semitones = self.pitch_shifter.lock().semitones();
        let mut shifter = PitchShifter::new(sample_rate, self.channels);
        shifter.set_semitones(semitones);
        *self.pitch_shifter.lock() = shifter;
        self.visualizer.reconfigure(sample_rate);
    }
}

/// Surface an audio-thread panic as an Error event so release builds can
/// still see why commands started failing (a dead thread otherwise only
/// shows up as "sending on a disconnected channel").
fn report_thread_panic(
    event_tx: &Sender<AudioEvent>,
    result: Result<(), Box<dyn std::any::Any + Send>>,
) {
    let Err(panic) = result else { return };
    let detail = if let Some(s) = panic.downcast_ref::<String>() {
        s.clone()
    } else if let Some(s) = panic.downcast_ref::<&str>() {
        (*s).to_string()
    } else {
        "unknown panic payload".to_string()
    };
    dev_eprintln!("[ENGINE] audio command thread panicked: {}", detail);
    let _ = event_tx.try_send(AudioEvent::Error {
        message: format!("Audio engine thread crashed: {}", detail),
    });
}

/// Handle for controlling the audio engine from any thread.
///
/// This is the Send + Sync part that can be stored in a static.
pub struct AudioEngineHandle {
    /// Shared callback data
    callback_data: Arc<AudioCallbackData>,
    /// Command sender (to audio thread)
    command_tx: Sender<AudioCommand>,
    /// Event receiver (from audio processing)
    event_rx: Receiver<AudioEvent>,
    /// Current playback state
    state: Arc<AtomicU8>,
    /// Sample rate
    sample_rate: u32,
    /// Number of channels
    channels: usize,
    /// Output/backend signature used to determine when the engine must be recreated.
    output_signature: String,
    /// Runtime output state after strategy selection and verification.
    output_runtime: AudioOutputRuntimeState,
    /// The Android audio-API preference the engine was built with. Used to
    /// detect when a preference change must force a stream reopen.
    audio_api_pref: AudioApiPreference,
    /// Active decoder threads (kept alive for the duration of playback)
    #[allow(dead_code)]
    decoders: Arc<Mutex<Vec<DecoderHandle>>>,
    /// Shutdown flag
    shutdown: Arc<AtomicBool>,
    /// Audio thread handle, joined on shutdown to ensure the
    /// output stream is released before a new engine opens one.
    _audio_thread: parking_lot::Mutex<Option<std::thread::JoinHandle<()>>>,
}

// AudioEngineHandle is Send + Sync because it only contains Arc, channels, and atomics
unsafe impl Send for AudioEngineHandle {}
unsafe impl Sync for AudioEngineHandle {}

impl AudioEngineHandle {
    #[cfg(test)]
    pub(super) fn without_output_for_test(sample_rate: u32) -> (Self, Receiver<AudioCommand>) {
        let (command_tx, command_rx) = bounded(8);
        let (_, event_rx) = bounded(8);
        let (finished_tx, _) = bounded(8);
        let handle = Self {
            callback_data: Arc::new(AudioCallbackData::new(
                sample_rate,
                2,
                finished_tx,
                PipelineMode::Dsp,
                EngineDsdMode::Pcm,
            )),
            command_tx,
            event_rx,
            state: Arc::new(AtomicU8::new(PlaybackState::Stopped as u8)),
            sample_rate,
            channels: 2,
            output_signature: String::new(),
            output_runtime: AudioOutputRuntimeState {
                strategy: String::new(),
                requested_sample_rate: sample_rate,
                actual_sample_rate: sample_rate,
                resampler_active: false,
                passthrough_allowed: false,
                verification_reason: None,
                direct_usb_active: false,
                direct_usb_verified: false,
                dsd_source_rate: None,
                dsd_effective_mode: None,
                dsd_wire_rate: None,
                dsd_transport: None,
                dsd_requested_mode: None,
                dsd_fallback_reason: None,
                active_audio_api: None,
            },
            audio_api_pref: AudioApiPreference::Auto,
            decoders: Arc::default(),
            shutdown: Arc::default(),
            _audio_thread: Mutex::new(None),
        };
        (handle, command_rx)
    }

    /// Send a command to the audio engine.
    pub fn send_command(&self, command: AudioCommand) -> Result<(), String> {
        self.command_tx
            .try_send(command)
            .map_err(|e| format!("Failed to send command: {}", e))
    }

    /// True while the audio command thread (owner of the command channel) is
    /// still running. If it panicked or exited, every send_command fails with
    /// "sending on a disconnected channel" forever, so the engine must be
    /// recreated.
    pub fn is_alive(&self) -> bool {
        self._audio_thread
            .lock()
            .as_ref()
            .is_some_and(|handle| !handle.is_finished())
    }

    /// Play a track.
    pub fn play(&self, path: PathBuf) -> Result<(), String> {
        self.send_command(AudioCommand::Play { path })
    }

    /// Play a track using a pre-created source and decoder thread. The returned
    /// receiver fires once the command thread installs the returned source
    /// identity, even if that source finishes before a caller wakes up.
    pub fn play_prepared(
        &self,
        source: AudioSource,
        decoder_handle: DecoderHandle,
    ) -> Result<(Receiver<()>, SourceIdentity), String> {
        let identity = source.identity();
        let (completed, completion) = bounded(1);
        self.send_command(AudioCommand::PlayPrepared {
            source,
            decoder_handle,
            completed,
        })?;
        Ok((completion, identity))
    }

    /// Queue the next track for gapless playback.
    pub fn queue_next(&self, path: PathBuf) -> Result<(), String> {
        self.send_command(AudioCommand::QueueNext { path })
    }

    /// Queue the next track using a pre-created source and decoder handle.
    pub fn queue_next_prepared(
        &self,
        source: AudioSource,
        decoder_handle: DecoderHandle,
    ) -> Result<(), String> {
        self.send_command(AudioCommand::QueueNextPrepared {
            source,
            decoder_handle,
        })
    }

    /// Queue pause. Wait for completion outside the manager lock so synchronous
    /// state/progress reads cannot block the Dart isolate on an Oboe transition.
    pub fn pause(&self) -> Result<Receiver<()>, String> {
        let (completed, completion) = bounded(1);
        self.send_command(AudioCommand::Pause { completed })?;
        Ok(completion)
    }

    /// Resume playback, returning the native state-change acknowledgment.
    pub fn resume(&self) -> Result<Receiver<()>, String> {
        let (completed, completion) = bounded(1);
        self.send_command(AudioCommand::Resume { completed })?;
        Ok(completion)
    }

    /// Queue stop, returning the native output completion acknowledgment.
    pub fn stop(&self) -> Result<Receiver<()>, String> {
        let (completed, completion) = bounded(1);
        self.send_command(AudioCommand::Stop { completed })?;
        Ok(completion)
    }

    /// Seek to a position.
    pub fn seek(&self, position_secs: f64) -> Result<(), String> {
        self.send_command(AudioCommand::Seek { position_secs })
    }

    /// Set volume.
    pub fn set_volume(&self, volume: f32) -> Result<(), String> {
        self.send_command(AudioCommand::SetVolume { volume })
    }

    /// Set the effective ReplayGain (dB) for the current track and as the
    /// default for subsequently spawned sources. 0.0 = off.
    pub fn set_replaygain(&self, gain_db: f32) -> Result<(), String> {
        self.send_command(AudioCommand::SetReplayGain { gain_db })
    }

    /// Set the spawn-time default ReplayGain (dB) without touching the
    /// currently-running source. Used when pre-queueing the next gapless
    /// track, whose gain is stamped on the newly spawned source.
    pub fn set_replaygain_default(&self, gain_db: f32) -> Result<(), String> {
        self.send_command(AudioCommand::SetReplayGainDefault { gain_db })
    }

    /// Configure crossfade.
    pub fn set_crossfade(&self, enabled: bool, duration_secs: f32) -> Result<(), String> {
        self.send_command(AudioCommand::SetCrossfade {
            enabled,
            duration_secs,
        })
    }

    /// Enable/disable Repeat One.
    pub fn set_repeat_one(&self, enabled: bool) -> Result<(), String> {
        self.send_command(AudioCommand::SetRepeatOne { enabled })
    }

    /// Set the crossfade curve type.
    pub fn set_crossfade_curve(
        &self,
        curve: crate::audio::crossfader::CrossfadeCurve,
    ) -> Result<(), String> {
        self.send_command(AudioCommand::SetCrossfadeCurve { curve })
    }

    /// Check if the engine is currently in passthrough (bit-perfect) mode.
    pub fn is_passthrough(&self) -> bool {
        self.callback_data.is_passthrough()
    }

    /// Check if the engine is currently in DoP (DSD over PCM) mode.
    pub fn is_dop(&self) -> bool {
        self.callback_data.is_dop()
    }

    /// The engine's configured DSD delivery mode. `PcmDecimation` means the
    /// engine consumes ordinary PCM (including decimated DSD).
    pub fn dsd_output_mode(&self) -> crate::audio::dsd_engine::dsd::DsdOutputMode {
        match self.callback_data.engine_dsd_mode() {
            EngineDsdMode::Native => crate::audio::dsd_engine::dsd::DsdOutputMode::Native,
            EngineDsdMode::Dop => crate::audio::dsd_engine::dsd::DsdOutputMode::Dop,
            EngineDsdMode::Pcm => crate::audio::dsd_engine::dsd::DsdOutputMode::PcmDecimation,
        }
    }

    /// Latest real PCM spectrum, or None when the tap has no data yet.
    pub fn visualizer_frame(&self) -> Option<VisualizerFrame> {
        self.callback_data.visualizer_frame()
    }

    /// Start or stop feeding the visualizer tap. Inactive capture costs one
    /// relaxed atomic load per callback and never allocates.
    pub fn set_visualizer_active(&self, active: bool) {
        self.callback_data.set_visualizer_active(active);
    }

    /// Skip to next track with crossfade.
    pub fn skip_to_next(&self) -> Result<(), String> {
        self.send_command(AudioCommand::SkipToNext)
    }

    /// Set playback speed (0.5 to 2.0).
    pub fn set_playback_speed(&self, speed: f32) -> Result<(), String> {
        self.send_command(AudioCommand::SetPlaybackSpeed { speed })
    }

    /// Switch pipeline mode at runtime (used when Bit-perfect (DAP Internal) is toggled).
    pub fn set_pipeline_mode_passthrough(&self, passthrough: bool) -> Result<(), String> {
        self.send_command(AudioCommand::SetPipelineMode { passthrough })
    }

    pub fn set_pipeline_mode_volume_only(&self, volume_only: bool) -> Result<(), String> {
        self.send_command(AudioCommand::SetVolumeOnly {
            enabled: volume_only,
        })
    }

    #[inline]
    pub fn is_volume_only(&self) -> bool {
        self.callback_data.is_volume_only()
    }

    /// Toggle experimental 432 Hz tuning. Breaks bit-perfect passthrough.
    pub fn set_432hz_tuning_enabled(&self, enabled: bool) {
        self.callback_data.set_432hz_tuning_enabled(enabled);
    }

    pub fn set_dop_override(&self, is_dop: bool) -> Result<(), String> {
        self.send_command(AudioCommand::SetDopOverride { is_dop })
    }

    /// Set EQ: enabled, broadband preamp (dB) and a variable list of band specs
    /// (real per-type biquads).
    pub fn set_equalizer(
        &self,
        enabled: bool,
        preamp_db: f32,
        specs: Vec<EqBandSpec>,
    ) -> Result<(), String> {
        self.send_command(AudioCommand::SetEqualizer {
            enabled,
            preamp_db,
            specs,
        })
    }

    /// Set BS2B crossfeed level (Off/Default/Crossfeed/CrossfeedEasy).
    pub fn set_crossfeed(&self, level: CrossfeedLevel) -> Result<(), String> {
        self.send_command(AudioCommand::SetCrossfeed { level })
    }

    /// Set pitch shift in semitones (tempo preserved). 0 = bypass.
    pub fn set_pitch_shift(&self, semitones: f32) -> Result<(), String> {
        self.send_command(AudioCommand::SetPitchShift { semitones })
    }

    /// Configure compressor settings.
    pub fn set_compressor(
        &self,
        enabled: bool,
        threshold_db: f32,
        ratio: f32,
        attack_ms: f32,
        release_ms: f32,
        makeup_gain_db: f32,
    ) -> Result<(), String> {
        self.send_command(AudioCommand::SetCompressor {
            enabled,
            threshold_db,
            ratio,
            attack_ms,
            release_ms,
            makeup_gain_db,
        })
    }

    /// Configure limiter settings.
    pub fn set_limiter(
        &self,
        enabled: bool,
        input_gain_db: f32,
        ceiling_db: f32,
        release_ms: f32,
    ) -> Result<(), String> {
        self.send_command(AudioCommand::SetLimiter {
            enabled,
            input_gain_db,
            ceiling_db,
            release_ms,
        })
    }

    /// Configure spatial/time FX settings.
    #[allow(clippy::too_many_arguments)]
    pub fn set_fx(
        &self,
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
        self.send_command(AudioCommand::SetFx {
            enabled,
            balance,
            tempo,
            damp,
            filter_hz,
            delay_ms,
            size,
            mix,
            feedback,
            width,
        })
    }

    /// Enable/disable the impulse-response convolver and set its wet/dry mix.
    pub fn set_convolver(&self, enabled: bool, mix: f32) -> Result<(), String> {
        self.send_command(AudioCommand::SetConvolver { enabled, mix })
    }

    /// Load pre-decoded, pre-resampled IR coefficients into the convolver.
    /// `coeffs` is 1 (mono) or 2 (stereo L/R) tap vectors.
    pub fn set_convolver_ir(&self, coeffs: Vec<Vec<f32>>) -> Result<(), String> {
        self.send_command(AudioCommand::SetConvolverIr { coeffs })
    }

    /// Remove the current IR; convolver becomes a no-op until a new IR loads.
    pub fn clear_convolver_ir(&self) -> Result<(), String> {
        self.send_command(AudioCommand::ClearConvolverIr)
    }

    /// Get the current playback speed.
    pub fn get_playback_speed(&self) -> f32 {
        self.callback_data.get_playback_speed()
    }

    /// Get the current playback state.
    pub fn state(&self) -> PlaybackState {
        match self.state.load(Ordering::Relaxed) {
            0 => PlaybackState::Idle,
            1 => PlaybackState::Playing,
            2 => PlaybackState::Paused,
            3 => PlaybackState::Buffering,
            4 => PlaybackState::Crossfading,
            5 => PlaybackState::Stopped,
            _ => PlaybackState::Idle,
        }
    }

    /// Get current progress from the callback-published snapshot. Progress
    /// polling runs every 50 ms; taking the source lock here raced the audio
    /// callback and could silence a block on a `try_lock` miss.
    pub fn get_progress(&self) -> Option<PlaybackProgress> {
        self.callback_data.progress_snapshot()
    }

    /// Get the current track path.
    pub fn get_current_path(&self) -> Option<PathBuf> {
        let sources = self.callback_data.sources.lock();
        sources.current().map(|source| source.info.path.clone())
    }

    pub fn get_current_source(&self) -> Option<SourceIdentity> {
        let sources = self.callback_data.sources.lock();
        progress_source(
            self.callback_data.crossfade_active.load(Ordering::Relaxed),
            &sources,
        )
        .map(AudioSource::identity)
    }

    /// Snapshot the active source's identity and immutable format metadata for
    /// diagnostics polling. This takes the source lock on the caller thread
    /// only; the audio callback is unaffected.
    pub fn active_source_diagnostics(&self) -> Option<(SourceIdentity, SourceInfo)> {
        let sources = self.callback_data.sources.lock();
        let source = progress_source(
            self.callback_data.crossfade_active.load(Ordering::Relaxed),
            &sources,
        )?;
        Some((source.identity(), source.info.clone()))
    }

    pub fn has_queued_next(&self) -> bool {
        let sources = self.callback_data.sources.lock();
        sources.has_next() && !self.callback_data.is_repeat_one()
    }

    /// Try to receive an event (non-blocking).
    pub fn try_recv_event(&self) -> Option<AudioEvent> {
        self.event_rx.try_recv().ok()
    }

    /// Get sample rate.
    pub fn sample_rate(&self) -> u32 {
        self.sample_rate
    }

    /// Get number of channels.
    pub fn channels(&self) -> usize {
        self.channels
    }

    /// Get the output/backend signature.
    pub fn output_signature(&self) -> &str {
        &self.output_signature
    }

    pub fn output_runtime(&self) -> &AudioOutputRuntimeState {
        &self.output_runtime
    }

    /// Refresh DSD runtime metadata after track negotiation, including when an
    /// existing handle is reused across tracks. Passing `source_rate = None`
    /// clears track-specific DSD claims for PCM playback.
    pub(crate) fn set_dsd_runtime_context(
        &mut self,
        source_rate: Option<u32>,
        requested: Option<crate::audio::dsd_engine::dsd::DsdOutputMode>,
        excluded_strategies: &[OutputStrategy],
    ) {
        let Some(source_rate) = source_rate else {
            self.output_runtime.dsd_source_rate = None;
            self.output_runtime.dsd_effective_mode = None;
            self.output_runtime.dsd_wire_rate = None;
            self.output_runtime.dsd_transport = None;
            self.output_runtime.dsd_requested_mode = None;
            self.output_runtime.dsd_fallback_reason = None;
            return;
        };
        let strategy = self.output_runtime.strategy.as_str();
        let effective_mode = match strategy {
            "dsd_dop" => "dop",
            "dsd_native" | "usb_dsd_native" => "native",
            _ => "pcm",
        };
        let transport = match effective_mode {
            "dop" => self
                .output_runtime
                .dsd_transport
                .as_deref()
                .filter(|value| value.contains("dop"))
                .map(str::to_string)
                .unwrap_or_else(|| {
                    if self.output_runtime.direct_usb_active {
                        "usb-dop".to_string()
                    } else {
                        "dap-dop".to_string()
                    }
                }),
            "native" => self
                .output_runtime
                .dsd_transport
                .as_deref()
                .filter(|value| value.contains("dsd"))
                .map(str::to_string)
                .unwrap_or_else(|| {
                    if strategy == "dsd_native" {
                        crate::audio::dsd_sas_shim::native_transport_name().to_string()
                    } else {
                        "usb-native-dsd".to_string()
                    }
                }),
            _ => {
                if self.output_runtime.direct_usb_active
                    && crate::audio::core::dsd_context::current_dsd_source_channels()
                        .is_some_and(|channels| channels > 2)
                {
                    "usb-pcm-folddown".to_string()
                } else if self.output_runtime.direct_usb_active {
                    "usb-pcm".to_string()
                } else {
                    "pcm".to_string()
                }
            }
        };
        self.output_runtime.dsd_source_rate = Some(source_rate);
        self.output_runtime.dsd_effective_mode = Some(effective_mode.to_string());
        self.output_runtime.dsd_wire_rate = Some(self.output_runtime.actual_sample_rate);
        self.output_runtime.dsd_requested_mode = requested
            .map(|mode| crate::audio::core::dsd_context::dsd_output_mode_label(mode).to_string());
        self.output_runtime.dsd_fallback_reason = requested.and_then(|mode| {
            crate::audio::core::dsd_context::dsd_fallback_reason(
                mode,
                Some(effective_mode),
                Some(&transport),
                excluded_strategies,
            )
            .map(str::to_string)
        });
        self.output_runtime.dsd_transport = Some(transport);
    }

    pub(crate) fn dsd_starve_stats(&self) -> (u64, u64) {
        self.callback_data.dsd_starve_stats()
    }

    pub(crate) fn managed_output_stats(&self) -> ManagedOutputStats {
        self.callback_data.managed_output_stats()
    }

    pub(crate) fn pcm_callback_stats(&self) -> PcmCallbackStats {
        self.callback_data.pcm_callback_stats()
    }

    pub fn audio_api_pref(&self) -> AudioApiPreference {
        self.audio_api_pref
    }

    /// Shutdown the engine.
    pub fn shutdown(&self) -> Result<(), String> {
        self.shutdown.store(true, Ordering::Release);
        self.send_command(AudioCommand::Shutdown)
            .inspect_err(|e| {
                log::warn!("Failed to send Shutdown command: {}", e);
            })
            .ok();
        if let Some(handle) = self._audio_thread.lock().take() {
            let _ = handle.join();
        }
        Ok(())
    }
}

#[cfg(not(target_os = "android"))]
fn device_supports_sample_rate(device: &cpal::Device, channels: u16, sample_rate: u32) -> bool {
    let Ok(configs) = device.supported_output_configs() else {
        return false;
    };

    configs.into_iter().any(|config| {
        config.channels() == channels
            && sample_rate >= config.min_sample_rate().0
            && sample_rate <= config.max_sample_rate().0
    })
}

#[cfg(not(target_os = "android"))]
pub fn desired_output_signature(preferred_sample_rate: Option<u32>) -> String {
    desired_output_signature_for_dsd_mode(preferred_sample_rate, None)
}

#[cfg(not(target_os = "android"))]
pub fn desired_output_signature_for_dsd_mode(
    preferred_sample_rate: Option<u32>,
    _resolved_dsd_mode: Option<crate::audio::dsd_engine::dsd::DsdOutputMode>,
) -> String {
    format!(
        "native-shared:{}",
        preferred_sample_rate.unwrap_or_default()
    )
}

/// Initialize the audio engine and return a handle.
///
/// The actual cpal stream runs in a dedicated thread.
#[cfg(not(target_os = "android"))]
pub fn create_audio_engine(
    preferred_sample_rate: Option<u32>,
    _allow_dap_native: bool,
    _dap_bit_perfect_enabled: bool,
    _excluded_strategies: Vec<OutputStrategy>,
    audio_api_pref: AudioApiPreference,
    _resolved_dsd_mode: Option<crate::audio::dsd_engine::dsd::DsdOutputMode>,
) -> Result<AudioEngineHandle, String> {
    // Get the default audio device
    let host = cpal::default_host();
    let device = host
        .default_output_device()
        .ok_or("No default output device")?;

    // Get default config
    let default_config = device
        .default_output_config()
        .map_err(|e| format!("Failed to get default config: {}", e))?;

    let sample_rate = default_config.sample_rate().0;
    let channels = default_config.channels() as usize;
    let target_sample_rate = preferred_sample_rate
        .filter(|rate| device_supports_sample_rate(&device, channels as u16, *rate))
        .unwrap_or(sample_rate);

    dev_eprintln!(
        "Audio engine opening output device '{}' at {} Hz (preferred: {:?})",
        device.name().unwrap_or_else(|_| "unknown".to_string()),
        target_sample_rate,
        preferred_sample_rate
    );

    let config = StreamConfig {
        channels: channels as u16,
        sample_rate: SampleRate(target_sample_rate),
        buffer_size: cpal::BufferSize::Default,
    };

    // Create finished tracks channel (from audio callback to command thread)
    let (finished_tx, finished_rx) = bounded(32);

    // Create shared data. Desktop/cpal output is never a DSD carrier.
    let callback_data = Arc::new(AudioCallbackData::new(
        target_sample_rate,
        channels,
        finished_tx,
        PipelineMode::Dsp,
        EngineDsdMode::Pcm,
    ));
    let callback_data_clone = Arc::clone(&callback_data);

    // Create event channel
    let (event_tx, event_rx) = bounded::<AudioEvent>(256);
    let event_tx_clone = event_tx.clone();

    // Create command channel
    let (command_tx, command_rx) = bounded::<AudioCommand>(64);

    // State
    let state = Arc::new(AtomicU8::new(PlaybackState::Idle as u8));
    let state_clone = Arc::clone(&state);

    // Decoders
    let decoders = Arc::new(Mutex::new(Vec::<DecoderHandle>::new()));
    let decoders_clone = Arc::clone(&decoders);

    // Shutdown flag
    let shutdown = Arc::new(AtomicBool::new(false));
    let shutdown_clone = Arc::clone(&shutdown);

    // Callback data for command thread
    let callback_data_for_thread = Arc::clone(&callback_data);

    // Spawn the audio thread (which owns the cpal stream)
    let audio_thread = thread::Builder::new()
        .name("audio-engine".to_string())
        .spawn(move || {
            let event_tx_panic = event_tx.clone();
            let event_tx_build_err = event_tx.clone();
            let thread_body = move || {
                // Build the stream in this thread
                let stream = match device.build_output_stream(
                    &config,
                    move |data: &mut [f32], _: &cpal::OutputCallbackInfo| {
                        audio_callback(data, &callback_data_clone, &event_tx_clone);
                    },
                    |err| {
                        dev_eprintln!("Audio stream error: {}", err);
                    },
                    None,
                ) {
                    Ok(s) => s,
                    Err(e) => {
                        dev_eprintln!("Failed to build audio stream: {}", e);
                        let _ = event_tx_build_err.try_send(AudioEvent::Error {
                            message: format!("Failed to build audio stream: {}", e),
                        });
                        return;
                    }
                };

                // Start the stream
                if let Err(e) = stream.play() {
                    dev_eprintln!("Failed to start audio stream: {}", e);
                    return;
                }

                // Run command processing loop
                command_processing_loop(
                    command_rx,
                    finished_rx,
                    event_tx,
                    callback_data_for_thread,
                    state_clone,
                    decoders_clone,
                    target_sample_rate,
                    shutdown_clone,
                    None,
                );

                // Stream will be dropped here when the loop exits
            };

            report_thread_panic(
                &event_tx_panic,
                std::panic::catch_unwind(std::panic::AssertUnwindSafe(thread_body)),
            );
        });

    let audio_thread = audio_thread.map_err(|e| format!("Failed to spawn audio thread: {}", e))?;

    Ok(AudioEngineHandle {
        callback_data,
        command_tx,
        event_rx,
        state,
        sample_rate: target_sample_rate,
        channels,
        output_signature: desired_output_signature(Some(target_sample_rate)),
        output_runtime: AudioOutputRuntimeState {
            strategy: OutputStrategy::MixerMatched.as_str().to_string(),
            requested_sample_rate: target_sample_rate,
            actual_sample_rate: target_sample_rate,
            resampler_active: false,
            passthrough_allowed: false,
            verification_reason: None,
            direct_usb_active: false,
            direct_usb_verified: false,
            dsd_source_rate: None,
            dsd_effective_mode: None,
            dsd_wire_rate: None,
            dsd_transport: None,
            dsd_requested_mode: None,
            dsd_fallback_reason: None,
            active_audio_api: None,
        },
        audio_api_pref,
        decoders,
        shutdown,
        _audio_thread: parking_lot::Mutex::new(Some(audio_thread)),
    })
}

#[cfg(any(target_os = "android", test))]
const ANDROID_DIRECT_CHANNELS: usize = 2;
#[cfg(target_os = "android")]
const ANDROID_DIRECT_SCRATCH_SAMPLES: usize = 32_768;
/// Frames one managed-output scratch buffer holds. Shared with the
/// diagnostics JSON so the app can report the callback capacity.
#[cfg(target_os = "android")]
pub(crate) const ANDROID_DIRECT_SCRATCH_FRAMES: usize =
    ANDROID_DIRECT_SCRATCH_SAMPLES / ANDROID_DIRECT_CHANNELS;

#[cfg(target_os = "android")]
pub fn desired_output_signature(preferred_sample_rate: Option<u32>) -> String {
    let mode = crate::audio::core::dsd_context::current_dsd_track_rate().map(|_| {
        crate::audio::core::dsd_context::effective_dsd_output_mode(
            crate::audio::core::dsd_context::current_dsd_output_mode(),
        )
    });
    desired_output_signature_for_dsd_mode(preferred_sample_rate, mode)
}

#[cfg(target_os = "android")]
pub fn desired_output_signature_for_dsd_mode(
    preferred_sample_rate: Option<u32>,
    resolved_dsd_mode: Option<crate::audio::dsd_engine::dsd::DsdOutputMode>,
) -> String {
    #[cfg(feature = "uac2")]
    if let Some(signature) = android_direct_output_signature(preferred_sample_rate) {
        if let Some(rate) = direct_usb_decimated_dsd_rate() {
            return format!("{}:dsd-pcm:{}", signature, rate);
        }
        return signature;
    }

    let dsd_suffix = match resolved_dsd_mode {
        Some(crate::audio::dsd_engine::dsd::DsdOutputMode::Native) => {
            crate::audio::core::dsd_context::current_dsd_track_rate()
                .and_then(crate::audio::dsd_engine::dsd::DsdRate::from_sample_rate)
                .map(|rate| format!(":dsd-native:{}", rate.byte_rate()))
                .unwrap_or_default()
        }
        Some(crate::audio::dsd_engine::dsd::DsdOutputMode::Dop) => {
            crate::audio::core::dsd_context::current_dsd_track_rate()
                .and_then(crate::audio::dsd_engine::dsd::DsdRate::from_sample_rate)
                .map(|rate| format!(":dsd-dop:{}", rate.dop_carrier_rate()))
                .unwrap_or_default()
        }
        _ => String::new(),
    };

    format!(
        "android-shared:requested:{}{}",
        preferred_sample_rate.unwrap_or(48_000),
        dsd_suffix,
    )
}

#[cfg(all(target_os = "android", feature = "uac2"))]
fn direct_usb_decimated_dsd_rate() -> Option<u32> {
    let rate = crate::audio::core::dsd_context::current_dsd_track_rate()?;
    if android_direct_playback_format().is_some_and(|format| format.is_pcm())
        && crate::audio::core::dsd_context::effective_dsd_output_mode(
            crate::audio::core::dsd_context::current_dsd_output_mode(),
        ) == crate::audio::dsd_engine::dsd::DsdOutputMode::PcmDecimation
    {
        Some(rate)
    } else {
        None
    }
}

#[cfg(target_os = "android")]
fn parse_android_output_channels(output_signature: &str) -> Option<usize> {
    let mut parts = output_signature.split(':');
    let backend = parts.next()?;
    if backend != "android-uac2" {
        return None;
    }

    // Signature format: android-uac2:<fd>:<sample_rate>:<bit_depth>:<channels>:<device_name>
    parts.next()?;
    parts.next()?;
    parts.next()?;
    parts.next()?.parse::<usize>().ok()
}

#[cfg(target_os = "android")]
fn android_output_signature_for_strategy(
    strategy: OutputStrategy,
    requested_sample_rate: u32,
) -> String {
    match strategy {
        OutputStrategy::DapNative => {
            format!("android-shared:dap-native:{}", requested_sample_rate)
        }
        OutputStrategy::MixerBitPerfect => {
            format!("android-shared:mixer-bit-perfect:{}", requested_sample_rate)
        }
        OutputStrategy::MixerMatched => {
            format!("android-shared:mixer-matched:{}", requested_sample_rate)
        }
        OutputStrategy::UsbDirect => {
            #[cfg(feature = "uac2")]
            {
                return android_direct_output_signature(Some(requested_sample_rate))
                    .unwrap_or_else(|| {
                        format!("android-uac2:requested:{}", requested_sample_rate)
                    });
            }

            #[cfg(not(feature = "uac2"))]
            {
                format!("android-uac2:requested:{}", requested_sample_rate)
            }
        }
        OutputStrategy::ResampledFallback => {
            format!(
                "android-shared:resampled-fallback:{}",
                requested_sample_rate
            )
        }
        OutputStrategy::DsdNative => {
            format!("android-shared:dsd-native:{}", requested_sample_rate)
        }
        OutputStrategy::DsdDoP => {
            format!("android-shared:dsd-dop:{}", requested_sample_rate)
        }
        OutputStrategy::UsbDsdNative => {
            format!("android-shared:usb-dsd-native:{}", requested_sample_rate)
        }
    }
}

#[cfg(target_os = "android")]
fn build_output_runtime_state(
    strategy: OutputStrategy,
    verification: OutputVerification,
    direct_usb_active: bool,
    direct_usb_verified: bool,
    excluded_strategies: &[OutputStrategy],
) -> AudioOutputRuntimeState {
    let dsd_source_rate = crate::audio::core::dsd_context::current_dsd_track_rate();
    #[cfg(feature = "uac2")]
    let dsd_source_rate = if direct_usb_active {
        match strategy {
            OutputStrategy::UsbDsdNative => {
                android_direct_playback_format().map(|format| format.dsd_bit_rate)
            }
            OutputStrategy::DsdDoP => Some(verification.actual_rate * 16),
            _ => direct_usb_decimated_dsd_rate(),
        }
    } else {
        dsd_source_rate
    };
    let dsd_effective_mode = dsd_source_rate.map(|_| match strategy {
        OutputStrategy::DsdDoP => "dop".to_string(),
        OutputStrategy::DsdNative | OutputStrategy::UsbDsdNative => "native".to_string(),
        _ => "pcm".to_string(),
    });
    let (dsd_wire_rate, dsd_transport) = if dsd_source_rate.is_some() {
        let wire_rate = verification.actual_rate;
        let transport = match strategy {
            OutputStrategy::DsdNative => {
                crate::audio::dsd_sas_shim::native_transport_name().to_string()
            }
            OutputStrategy::UsbDsdNative => {
                #[cfg(feature = "uac2")]
                {
                    let debug = crate::uac2::android_direct_debug_state();
                    let subslot = debug.transport_subslot_size.unwrap_or(4);
                    format!("usb-native-dsd-u{}x{}-bit", subslot, subslot * 8)
                }
                #[cfg(not(feature = "uac2"))]
                "usb-native-dsd".to_string()
            }
            OutputStrategy::DsdDoP => {
                if direct_usb_active {
                    #[cfg(feature = "uac2")]
                    {
                        let debug = crate::uac2::android_direct_debug_state();
                        let bits = debug.transport_bit_resolution.unwrap_or(24);
                        format!("usb-dop-{}-bit", bits)
                    }
                    #[cfg(not(feature = "uac2"))]
                    "usb-dop".to_string()
                } else {
                    "dap-dop".to_string()
                }
            }
            OutputStrategy::UsbDirect
                if crate::audio::core::dsd_context::current_dsd_source_channels()
                    .is_some_and(|channels| channels > 2) =>
            {
                "usb-pcm-folddown".to_string()
            }
            OutputStrategy::UsbDirect => "usb-pcm".to_string(),
            _ => "pcm".to_string(),
        };
        (Some(wire_rate), Some(transport))
    } else {
        (None, None)
    };
    let requested_mode = crate::audio::core::dsd_context::current_dsd_output_mode();
    let dsd_requested_mode = dsd_source_rate.map(|_| {
        crate::audio::core::dsd_context::dsd_output_mode_label(requested_mode).to_string()
    });
    let dsd_fallback_reason = crate::audio::core::dsd_context::dsd_fallback_reason(
        requested_mode,
        dsd_effective_mode.as_deref(),
        dsd_transport.as_deref(),
        excluded_strategies,
    )
    .map(str::to_string);
    let converted_dsd = dsd_source_rate.is_some() && dsd_effective_mode.as_deref() == Some("pcm");
    if converted_dsd {
        return AudioOutputRuntimeState {
            strategy: verification
                .resolved_strategy(strategy)
                .as_str()
                .to_string(),
            requested_sample_rate: verification.requested_rate,
            actual_sample_rate: verification.actual_rate,
            resampler_active: verification.resampler_active,
            passthrough_allowed: false,
            verification_reason: Some(match verification.reason {
                Some(reason) => format!(
                    "{}; DSD converted to PCM, DSD passthrough unavailable",
                    reason
                ),
                None => "DSD converted to PCM; DSD passthrough unavailable".to_string(),
            }),
            direct_usb_active,
            direct_usb_verified,
            dsd_source_rate,
            dsd_effective_mode,
            dsd_wire_rate,
            dsd_transport,
            dsd_requested_mode,
            dsd_fallback_reason,
            active_audio_api: None,
        };
    }
    AudioOutputRuntimeState {
        strategy: verification
            .resolved_strategy(strategy)
            .as_str()
            .to_string(),
        requested_sample_rate: verification.requested_rate,
        actual_sample_rate: verification.actual_rate,
        resampler_active: verification.resampler_active,
        passthrough_allowed: verification.bit_perfect,
        verification_reason: verification.reason,
        direct_usb_active,
        direct_usb_verified,
        dsd_source_rate,
        dsd_effective_mode,
        dsd_wire_rate,
        dsd_transport,
        dsd_requested_mode,
        dsd_fallback_reason,
        active_audio_api: None,
    }
}

#[cfg(target_os = "android")]
enum AndroidManagedStreamKind {
    F32(AudioStreamAsync<Output, AndroidOutputCallbackF32>),
    I32(AudioStreamAsync<Output, AndroidOutputCallbackI32>),
    I32Pcm(AudioStreamAsync<Output, AndroidOutputCallbackI32Pcm>),
    I16(AudioStreamAsync<Output, AndroidOutputCallbackI16>),
}

#[cfg(target_os = "android")]
struct AndroidManagedStream {
    kind: AndroidManagedStreamKind,
    actual_sample_rate: u32,
    active_audio_api: &'static str,
    active_sharing: &'static str,
    sample_format: &'static str,
    exclusive_error: Option<String>,
}

#[cfg(target_os = "android")]
fn read_managed_stream_telemetry<T: AudioStreamSafe>(
    stream: &mut T,
) -> (bool, Option<u32>, u32, u32, u32) {
    let xrun_supported = stream.is_xrun_count_supported();
    let xrun_count = if xrun_supported {
        stream
            .get_xrun_count()
            .ok()
            .filter(|count| *count >= 0)
            .map(|count| count as u32)
    } else {
        None
    };
    (
        xrun_supported,
        xrun_count,
        stream.get_frames_per_burst().max(0) as u32,
        stream.get_buffer_size_in_frames().max(0) as u32,
        stream.get_buffer_capacity_in_frames().max(0) as u32,
    )
}

#[cfg(target_os = "android")]
impl AndroidManagedStream {
    /// Sample control-thread telemetry from the live stream. Oboe's xrun count
    /// is only meaningful while the stream is running, so the supervisor
    /// refreshes it alongside its restart polling.
    fn note_telemetry(&mut self, callback_data: &AudioCallbackData) {
        let (supported, xruns, frames_per_burst, buffer_size, capacity) = match &mut self.kind {
            AndroidManagedStreamKind::F32(s) => read_managed_stream_telemetry(s),
            AndroidManagedStreamKind::I32(s) => read_managed_stream_telemetry(s),
            AndroidManagedStreamKind::I32Pcm(s) => read_managed_stream_telemetry(s),
            AndroidManagedStreamKind::I16(s) => read_managed_stream_telemetry(s),
        };
        callback_data.note_managed_telemetry(
            supported,
            xruns,
            frames_per_burst,
            buffer_size,
            capacity,
        );
    }

    fn start(&mut self) -> Result<(), oboe::Error> {
        match &mut self.kind {
            AndroidManagedStreamKind::F32(s) => s.start(),
            AndroidManagedStreamKind::I32(s) => s.start(),
            AndroidManagedStreamKind::I32Pcm(s) => s.start(),
            AndroidManagedStreamKind::I16(s) => s.start(),
        }
    }

    fn pause(&mut self) -> Result<(), oboe::Error> {
        match &mut self.kind {
            AndroidManagedStreamKind::F32(s) => s.pause(),
            AndroidManagedStreamKind::I32(s) => s.pause(),
            AndroidManagedStreamKind::I32Pcm(s) => s.pause(),
            AndroidManagedStreamKind::I16(s) => s.pause(),
        }
    }

    fn stop(&mut self) -> Result<(), oboe::Error> {
        match &mut self.kind {
            AndroidManagedStreamKind::F32(s) => s.stop(),
            AndroidManagedStreamKind::I32(s) => s.stop(),
            AndroidManagedStreamKind::I32Pcm(s) => s.stop(),
            AndroidManagedStreamKind::I16(s) => s.stop(),
        }
    }
}

#[cfg(target_os = "android")]
impl ManagedOutputStream for AndroidManagedStream {
    fn start(&mut self) -> Result<(), String> {
        AndroidManagedStream::start(self).map_err(|error| error.to_string())
    }

    fn pause(&mut self) -> Result<(), String> {
        AndroidManagedStream::pause(self).map_err(|error| error.to_string())
    }

    fn stop(&mut self) {
        let _ = AndroidManagedStream::stop(self);
    }
}

/// Also exercised by the host command-loop tests; no platform calls occur in
/// the callback. Native output is controlled only from this command thread.
trait ManagedOutputSupervisor {
    fn update(&mut self, playback_active: bool, shutdown: &AtomicBool);
}

fn update_managed_output(
    supervisor: &mut Option<&mut dyn ManagedOutputSupervisor>,
    callback_data: &AudioCallbackData,
    shutdown: &AtomicBool,
) {
    if let Some(supervisor) = supervisor.as_mut() {
        // The callback publishes source presence under the sources lock, so the
        // supervisor can read it without contending with the realtime callback.
        let playback_active = !callback_data.is_paused() && callback_data.has_playback_source();
        supervisor.update(playback_active, shutdown);
    }
}

/// Owns the Android-managed Oboe output stream and reopens it when the system
/// tears it down (audio focus loss, phone call, route change). The shared
/// `AudioCallbackData` keeps the current source's read position and the decoder
/// threads stay alive, so a reopened stream resumes exactly where playback was
/// interrupted instead of jumping to another time.
#[cfg(target_os = "android")]
struct ManagedStreamSupervisor {
    output: ManagedStreamLifecycle<AndroidManagedStream>,
    callback_data: Arc<AudioCallbackData>,
    event_tx: Sender<AudioEvent>,
    target_sample_rate: u32,
    prefer_exclusive: bool,
    use_integer: bool,
    audio_api_pref: AudioApiPreference,
    reopen_failures: u32,
    next_retry: Option<std::time::Instant>,
}

#[cfg(target_os = "android")]
impl ManagedStreamSupervisor {
    fn new(
        stream: AndroidManagedStream,
        callback_data: Arc<AudioCallbackData>,
        event_tx: Sender<AudioEvent>,
        target_sample_rate: u32,
        prefer_exclusive: bool,
        use_integer: bool,
        audio_api_pref: AudioApiPreference,
    ) -> Self {
        // Exclusive DAP and raw DSD/DoP transports retain their wire keepalive.
        // Only shared PCM should relinquish Android's active media output.
        let keep_alive = prefer_exclusive || callback_data.engine_dsd_mode() != EngineDsdMode::Pcm;
        Self {
            output: ManagedStreamLifecycle::new(stream, keep_alive),
            callback_data,
            event_tx,
            target_sample_rate,
            prefer_exclusive,
            use_integer,
            audio_api_pref,
            reopen_failures: 0,
            next_retry: None,
        }
    }

    fn stop(&mut self) {
        self.output.close();
    }

    fn reconcile(&mut self, playback_active: bool, shutdown: &AtomicBool) {
        if shutdown.load(Ordering::Acquire) {
            return;
        }
        // A per-track raw override can also enable wire silence after engine
        // creation; never apply shared-PCM suspension to that transport.
        let playback_active = playback_active
            || self.callback_data.dop_wire_silence.load(Ordering::Relaxed)
            || self.callback_data.dsd_wire_silence.load(Ordering::Relaxed);
        if let Some(stream) = self.output.stream_mut() {
            stream.note_telemetry(&self.callback_data);
        }

        // Backoff applies to starting/reopening, never to pausing. A disconnect
        // while paused can close the old output but must not start a new one.
        if self.output.should_run(playback_active) {
            if let Some(until) = self.next_retry {
                if std::time::Instant::now() < until {
                    return;
                }
            }
        }
        let disconnected = self.callback_data.stream_restart_requested();
        if disconnected {
            self.callback_data.clear_stream_restart_request();
        }

        let result = self.output.reconcile(playback_active, disconnected, || {
            log::info!("[ENGINE] Reopening Oboe output at the retained source position");
            open_android_output_stream(
                Arc::clone(&self.callback_data),
                self.event_tx.clone(),
                self.target_sample_rate,
                self.prefer_exclusive,
                self.use_integer,
                self.audio_api_pref,
            )
        });
        match result {
            Ok(()) => {
                self.reopen_failures = 0;
                self.next_retry = None;
            }
            Err(error) => {
                log::warn!(
                    "[ENGINE] Managed output transition failed: {} (will retry on playback)",
                    error
                );
                self.schedule_backoff();
            }
        }
    }

    fn schedule_backoff(&mut self) {
        self.reopen_failures = self.reopen_failures.saturating_add(1);
        let delay_secs = match self.reopen_failures {
            1 => 0.2,
            2 => 0.5,
            3 => 1.0,
            4 => 2.0,
            _ => 5.0,
        };
        self.next_retry =
            Some(std::time::Instant::now() + std::time::Duration::from_secs_f64(delay_secs));
    }
}

#[cfg(target_os = "android")]
impl ManagedOutputSupervisor for ManagedStreamSupervisor {
    fn update(&mut self, playback_active: bool, shutdown: &AtomicBool) {
        self.reconcile(playback_active, shutdown);
    }
}

/// Only an explicitly negotiated native/DoP mode may enter the raw-DSD
/// strategy scorers. PCM decimation must score as ordinary PCM even while a
/// DSD source rate is active, otherwise DsdNative outranks DapNative.
#[cfg(any(target_os = "android", test))]
fn strategy_track_info(
    requested_sample_rate: u32,
    dsd_rate: Option<crate::audio::dsd_engine::dsd::DsdRate>,
    resolved_dsd_mode: Option<crate::audio::dsd_engine::dsd::DsdOutputMode>,
) -> TrackInfo {
    let raw_dsd = matches!(
        resolved_dsd_mode,
        Some(
            crate::audio::dsd_engine::dsd::DsdOutputMode::Native
                | crate::audio::dsd_engine::dsd::DsdOutputMode::Dop
        )
    );
    match dsd_rate {
        Some(rate) if raw_dsd => TrackInfo::dsd(rate.sample_rate(), ANDROID_DIRECT_CHANNELS),
        _ => TrackInfo::pcm(requested_sample_rate, ANDROID_DIRECT_CHANNELS),
    }
}

#[cfg(target_os = "android")]
pub fn create_audio_engine(
    preferred_sample_rate: Option<u32>,
    allow_dap_native: bool,
    dap_bit_perfect_enabled: bool,
    excluded_strategies: Vec<OutputStrategy>,
    audio_api_pref: AudioApiPreference,
    resolved_dsd_mode: Option<crate::audio::dsd_engine::dsd::DsdOutputMode>,
) -> Result<AudioEngineHandle, String> {
    let device_profile = current_device_profile();

    #[cfg(feature = "uac2")]
    let will_attempt_usb =
        crate::uac2::android_direct_usb_enabled() && android_direct_debug_state().registered;
    #[cfg(not(feature = "uac2"))]
    let will_attempt_usb = false;
    #[cfg(feature = "uac2")]
    let usb_format = if will_attempt_usb {
        Some(android_direct_playback_format().ok_or("Direct USB playback format is missing")?)
    } else {
        None
    };

    // Bogus track rates (lying M4A headers advertise 1 Hz) must never reach
    // an output stream config: the callback buffers collapse and the audio
    // thread dies. Treat them as "no preference" and use the platform default.
    // DSD transport clocks are exempt from the PCM plausibility ceiling only
    // while a DSD track is active: DSD1024 native bytes and DSD2048 DoP
    // carriers are above 3.528 MHz but are not bogus PCM headers.
    let active_dsd_rate = crate::audio::core::dsd_context::current_dsd_track_rate()
        .and_then(crate::audio::dsd_engine::dsd::DsdRate::from_sample_rate);
    let preferred_sample_rate = preferred_sample_rate.filter(|rate| {
        #[cfg(feature = "uac2")]
        if usb_format.is_some_and(|format| !format.is_pcm() && format.sample_rate == *rate) {
            return true;
        }
        crate::audio::decoder::plausible_sample_rate(*rate)
            || active_dsd_rate.is_some_and(|dsd| dsd.is_transport_rate(*rate))
    });

    // When a DAP device has bit-perfect disabled, force the output to
    // 48 kHz so that all DSP runs at a fixed rate and the in-app rubato
    // resampler does any rate conversion cleanly. The only exception is an
    // active DSD track, whose PCM target rate (176.4k/352.8k) must be
    // honoured to avoid a mismatch with the DSD decoder. Leaving a hi-res
    // PCM rate (e.g. 96k) here opens the engine at 96k and pushes the
    // 96->48 downsample onto the Android mixer, whose fast filter folds
    // ultrasonic energy back as aliasing — distorted and ~2x loud at any
    // app volume, because the conversion happens downstream of the gain.
    let dap_force_dsp = !dap_bit_perfect_enabled
        && device_profile.as_ref().is_some_and(|p| p.is_dap())
        && !will_attempt_usb;
    let mut requested_sample_rate = if dap_force_dsp {
        let dsd_active = crate::audio::core::dsd_context::current_dsd_track_rate().is_some();
        match preferred_sample_rate.filter(|&r| r > 0) {
            Some(rate) if dsd_active && rate > 48_000 => rate,
            _ => 48_000,
        }
    } else {
        preferred_sample_rate
            .filter(|&rate| rate > 0)
            .unwrap_or(48_000)
    };

    #[cfg(feature = "uac2")]
    if will_attempt_usb {
        validate_android_direct_request(Some(requested_sample_rate))?;
    }

    let selected_output_device = select_android_output_device(requested_sample_rate)
        .or_else(|_| {
            // DSD Native and DoP bypass the Oboe stream entirely, so if
            // the byte/carrier rate isn't supported by any PCM device,
            // try a standard rate just to confirm a wired output exists.
            select_android_output_device(48_000)
        })
        .ok();
    let shared_supports_requested_rate = selected_output_device
        .as_ref()
        .map(|device| android_device_supports_sample_rate(device, requested_sample_rate))
        .unwrap_or(false);
    let confirmed_dap_native = allow_dap_native
        && dap_bit_perfect_enabled
        && selected_output_device.as_ref().is_some_and(|device| {
            device_profile.as_ref().is_some_and(|profile| {
                profile.confirmed_bit_perfect
                    && android_device_supports_dap_native_strategy(device.device_type)
            })
        });

    // A raw DSD engine exists only when the caller explicitly negotiated a
    // DSD mode for the active track. Never infer DSD from a PCM output rate:
    // 176.4k/352.8k PCM and DSD decimation share those clocks.
    let dsd_rate = if will_attempt_usb {
        None
    } else if resolved_dsd_mode.is_some() {
        Some(active_dsd_rate.ok_or_else(|| {
            "DSD output mode was requested without an active DSD track rate".to_string()
        })?)
    } else {
        None
    };
    let supports_native_dsd = device_profile
        .as_ref()
        .is_some_and(|p| p.supports_native_dsd);
    #[cfg(feature = "uac2")]
    let usb_strategy = usb_format.map(|format| match format.dsd_transport {
        DsdTransportMode::Native => OutputStrategy::UsbDsdNative,
        DsdTransportMode::DoP => OutputStrategy::DsdDoP,
        DsdTransportMode::None => OutputStrategy::UsbDirect,
    });
    #[cfg(not(feature = "uac2"))]
    let usb_strategy: Option<OutputStrategy> = None;
    if usb_strategy.is_some_and(|strategy| excluded_strategies.contains(&strategy)) {
        return Err("The requested direct USB output strategy is unavailable".to_string());
    }

    let desired_strategy = usb_strategy.unwrap_or_else(|| {
        let track_info = strategy_track_info(requested_sample_rate, dsd_rate, resolved_dsd_mode);
        select_strategy_excluded(
            &track_info,
            &DeviceCaps {
                api_level: None,
                confirmed_dap_native,
                supports_requested_rate: shared_supports_requested_rate,
                supports_native_dsd,
                supports_dop: supports_native_dsd,
                max_dsd_carrier_rate: if supports_native_dsd { 705_600 } else { 0 },
                ..DeviceCaps::default()
            },
            &excluded_strategies,
        )
    });

    // When the resolved DSD output mode is DoP, force DsdDoP on the internal path.
    // DoP is carrier-rate PCM (24-bit) — a DAP can carry it if it plays the carrier
    // rate, regardless of ENCODING_DSD. The strategy scorer ties DoP capability to
    // supports_native_dsd, which incorrectly excludes DAPs that lack ENCODING_DSD
    // but can still pass DoP markers through their HAL/DAC.
    let effective_dsd_mode = resolved_dsd_mode;
    let desired_strategy = if effective_dsd_mode
        == Some(crate::audio::dsd_engine::dsd::DsdOutputMode::Dop)
        && !excluded_strategies.contains(&OutputStrategy::DsdDoP)
    {
        log::info!(
            "[DSD-STRATEGY] Effective DSD mode is DoP; forcing DsdDoP over {:?}",
            desired_strategy
        );
        OutputStrategy::DsdDoP
    } else {
        desired_strategy
    };

    // The USB format was negotiated before engine creation. Internal DSD
    // backends still need their own byte rate or DoP carrier rate.
    match desired_strategy {
        OutputStrategy::DsdNative => {
            if let Some(rate) = dsd_rate {
                let byte_rate = rate.byte_rate();
                log::info!(
                    "[ENGINE] {:?}: overriding rate {} -> {} Hz (byte_rate)",
                    desired_strategy,
                    requested_sample_rate,
                    byte_rate,
                );
                requested_sample_rate = byte_rate;
            }
        }
        OutputStrategy::DsdDoP => {
            if let Some(rate) = dsd_rate {
                let carrier = rate.dop_carrier_rate();
                log::info!(
                    "[ENGINE] DSD DoP: overriding rate {} -> {} Hz (carrier_rate)",
                    requested_sample_rate,
                    carrier,
                );
                requested_sample_rate = carrier;
            }
        }
        _ => {}
    }

    #[cfg(feature = "uac2")]
    let channels = usb_format
        .map(|format| usize::from(format.channels))
        .unwrap_or(ANDROID_DIRECT_CHANNELS);

    #[cfg(not(feature = "uac2"))]
    let channels = ANDROID_DIRECT_CHANNELS;

    // Create finished tracks channel (from audio callback to command thread)
    let (finished_tx, finished_rx) = bounded(32);

    // Create shared data before the output path is opened. If the platform
    // changes the actual stream rate, we reconfigure the processing state
    // before any playback commands are accepted.
    //
    // USB PCM starts with DSP and only switches to passthrough after the
    // clock is verified and the user's USB processing mode allows it.
    let initial_pipeline_mode = match desired_strategy {
        OutputStrategy::DapNative | OutputStrategy::DsdNative => PipelineMode::Passthrough,
        _ => PipelineMode::Dsp,
    };
    // Payload format is fixed for the engine's lifetime: a DSD strategy can
    // only carry its own encoding (native bytes or DoP carrier words), and
    // everything else runs PCM. In-engine DSD respawns (seek/next/requeue)
    // read this instead of inferring an encoding from the pipeline flags.
    let initial_dsd_mode = match desired_strategy {
        OutputStrategy::DsdNative | OutputStrategy::UsbDsdNative => EngineDsdMode::Native,
        OutputStrategy::DsdDoP => EngineDsdMode::Dop,
        _ => EngineDsdMode::Pcm,
    };
    let callback_data = Arc::new(AudioCallbackData::new(
        requested_sample_rate,
        channels,
        finished_tx,
        initial_pipeline_mode,
        initial_dsd_mode,
    ));
    let callback_data_clone = Arc::clone(&callback_data);

    // Create event channel
    let (event_tx, event_rx) = bounded::<AudioEvent>(256);
    let event_tx_clone = event_tx.clone();

    // Create command channel
    let (command_tx, command_rx) = bounded::<AudioCommand>(64);

    // State
    let state = Arc::new(AtomicU8::new(PlaybackState::Idle as u8));
    let state_clone = Arc::clone(&state);

    // Decoders
    let decoders = Arc::new(Mutex::new(Vec::<DecoderHandle>::new()));
    let decoders_clone = Arc::clone(&decoders);

    // Shutdown flag
    let shutdown = Arc::new(AtomicBool::new(false));
    let shutdown_clone = Arc::clone(&shutdown);

    // Callback data for command thread
    let callback_data_for_thread = Arc::clone(&callback_data);

    #[cfg(feature = "uac2")]
    let mut direct_usb_backend = None;

    let mut dsd_native_backend = None;

    // Raw ALSA S32_LE fallback — /dev/snd direct write (EACCES on HiBy).
    let mut pcm_alsa_backend = None;
    let mut dap_alsa_error: Option<String> = None;

    // Native AudioTrack DIRECT — the UAPP mixer-bypass method.
    #[cfg(target_os = "android")]
    let mut audiotrack_backend = None;
    let mut dap_audiotrack_error: Option<String> = None;

    let mut final_sample_rate = requested_sample_rate;
    let mut output_runtime = build_output_runtime_state(
        desired_strategy,
        OutputVerification::verify(requested_sample_rate, requested_sample_rate, false, true),
        false,
        false,
        &excluded_strategies,
    );
    let mut output_signature =
        android_output_signature_for_strategy(desired_strategy, requested_sample_rate);

    #[cfg(feature = "uac2")]
    if let Some(format) = usb_format {
        let raw_dsd = !format.is_pcm();
        let usb_dsd_pcm = direct_usb_decimated_dsd_rate().is_some();
        match create_android_usb_backend(
            Arc::clone(&callback_data_clone),
            event_tx_clone.clone(),
            requested_sample_rate,
        ) {
            Ok(Some(backend)) => {
                let debug_state = android_direct_debug_state();
                if desired_strategy == OutputStrategy::UsbDsdNative {
                    let subslot = debug_state.transport_subslot_size.unwrap_or(0);
                    if !matches!(subslot, 1 | 2 | 4) {
                        return Err(
                            "USB native DSD refused: negotiated subslot is invalid".to_string()
                        );
                    }
                    requested_sample_rate = format.dsd_bit_rate / (8 * u32::from(subslot));
                }
                let actual_sample_rate = debug_state
                    .clock_reported_sample_rate
                    .filter(|&rate| debug_state.clock_verification_passed && rate > 0)
                    .or(debug_state.playback_format_sample_rate)
                    .filter(|&rate| rate > 0)
                    .or(debug_state.requested_playback_sample_rate)
                    .filter(|&rate| rate > 0)
                    .unwrap_or(requested_sample_rate);
                let verification = OutputVerification::verify(
                    requested_sample_rate,
                    actual_sample_rate,
                    true,
                    debug_state.clock_verification_passed,
                );
                if raw_dsd && !verification.bit_perfect {
                    return Err(format!(
                        "USB DSD refused: {}",
                        verification
                            .reason
                            .as_deref()
                            .unwrap_or("carrier/clock not verified")
                    ));
                }

                // ponytail: keep the direct-USB backend even when verification
                // fails or bit-perfect is off. The Pixel USB audio HAL stutters
                // (same path ExoPlayer uses); the app's own UAC2 driver is the
                // only click-free route. bit-perfect + verified => Passthrough;
                // otherwise run the DSP chain over direct USB. The decoder
                // resamples the track to actual_sample_rate, so a rate mismatch
                // stays pitch-correct, just not sample-identical.
                final_sample_rate = actual_sample_rate;
                callback_data.reconfigure_sample_rate(final_sample_rate);
                let volume_only_pipeline = android_direct_volume_only();
                let bit_perfect_pipeline =
                    android_direct_pcm_passthrough() && verification.bit_perfect && !usb_dsd_pcm;
                if raw_dsd {
                    callback_data.set_pipeline_mode(PipelineMode::Dop);
                } else if volume_only_pipeline {
                    callback_data.set_base_pipeline_mode(PipelineMode::VolumeOnly);
                } else if bit_perfect_pipeline {
                    callback_data.set_base_pipeline_mode(PipelineMode::Passthrough);
                } else if let Some(reason) = &verification.reason {
                    log::info!(
                        "[ENGINE] USB direct non-bit-perfect ({}). Keeping direct USB with DSP.",
                        reason
                    );
                }
                output_runtime = build_output_runtime_state(
                    desired_strategy,
                    verification,
                    true,
                    debug_state.clock_verification_passed,
                    &excluded_strategies,
                );
                if usb_dsd_pcm {
                    output_runtime.passthrough_allowed = false;
                    let fold_down = crate::audio::core::dsd_context::current_dsd_source_channels()
                        .is_some_and(|channels| channels > 2);
                    output_runtime.verification_reason = Some(if fold_down {
                        "Multichannel DSD folded to stereo PCM; DSD passthrough unavailable"
                            .to_string()
                    } else {
                        "DSD explicitly converted to PCM; DSD passthrough unavailable".to_string()
                    });
                }
                output_signature = desired_output_signature_for_dsd_mode(
                    Some(final_sample_rate),
                    resolved_dsd_mode,
                );
                direct_usb_backend = Some(backend);
            }
            Ok(None) => {
                if raw_dsd || usb_dsd_pcm {
                    return Err(
                        "USB DSD output unavailable; refusing Android-managed carrier fallback"
                            .to_string(),
                    );
                }
                log::warn!(
                    "[ENGINE] Android direct USB was selected for {} Hz but no backend was created; falling back to Android-managed output",
                    requested_sample_rate
                );
                output_runtime.verification_reason = Some(
                    "USB direct backend was unavailable; Android-managed fallback active"
                        .to_string(),
                );
                output_runtime.strategy = OutputStrategy::ResampledFallback.as_str().to_string();
                output_signature = android_output_signature_for_strategy(
                    OutputStrategy::ResampledFallback,
                    requested_sample_rate,
                );
            }
            Err(error) => {
                // A volume restore refusal is a safety stop, not permission to
                // start Android-managed output at an unrelated system level.
                if error.contains("Failed to restore USB DAC hardware volume before playback") {
                    return Err(error);
                }
                if raw_dsd || usb_dsd_pcm {
                    return Err(format!(
                        "USB DSD output refused (no managed fallback): {}",
                        error
                    ));
                }
                log::warn!(
                    "[ENGINE] Android direct USB init failed: {}. Falling back to Android-managed output.",
                    error
                );
                output_runtime.verification_reason = Some(error);
                output_runtime.strategy = OutputStrategy::ResampledFallback.as_str().to_string();
                output_signature = android_output_signature_for_strategy(
                    OutputStrategy::ResampledFallback,
                    requested_sample_rate,
                );
            }
        }
    }

    // DSD Native: ALSA direct only; on failure map to DoP via audio_api.rs.
    #[cfg(target_os = "android")]
    if desired_strategy == OutputStrategy::DsdNative && direct_usb_backend.is_none() {
        match crate::audio::dsd_native_backend::DsdNativeBackend::start(
            Arc::clone(&callback_data_clone),
            event_tx_clone.clone(),
            requested_sample_rate,
            channels,
        ) {
            Ok(backend) => {
                log::info!(
                    "[ENGINE] DSD Native backend created at {} Hz (via {})",
                    requested_sample_rate,
                    backend.transport_name()
                );
                crate::audio::core::dsd_context::clear_dsd_native_failure();
                final_sample_rate = requested_sample_rate;
                callback_data.reconfigure_sample_rate(final_sample_rate);
                callback_data.set_pipeline_mode(PipelineMode::Dop);
                output_runtime = build_output_runtime_state(
                    OutputStrategy::DsdNative,
                    OutputVerification::verify(
                        requested_sample_rate,
                        requested_sample_rate,
                        true,
                        true,
                    ),
                    false,
                    false,
                    &excluded_strategies,
                );
                output_signature = android_output_signature_for_strategy(
                    OutputStrategy::DsdNative,
                    requested_sample_rate,
                );
                dsd_native_backend = Some(backend);
            }
            Err(error) => {
                log::warn!(
                    "[ENGINE] DSD Native init failed (ALSA + ENCODING_DSD): {}. Will fall back to DoP/PCM.",
                    error
                );
                return Err(format!("DSD_NATIVE_FALLBACK:{}", error));
            }
        }
    }

    // DapNative PCM: mixer-bypassing direct paths first, managed fallback last.
    #[cfg(target_os = "android")]
    if desired_strategy == OutputStrategy::DapNative
        && dap_bit_perfect_enabled
        && direct_usb_backend.is_none()
        && dsd_native_backend.is_none()
    {
        match crate::audio::audiotrack_direct::AudioTrackDirectBackend::start(
            Arc::clone(&callback_data_clone),
            event_tx_clone.clone(),
            requested_sample_rate,
            channels,
        ) {
            Ok(backend) => {
                log::info!(
                    "[ENGINE] DAP native PCM via AudioTrack DIRECT at {} Hz — mixer bypassed",
                    requested_sample_rate
                );
                final_sample_rate = requested_sample_rate;
                callback_data.reconfigure_sample_rate(final_sample_rate);
                callback_data.set_pipeline_mode(PipelineMode::Passthrough);
                output_runtime = build_output_runtime_state(
                    OutputStrategy::DapNative,
                    OutputVerification::verify(
                        requested_sample_rate,
                        requested_sample_rate,
                        true,
                        true,
                    ),
                    false,
                    false,
                    &excluded_strategies,
                );
                output_signature = format!("android-direct:dap-native:{}", requested_sample_rate);
                audiotrack_backend = Some(backend);
            }
            Err(error) => {
                log::info!(
                    "[ENGINE] DAP native AudioTrack DIRECT unavailable ({}). Trying ALSA direct.",
                    error
                );
                dap_audiotrack_error = Some(error);
            }
        }
    }

    #[cfg(target_os = "android")]
    if desired_strategy == OutputStrategy::DapNative
        && dap_bit_perfect_enabled
        && direct_usb_backend.is_none()
        && dsd_native_backend.is_none()
        && audiotrack_backend.is_none()
    {
        match crate::audio::dsd_native_backend::PcmAlsaBackend::start(
            Arc::clone(&callback_data_clone),
            event_tx_clone.clone(),
            requested_sample_rate,
            channels,
        ) {
            Ok(backend) => {
                log::info!(
                    "[ENGINE] DAP native PCM via ALSA direct at {} Hz — AudioFlinger bypassed",
                    requested_sample_rate
                );
                final_sample_rate = requested_sample_rate;
                callback_data.reconfigure_sample_rate(final_sample_rate);
                callback_data.set_pipeline_mode(PipelineMode::Passthrough);
                output_runtime = build_output_runtime_state(
                    OutputStrategy::DapNative,
                    OutputVerification::verify(
                        requested_sample_rate,
                        requested_sample_rate,
                        true,
                        true,
                    ),
                    false,
                    false,
                    &excluded_strategies,
                );
                output_signature = format!("android-alsa:dap-native:{}", requested_sample_rate);
                pcm_alsa_backend = Some(backend);
            }
            Err(error) => {
                log::info!(
                    "[ENGINE] DAP native ALSA direct unavailable ({}). Using Android-managed output.",
                    error
                );
                dap_alsa_error = Some(error);
            }
        }
    }

    let mut managed_stream = None;
    // Hoisted so the audio thread can reopen the managed Oboe stream with the
    // same parameters after an interruption (preserving the playback position).
    let mut managed_prefer_exclusive = false;
    let mut managed_use_integer = false;
    #[cfg(feature = "uac2")]
    #[cfg(target_os = "android")]
    let use_managed_fallback = direct_usb_backend.is_none()
        && dsd_native_backend.is_none()
        && pcm_alsa_backend.is_none()
        && audiotrack_backend.is_none();
    #[cfg(feature = "uac2")]
    #[cfg(not(target_os = "android"))]
    let use_managed_fallback = direct_usb_backend.is_none() && dsd_native_backend.is_none();
    #[cfg(not(feature = "uac2"))]
    #[cfg(target_os = "android")]
    let use_managed_fallback =
        dsd_native_backend.is_none() && pcm_alsa_backend.is_none() && audiotrack_backend.is_none();
    #[cfg(not(feature = "uac2"))]
    #[cfg(not(target_os = "android"))]
    let use_managed_fallback = dsd_native_backend.is_none();

    if use_managed_fallback {
        let desired_shared_strategy = if desired_strategy == OutputStrategy::UsbDirect
            || desired_strategy == OutputStrategy::UsbDsdNative
        {
            OutputStrategy::ResampledFallback
        } else {
            desired_strategy
        };
        managed_prefer_exclusive = dap_bit_perfect_enabled
            && device_profile.as_ref().is_some_and(|p| p.is_dap())
            && !will_attempt_usb;
        let is_dsd_dop = matches!(
            resolved_dsd_mode,
            Some(crate::audio::dsd_engine::dsd::DsdOutputMode::Dop)
        ) && matches!(desired_shared_strategy, OutputStrategy::DsdDoP);
        managed_use_integer = is_dsd_dop || desired_shared_strategy.is_dsd();
        let managed = open_android_output_stream(
            Arc::clone(&callback_data_clone),
            event_tx_clone.clone(),
            requested_sample_rate,
            managed_prefer_exclusive,
            managed_use_integer,
            audio_api_pref,
        )?;
        // Bit-perfect requires Exclusive: Shared goes through the mixer,
        // which silently resamples to the primary rate on many DAPs.
        let route_verified = match desired_shared_strategy {
            OutputStrategy::DapNative => managed.active_sharing != "shared",
            OutputStrategy::DsdDoP => {
                managed.active_sharing != "shared" && managed.sample_format == "i32"
            }
            _ => true,
        };
        let verification = OutputVerification::verify(
            requested_sample_rate,
            managed.actual_sample_rate,
            desired_shared_strategy.requests_passthrough(),
            route_verified,
        );
        let resolved_shared_strategy = verification.resolved_strategy(desired_shared_strategy);
        final_sample_rate = managed.actual_sample_rate;
        callback_data.reconfigure_sample_rate(final_sample_rate);
        if verification.bit_perfect && !dap_force_dsp {
            callback_data.set_pipeline_mode(PipelineMode::Passthrough);
        } else {
            callback_data.set_pipeline_mode(PipelineMode::Dsp);
        }
        if is_dsd_dop {
            callback_data.set_pipeline_mode(PipelineMode::Dop);
        }
        output_runtime = build_output_runtime_state(
            desired_shared_strategy,
            verification,
            false,
            false,
            &excluded_strategies,
        );
        output_runtime.active_audio_api = Some(managed.active_audio_api.to_string());
        if desired_shared_strategy == OutputStrategy::DapNative {
            let alsa_note = dap_alsa_error
                .as_deref()
                .map(|e| format!("; ALSA direct: {}", e))
                .unwrap_or_default();
            let audiotrack_note = dap_audiotrack_error
                .as_deref()
                .map(|e| format!("; AudioTrack direct: {}", e))
                .unwrap_or_default();
            let exclusive_note = managed
                .exclusive_error
                .as_deref()
                .map(|e| format!("; exclusive attempts: {}", e))
                .unwrap_or_default();
            output_runtime.verification_reason = Some(format!(
                "managed stream sharing={} pcm={} at {} Hz{}{}{}",
                managed.active_sharing,
                managed.sample_format,
                managed.actual_sample_rate,
                audiotrack_note,
                alsa_note,
                exclusive_note
            ));
        }
        // Verified-exclusive DapNative rides the HAL direct_pcm profile
        // (mixer bypass); give it its own signature so reuse + diagnostics
        // can tell it apart from the shared/mixer path.
        output_signature = if desired_shared_strategy == OutputStrategy::DapNative
            && resolved_shared_strategy == OutputStrategy::DapNative
            && managed.active_sharing == "exclusive"
        {
            format!("android-direct:dap-native:{}", requested_sample_rate)
        } else {
            android_output_signature_for_strategy(resolved_shared_strategy, requested_sample_rate)
        };
        managed_stream = Some(managed);
    }

    log::info!(
        "[ENGINE] requested_rate_hz={} actual_rate_hz={} strategy={} resampler_active={} passthrough_allowed={} channels={} dap_profile={:?} audio_api_pref={} active_audio_api={:?} sharing={}",
        requested_sample_rate,
        final_sample_rate,
        output_runtime.strategy,
        output_runtime.resampler_active,
        output_runtime.passthrough_allowed,
        channels,
        device_profile.as_ref().map(|profile| &profile.kind),
        audio_api_pref.as_str(),
        output_runtime.active_audio_api,
        managed_stream.as_ref().map(|s| s.active_sharing).unwrap_or("n/a"),
    );

    // Spawn the audio thread (which owns the Oboe stream)
    let audio_thread = thread::Builder::new()
        .name("audio-engine".to_string())
        .spawn(move || {
            let event_tx_panic = event_tx.clone();
            // Body stays at original indentation; wrapping it just to re-indent
            // 130 lines would churn the diff.
            let thread_body = std::panic::AssertUnwindSafe(move || {
                #[cfg(feature = "uac2")]
                let mut direct_usb_backend = direct_usb_backend;
                let mut dsd_native_backend = dsd_native_backend;
                let mut pcm_alsa_backend = pcm_alsa_backend;
                #[cfg(target_os = "android")]
                let mut audiotrack_backend = audiotrack_backend;
                let mut managed_stream = managed_stream;

                #[cfg(feature = "uac2")]
                if direct_usb_backend.is_some() {
                    command_processing_loop(
                        command_rx,
                        finished_rx,
                        event_tx,
                        callback_data_for_thread,
                        state_clone,
                        decoders_clone,
                        final_sample_rate,
                        shutdown_clone,
                        None,
                    );

                    if let Some(mut backend) = direct_usb_backend.take() {
                        let _ = backend.stop();
                    }
                    return;
                }

                #[cfg(target_os = "android")]
                if dsd_native_backend.is_some() {
                    command_processing_loop(
                        command_rx,
                        finished_rx,
                        event_tx,
                        callback_data_for_thread,
                        state_clone,
                        decoders_clone,
                        final_sample_rate,
                        shutdown_clone,
                        None,
                    );

                    if let Some(mut backend) = dsd_native_backend.take() {
                        backend.stop();
                    }
                    return;
                }
                #[cfg(not(target_os = "android"))]
                let _ = dsd_native_backend;

                #[cfg(target_os = "android")]
                if audiotrack_backend.is_some() {
                    command_processing_loop(
                        command_rx,
                        finished_rx,
                        event_tx,
                        callback_data_for_thread,
                        state_clone,
                        decoders_clone,
                        final_sample_rate,
                        shutdown_clone,
                        None,
                    );

                    if let Some(mut backend) = audiotrack_backend.take() {
                        backend.stop();
                    }
                    return;
                }

                #[cfg(target_os = "android")]
                if pcm_alsa_backend.is_some() {
                    command_processing_loop(
                        command_rx,
                        finished_rx,
                        event_tx,
                        callback_data_for_thread,
                        state_clone,
                        decoders_clone,
                        final_sample_rate,
                        shutdown_clone,
                        None,
                    );

                    if let Some(mut backend) = pcm_alsa_backend.take() {
                        backend.stop();
                    }
                    return;
                }
                #[cfg(not(target_os = "android"))]
                let _ = pcm_alsa_backend;

                let mut supervisor = match managed_stream.take() {
                    Some(stream) => ManagedStreamSupervisor::new(
                        stream,
                        Arc::clone(&callback_data_for_thread),
                        event_tx.clone(),
                        final_sample_rate,
                        managed_prefer_exclusive,
                        managed_use_integer,
                        audio_api_pref,
                    ),
                    None => {
                        let _ = event_tx.try_send(AudioEvent::Error {
                            message: "No Android managed output stream was prepared".to_string(),
                        });
                        return;
                    }
                };

                command_processing_loop(
                    command_rx,
                    finished_rx,
                    event_tx,
                    callback_data_for_thread,
                    state_clone,
                    decoders_clone,
                    final_sample_rate,
                    shutdown_clone,
                    Some(&mut supervisor),
                );

                supervisor.stop();
            });
            report_thread_panic(&event_tx_panic, std::panic::catch_unwind(thread_body));
        });

    let audio_thread = audio_thread.map_err(|e| format!("Failed to spawn audio thread: {}", e))?;

    Ok(AudioEngineHandle {
        callback_data,
        command_tx,
        event_rx,
        state,
        sample_rate: final_sample_rate,
        channels,
        output_signature,
        output_runtime,
        audio_api_pref,
        decoders,
        shutdown,
        _audio_thread: parking_lot::Mutex::new(Some(audio_thread)),
    })
}

/// Prefix shared by every "the engine silently stopped producing audio"
/// event. `player_service.dart` matches this exact phrase to revive the
/// engine and, after repeats, fall back to the Android player; keep the two
/// in sync. Not cfg-gated so host tests can assert the marker.
fn audio_output_lost_message(detail: &str) -> String {
    format!("Audio engine output lost: {}", detail)
}

#[cfg(target_os = "android")]
fn report_oboe_callback_failure(
    event_tx: &Sender<AudioEvent>,
    reported: &mut bool,
    detail: String,
) {
    if *reported {
        return;
    }
    *reported = true;
    let message = audio_output_lost_message(&format!(
        "Android managed output callback failure: {} (output silenced)",
        detail
    ));
    log::error!("{}", message);
    let _ = event_tx.try_send(AudioEvent::Error { message });
}

/// Render one device callback in bounded, frame-aligned chunks.
///
/// Bluetooth mixers can hand out bursts far larger than any sane app-side
/// scratch buffer (e.g. 26,490 frames vs a 16,384-frame capacity). Silencing
/// the whole burst kills playback; instead each chunk runs a full
/// `audio_callback`, so DSP, crossfade and speed state plus the DoP marker
/// phase advance exactly as if the device had issued several smaller
/// callbacks. Chunks never exceed the scratch capacity or the internal mix
/// buffer capacity (`max_frames_per_chunk`), so the crossfade/speed scratch
/// buffers stay in range. No allocation happens on this path.
///
/// `render` fills one chunk of `frames * ANDROID_DIRECT_CHANNELS` samples and
/// `write_chunk(start_frame, frames, chunk)` copies it to the device buffer.
/// Returns `(chunks_rendered, panicked)`.
#[cfg(any(target_os = "android", test))]
fn render_managed_burst<F, W>(
    scratch: &mut [f32],
    total_frames: usize,
    max_frames_per_chunk: usize,
    mut render: F,
    mut write_chunk: W,
) -> (usize, bool)
where
    F: FnMut(&mut [f32]),
    W: FnMut(usize, usize, &[f32]),
{
    let frames_per_chunk = (scratch.len() / ANDROID_DIRECT_CHANNELS)
        .min(max_frames_per_chunk.max(1))
        .max(1);
    let chunks = std::cell::Cell::new(0usize);

    let panicked = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| {
        let mut start = 0usize;
        while start < total_frames {
            let frames = (total_frames - start).min(frames_per_chunk);
            let samples = frames * ANDROID_DIRECT_CHANNELS;
            let chunk = &mut scratch[..samples];
            render(chunk);
            write_chunk(start, frames, chunk);
            chunks.set(chunks.get() + 1);
            start += frames;
        }
    }))
    .is_err();

    (chunks.get(), panicked)
}

#[cfg(target_os = "android")]
struct AndroidOutputCallbackF32 {
    callback_data: Arc<AudioCallbackData>,
    event_tx: Sender<AudioEvent>,
    scratch: Vec<f32>,
    failure_reported: bool,
}

#[cfg(target_os = "android")]
impl AndroidOutputCallbackF32 {
    fn new(callback_data: Arc<AudioCallbackData>, event_tx: Sender<AudioEvent>) -> Self {
        Self {
            callback_data,
            event_tx,
            scratch: vec![0.0; ANDROID_DIRECT_SCRATCH_SAMPLES],
            failure_reported: false,
        }
    }
}

#[cfg(target_os = "android")]
impl AudioOutputCallback for AndroidOutputCallbackF32 {
    type FrameType = (f32, Stereo);

    fn on_error_before_close(
        &mut self,
        audio_stream: &mut dyn AudioOutputStreamSafe,
        error: oboe::Error,
    ) {
        dev_eprintln!(
            "Android managed output error before close: {:?} (device_id={}, sample_rate={} Hz, sharing={:?}, api={:?})",
            error,
            audio_stream.get_device_id(),
            audio_stream.get_sample_rate(),
            audio_stream.get_sharing_mode(),
            audio_stream.get_audio_api(),
        );
    }

    fn on_error_after_close(
        &mut self,
        audio_stream: &mut dyn AudioOutputStreamSafe,
        error: oboe::Error,
    ) {
        dev_eprintln!(
            "Android managed output error after close: {:?} (device_id={}, sample_rate={} Hz, sharing={:?}, api={:?})",
            error,
            audio_stream.get_device_id(),
            audio_stream.get_sample_rate(),
            audio_stream.get_sharing_mode(),
            audio_stream.get_audio_api(),
        );
        self.callback_data.request_stream_restart();
    }

    fn on_audio_ready(
        &mut self,
        _audio_stream: &mut dyn AudioOutputStreamSafe,
        audio_data: &mut [(f32, f32)],
    ) -> DataCallbackResult {
        let callback_started = std::time::Instant::now();
        let total_frames = audio_data.len();
        let callback_data = &self.callback_data;
        let event_tx = &self.event_tx;
        let (chunks, panicked) = render_managed_burst(
            &mut self.scratch,
            total_frames,
            callback_data.dsp_burst_frames_cap(),
            |chunk| audio_callback(chunk, callback_data, event_tx),
            |start, frames, chunk| {
                for (frame_index, frame) in audio_data[start..start + frames].iter_mut().enumerate()
                {
                    let sample_index = frame_index * ANDROID_DIRECT_CHANNELS;
                    *frame = (chunk[sample_index], chunk[sample_index + 1]);
                }
            },
        );
        callback_data.note_managed_callback(
            total_frames,
            callback_started.elapsed(),
            _audio_stream.get_sample_rate().max(0) as u32,
        );
        callback_data.note_oboe_burst(total_frames, chunks);

        if panicked {
            report_oboe_callback_failure(
                &self.event_tx,
                &mut self.failure_reported,
                format!(
                    "audio callback panicked for a {} frame buffer",
                    total_frames
                ),
            );
            audio_data.fill((0.0, 0.0));
        }

        DataCallbackResult::Continue
    }
}

/// Integer callback for DoP / native DSD transport over AAudio I32.
/// Reads f32 samples from the decoder pipeline, extracts the raw bit
/// patterns (which carry DoP markers / DSD bytes), and writes them as
/// i32 to the AAudio HAL. No gain, format conversion, or DSP is applied.
#[cfg(target_os = "android")]
struct AndroidOutputCallbackI32 {
    callback_data: Arc<AudioCallbackData>,
    event_tx: Sender<AudioEvent>,
    scratch: Vec<f32>,
    failure_reported: bool,
}

#[cfg(target_os = "android")]
impl AndroidOutputCallbackI32 {
    fn new(callback_data: Arc<AudioCallbackData>, event_tx: Sender<AudioEvent>) -> Self {
        Self {
            callback_data,
            event_tx,
            scratch: vec![0.0; ANDROID_DIRECT_SCRATCH_SAMPLES],
            failure_reported: false,
        }
    }
}

#[cfg(target_os = "android")]
impl AudioOutputCallback for AndroidOutputCallbackI32 {
    type FrameType = (i32, Stereo);

    fn on_error_before_close(
        &mut self,
        audio_stream: &mut dyn AudioOutputStreamSafe,
        error: oboe::Error,
    ) {
        dev_eprintln!(
            "Android managed i32 output error before close: {:?} (device_id={}, sample_rate={} Hz, sharing={:?}, api={:?})",
            error,
            audio_stream.get_device_id(),
            audio_stream.get_sample_rate(),
            audio_stream.get_sharing_mode(),
            audio_stream.get_audio_api(),
        );
    }

    fn on_error_after_close(
        &mut self,
        audio_stream: &mut dyn AudioOutputStreamSafe,
        error: oboe::Error,
    ) {
        dev_eprintln!(
            "Android managed i32 output error after close: {:?} (device_id={}, sample_rate={} Hz, sharing={:?}, api={:?})",
            error,
            audio_stream.get_device_id(),
            audio_stream.get_sample_rate(),
            audio_stream.get_sharing_mode(),
            audio_stream.get_audio_api(),
        );
        self.callback_data.request_stream_restart();
    }

    fn on_audio_ready(
        &mut self,
        _audio_stream: &mut dyn AudioOutputStreamSafe,
        audio_data: &mut [(i32, i32)],
    ) -> DataCallbackResult {
        let callback_started = std::time::Instant::now();
        let total_frames = audio_data.len();
        let callback_data = &self.callback_data;
        let event_tx = &self.event_tx;
        let (chunks, panicked) = render_managed_burst(
            &mut self.scratch,
            total_frames,
            callback_data.dsp_burst_frames_cap(),
            |chunk| audio_callback(chunk, callback_data, event_tx),
            |start, frames, chunk| {
                for (frame_index, frame) in audio_data[start..start + frames].iter_mut().enumerate()
                {
                    let sample_index = frame_index * ANDROID_DIRECT_CHANNELS;
                    *frame = (
                        chunk[sample_index].to_bits() as i32,
                        chunk[sample_index + 1].to_bits() as i32,
                    );
                }
            },
        );
        callback_data.note_managed_callback(
            total_frames,
            callback_started.elapsed(),
            _audio_stream.get_sample_rate().max(0) as u32,
        );
        callback_data.note_oboe_burst(total_frames, chunks);

        if panicked {
            report_oboe_callback_failure(
                &self.event_tx,
                &mut self.failure_reported,
                format!(
                    "audio callback panicked for a {} frame buffer",
                    total_frames
                ),
            );
            audio_data.fill((0, 0));
        }

        DataCallbackResult::Continue
    }
}

/// Linear PCM i32 callback for direct-PCM output (UAPP-proven on HiBy R4).
#[cfg(target_os = "android")]
struct AndroidOutputCallbackI32Pcm {
    callback_data: Arc<AudioCallbackData>,
    event_tx: Sender<AudioEvent>,
    scratch: Vec<f32>,
    failure_reported: bool,
}

#[cfg(target_os = "android")]
impl AndroidOutputCallbackI32Pcm {
    fn new(callback_data: Arc<AudioCallbackData>, event_tx: Sender<AudioEvent>) -> Self {
        Self {
            callback_data,
            event_tx,
            scratch: vec![0.0; ANDROID_DIRECT_SCRATCH_SAMPLES],
            failure_reported: false,
        }
    }
}

#[cfg(target_os = "android")]
fn f32_to_i32(sample: f32) -> i32 {
    // `as` saturates; the clamp only pins +2^31 (not representable) to i32::MAX.
    let scaled = (sample * 2_147_483_648.0f32).round();
    if scaled >= 2_147_483_648.0f32 {
        i32::MAX
    } else {
        scaled as i32
    }
}

#[cfg(target_os = "android")]
impl AudioOutputCallback for AndroidOutputCallbackI32Pcm {
    type FrameType = (i32, Stereo);

    fn on_error_before_close(
        &mut self,
        audio_stream: &mut dyn AudioOutputStreamSafe,
        error: oboe::Error,
    ) {
        dev_eprintln!(
            "Android managed pcm-i32 output error before close: {:?} (device_id={}, sample_rate={} Hz, sharing={:?}, api={:?})",
            error,
            audio_stream.get_device_id(),
            audio_stream.get_sample_rate(),
            audio_stream.get_sharing_mode(),
            audio_stream.get_audio_api(),
        );
    }

    fn on_error_after_close(
        &mut self,
        audio_stream: &mut dyn AudioOutputStreamSafe,
        error: oboe::Error,
    ) {
        dev_eprintln!(
            "Android managed pcm-i32 output error after close: {:?} (device_id={}, sample_rate={} Hz, sharing={:?}, api={:?})",
            error,
            audio_stream.get_device_id(),
            audio_stream.get_sample_rate(),
            audio_stream.get_sharing_mode(),
            audio_stream.get_audio_api(),
        );
        self.callback_data.request_stream_restart();
    }

    fn on_audio_ready(
        &mut self,
        _audio_stream: &mut dyn AudioOutputStreamSafe,
        audio_data: &mut [(i32, i32)],
    ) -> DataCallbackResult {
        let callback_started = std::time::Instant::now();
        let total_frames = audio_data.len();
        let callback_data = &self.callback_data;
        let event_tx = &self.event_tx;
        let (chunks, panicked) = render_managed_burst(
            &mut self.scratch,
            total_frames,
            callback_data.dsp_burst_frames_cap(),
            |chunk| audio_callback(chunk, callback_data, event_tx),
            |start, frames, chunk| {
                for (frame_index, frame) in audio_data[start..start + frames].iter_mut().enumerate()
                {
                    let sample_index = frame_index * ANDROID_DIRECT_CHANNELS;
                    *frame = (
                        f32_to_i32(chunk[sample_index]),
                        f32_to_i32(chunk[sample_index + 1]),
                    );
                }
            },
        );
        callback_data.note_managed_callback(
            total_frames,
            callback_started.elapsed(),
            _audio_stream.get_sample_rate().max(0) as u32,
        );
        callback_data.note_oboe_burst(total_frames, chunks);

        if panicked {
            report_oboe_callback_failure(
                &self.event_tx,
                &mut self.failure_reported,
                format!(
                    "audio callback panicked for a {} frame buffer",
                    total_frames
                ),
            );
            audio_data.fill((0, 0));
        }

        DataCallbackResult::Continue
    }
}

/// Integer i16 callback for exclusive direct-PCM (PCM_16-only direct profiles).
#[cfg(target_os = "android")]
struct AndroidOutputCallbackI16 {
    callback_data: Arc<AudioCallbackData>,
    event_tx: Sender<AudioEvent>,
    scratch: Vec<f32>,
    failure_reported: bool,
}

#[cfg(target_os = "android")]
impl AndroidOutputCallbackI16 {
    fn new(callback_data: Arc<AudioCallbackData>, event_tx: Sender<AudioEvent>) -> Self {
        Self {
            callback_data,
            event_tx,
            scratch: vec![0.0; ANDROID_DIRECT_SCRATCH_SAMPLES],
            failure_reported: false,
        }
    }
}

#[cfg(target_os = "android")]
fn f32_to_i16(sample: f32) -> i16 {
    (sample * 32768.0).round().clamp(-32768.0, 32767.0) as i16
}

#[cfg(target_os = "android")]
impl AudioOutputCallback for AndroidOutputCallbackI16 {
    type FrameType = (i16, Stereo);

    fn on_error_before_close(
        &mut self,
        audio_stream: &mut dyn AudioOutputStreamSafe,
        error: oboe::Error,
    ) {
        dev_eprintln!(
            "Android managed i16 output error before close: {:?} (device_id={}, sample_rate={} Hz, sharing={:?}, api={:?})",
            error,
            audio_stream.get_device_id(),
            audio_stream.get_sample_rate(),
            audio_stream.get_sharing_mode(),
            audio_stream.get_audio_api(),
        );
    }

    fn on_error_after_close(
        &mut self,
        audio_stream: &mut dyn AudioOutputStreamSafe,
        error: oboe::Error,
    ) {
        dev_eprintln!(
            "Android managed i16 output error after close: {:?} (device_id={}, sample_rate={} Hz, sharing={:?}, api={:?})",
            error,
            audio_stream.get_device_id(),
            audio_stream.get_sample_rate(),
            audio_stream.get_sharing_mode(),
            audio_stream.get_audio_api(),
        );
        self.callback_data.request_stream_restart();
    }

    fn on_audio_ready(
        &mut self,
        _audio_stream: &mut dyn AudioOutputStreamSafe,
        audio_data: &mut [(i16, i16)],
    ) -> DataCallbackResult {
        let callback_started = std::time::Instant::now();
        let total_frames = audio_data.len();
        let callback_data = &self.callback_data;
        let event_tx = &self.event_tx;
        let (chunks, panicked) = render_managed_burst(
            &mut self.scratch,
            total_frames,
            callback_data.dsp_burst_frames_cap(),
            |chunk| audio_callback(chunk, callback_data, event_tx),
            |start, frames, chunk| {
                for (frame_index, frame) in audio_data[start..start + frames].iter_mut().enumerate()
                {
                    let sample_index = frame_index * ANDROID_DIRECT_CHANNELS;
                    *frame = (
                        f32_to_i16(chunk[sample_index]),
                        f32_to_i16(chunk[sample_index + 1]),
                    );
                }
            },
        );
        callback_data.note_managed_callback(
            total_frames,
            callback_started.elapsed(),
            _audio_stream.get_sample_rate().max(0) as u32,
        );
        callback_data.note_oboe_burst(total_frames, chunks);

        if panicked {
            report_oboe_callback_failure(
                &self.event_tx,
                &mut self.failure_reported,
                format!(
                    "audio callback panicked for a {} frame buffer",
                    total_frames
                ),
            );
            audio_data.fill((0, 0));
        }

        DataCallbackResult::Continue
    }
}

/// PCM payload variants tried by the managed open loop hunting a direct output.
#[cfg(target_os = "android")]
#[derive(Clone, Copy, PartialEq, Eq)]
enum ManagedPcmFormat {
    S32,
    S16,
    F32,
}

#[cfg(target_os = "android")]
impl ManagedPcmFormat {
    fn label(self) -> &'static str {
        match self {
            ManagedPcmFormat::S32 => "pcm-i32",
            ManagedPcmFormat::S16 => "i16",
            ManagedPcmFormat::F32 => "f32",
        }
    }
}

#[cfg(target_os = "android")]
fn open_android_output_stream(
    callback_data: Arc<AudioCallbackData>,
    event_tx: Sender<AudioEvent>,
    target_sample_rate: u32,
    prefer_exclusive: bool,
    use_integer_format: bool,
    audio_api_pref: AudioApiPreference,
) -> Result<AndroidManagedStream, String> {
    let selected_device = select_android_output_device(target_sample_rate)?;
    let is_bluetooth = matches!(
        selected_device.device_type,
        AudioDeviceType::BluetoothA2DP
            | AudioDeviceType::BluetoothSCO
            | AudioDeviceType::BleBroadcast
            | AudioDeviceType::BleCentral
            | AudioDeviceType::BleCentralBroadcast
            | AudioDeviceType::BleHearingAid
            | AudioDeviceType::BleHeadset
            | AudioDeviceType::BleSpeaker
            | AudioDeviceType::HearingAid
    );
    let bit_perfect_route = prefer_exclusive && !is_bluetooth;
    let frames_per_callback = if is_bluetooth {
        0
    } else {
        android_frames_per_callback(target_sample_rate)
    };
    let sharing_modes: &[SharingMode] = if prefer_exclusive && !is_bluetooth {
        &[SharingMode::Exclusive, SharingMode::Shared]
    } else {
        &[SharingMode::Shared]
    };
    let attempts: Vec<AudioApi> = audio_api_attempts(audio_api_pref, is_bluetooth);
    let performance_mode = if is_bluetooth {
        PerformanceMode::None
    } else {
        PerformanceMode::LowLatency
    };

    let mut last_error = None;
    let mut fallback_kind = None;
    let mut fallback_rate = 0u32;
    let mut fallback_api: Option<&'static str> = None;
    let mut fallback_sharing: Option<&'static str> = None;
    let mut fallback_format: Option<&'static str> = None;
    let mut exclusive_notes: Vec<String> = Vec::new();

    for &sharing_mode in sharing_modes {
        for &audio_api in &attempts {
            // On a bit-perfect route we try integer formats before f32 when
            // requesting Exclusive: the HiBy R4 only grants a direct
            // (mixer-bypassing) output to a PCM_32 request at the native
            // rate — exactly how UAPP does it — with i16 as a second chance
            // for PCM_16-only HALs.
            let try_formats: &[ManagedPcmFormat] = if bit_perfect_route
                && !use_integer_format
                && sharing_mode == SharingMode::Exclusive
            {
                &[
                    ManagedPcmFormat::S32,
                    ManagedPcmFormat::S16,
                    ManagedPcmFormat::F32,
                ]
            } else {
                &[ManagedPcmFormat::F32]
            };
            for &attempt_fmt in try_formats {
                let result: Result<AndroidManagedStreamKind, String> = if use_integer_format {
                    let builder = oboe::AudioStreamBuilder::default()
                        .set_stereo()
                        .set_format::<i32>()
                        .set_sample_rate(target_sample_rate as i32)
                        .set_frames_per_callback(frames_per_callback)
                        .set_sharing_mode(sharing_mode)
                        .set_performance_mode(performance_mode)
                        .set_usage(Usage::Media)
                        .set_content_type(ContentType::Music)
                        .set_channel_conversion_allowed(false)
                        .set_format_conversion_allowed(false)
                        .set_sample_rate_conversion_quality(SampleRateConversionQuality::None)
                        .set_audio_api(audio_api);

                    let builder = if bit_perfect_route {
                        builder.set_device_id(selected_device.id)
                    } else {
                        builder
                    };

                    match builder
                        .set_callback(AndroidOutputCallbackI32::new(
                            Arc::clone(&callback_data),
                            event_tx.clone(),
                        ))
                        .open_stream()
                    {
                        Ok(stream) => Ok(AndroidManagedStreamKind::I32(stream)),
                        Err(error) => Err(format!(
                            "{} {} open failed on '{}' (id {}, type {:?}): {}",
                            audio_api_label(audio_api),
                            sharing_label(sharing_mode),
                            selected_device.product_name,
                            selected_device.id,
                            selected_device.device_type,
                            error
                        )),
                    }
                } else if attempt_fmt == ManagedPcmFormat::S32 {
                    // UAPP-style direct request: PCM_32 + DIRECT flag only.
                    // LowLatency tacks FAST onto the flags and breaks the
                    // direct_pcm profile match, so this attempt must keep
                    // PerformanceMode::None.
                    let builder = oboe::AudioStreamBuilder::default()
                        .set_stereo()
                        .set_format::<i32>()
                        .set_sample_rate(target_sample_rate as i32)
                        .set_frames_per_callback(frames_per_callback)
                        .set_sharing_mode(sharing_mode)
                        .set_performance_mode(PerformanceMode::None)
                        .set_usage(Usage::Media)
                        .set_content_type(ContentType::Music)
                        .set_channel_conversion_allowed(false)
                        .set_format_conversion_allowed(false)
                        .set_sample_rate_conversion_quality(SampleRateConversionQuality::None)
                        .set_audio_api(audio_api)
                        .set_device_id(selected_device.id);

                    match builder
                        .set_callback(AndroidOutputCallbackI32Pcm::new(
                            Arc::clone(&callback_data),
                            event_tx.clone(),
                        ))
                        .open_stream()
                    {
                        Ok(stream) => Ok(AndroidManagedStreamKind::I32Pcm(stream)),
                        Err(error) => Err(format!(
                            "{} {} pcm-i32 open failed on '{}' (id {}, type {:?}): {}",
                            audio_api_label(audio_api),
                            sharing_label(sharing_mode),
                            selected_device.product_name,
                            selected_device.id,
                            selected_device.device_type,
                            error
                        )),
                    }
                } else if attempt_fmt == ManagedPcmFormat::S16 {
                    let builder = oboe::AudioStreamBuilder::default()
                        .set_stereo()
                        .set_format::<i16>()
                        .set_sample_rate(target_sample_rate as i32)
                        .set_frames_per_callback(frames_per_callback)
                        .set_sharing_mode(sharing_mode)
                        .set_performance_mode(performance_mode)
                        .set_usage(Usage::Media)
                        .set_content_type(ContentType::Music)
                        .set_channel_conversion_allowed(false)
                        .set_format_conversion_allowed(false)
                        .set_sample_rate_conversion_quality(SampleRateConversionQuality::None)
                        .set_audio_api(audio_api)
                        .set_device_id(selected_device.id);

                    match builder
                        .set_callback(AndroidOutputCallbackI16::new(
                            Arc::clone(&callback_data),
                            event_tx.clone(),
                        ))
                        .open_stream()
                    {
                        Ok(stream) => Ok(AndroidManagedStreamKind::I16(stream)),
                        Err(error) => Err(format!(
                            "{} {} i16 open failed on '{}' (id {}, type {:?}): {}",
                            audio_api_label(audio_api),
                            sharing_label(sharing_mode),
                            selected_device.product_name,
                            selected_device.id,
                            selected_device.device_type,
                            error
                        )),
                    }
                } else {
                    let mut builder = oboe::AudioStreamBuilder::default()
                        .set_stereo()
                        .set_f32()
                        .set_sample_rate(target_sample_rate as i32)
                        .set_frames_per_callback(frames_per_callback)
                        .set_sharing_mode(sharing_mode)
                        .set_performance_mode(performance_mode)
                        .set_usage(Usage::Media)
                        .set_content_type(ContentType::Music)
                        .set_channel_conversion_allowed(false)
                        .set_format_conversion_allowed(true)
                        .set_sample_rate_conversion_quality(if bit_perfect_route {
                            SampleRateConversionQuality::None
                        } else {
                            SampleRateConversionQuality::Medium
                        })
                        .set_audio_api(audio_api);

                    if bit_perfect_route {
                        builder = builder.set_device_id(selected_device.id);
                    }

                    match builder
                        .set_callback(AndroidOutputCallbackF32::new(
                            Arc::clone(&callback_data),
                            event_tx.clone(),
                        ))
                        .open_stream()
                    {
                        Ok(stream) => Ok(AndroidManagedStreamKind::F32(stream)),
                        Err(error) => Err(format!(
                            "{} {} open failed on '{}' (id {}, type {:?}): {}",
                            audio_api_label(audio_api),
                            sharing_label(sharing_mode),
                            selected_device.product_name,
                            selected_device.id,
                            selected_device.device_type,
                            error
                        )),
                    }
                };

                match result {
                    Ok(kind) => {
                        let (
                            actual_rate,
                            actual_api,
                            actual_sharing,
                            actual_format,
                            actual_channels,
                        ) = match &kind {
                            AndroidManagedStreamKind::F32(s) => (
                                s.get_sample_rate(),
                                s.get_audio_api(),
                                s.get_sharing_mode(),
                                s.get_format(),
                                s.get_channel_count(),
                            ),
                            AndroidManagedStreamKind::I32(s) => (
                                s.get_sample_rate(),
                                s.get_audio_api(),
                                s.get_sharing_mode(),
                                s.get_format(),
                                s.get_channel_count(),
                            ),
                            AndroidManagedStreamKind::I32Pcm(s) => (
                                s.get_sample_rate(),
                                s.get_audio_api(),
                                s.get_sharing_mode(),
                                s.get_format(),
                                s.get_channel_count(),
                            ),
                            AndroidManagedStreamKind::I16(s) => (
                                s.get_sample_rate(),
                                s.get_audio_api(),
                                s.get_sharing_mode(),
                                s.get_format(),
                                s.get_channel_count(),
                            ),
                        };

                        dev_eprintln!(
                        "Android managed output opened '{}' (id {}, type {:?}) requested {} Hz -> actual {} Hz, api {:?}, sharing {:?}, format {:?}, channels {:?}",
                        selected_device.product_name,
                        selected_device.id,
                        selected_device.device_type,
                        target_sample_rate,
                        actual_rate,
                        actual_api,
                        actual_sharing,
                        actual_format,
                        actual_channels,
                    );

                        // A shared integer stream means the direct-PCM route
                        // was not granted; it would silently resample through
                        // the mixer like a shared f32 stream. Close it and
                        // keep looking (exclusive integer is the only prize).
                        if attempt_fmt != ManagedPcmFormat::F32
                            && sharing_label(actual_sharing) == "shared"
                        {
                            let note = format!(
                                "{} exclusive {} downgraded to shared on '{}' — not a direct-PCM route",
                                audio_api_label(audio_api),
                                attempt_fmt.label(),
                                selected_device.product_name,
                            );
                            last_error = Some(note.clone());
                            if sharing_mode == SharingMode::Exclusive {
                                exclusive_notes.push(note);
                            }
                            drop(kind);
                            continue;
                        }

                        if actual_channels != ChannelCount::Stereo {
                            last_error = Some(format!(
                                "{} {} opened '{}' with {:?} channels instead of {}",
                                audio_api_label(audio_api),
                                sharing_label(sharing_mode),
                                selected_device.product_name,
                                actual_channels,
                                ANDROID_DIRECT_CHANNELS,
                            ));
                            continue;
                        }

                        if bit_perfect_route && actual_rate != target_sample_rate as i32 {
                            last_error = Some(format!(
                                "{} {} opened '{}' at {} Hz instead of requested {} Hz",
                                audio_api_label(audio_api),
                                sharing_label(sharing_mode),
                                selected_device.product_name,
                                actual_rate,
                                target_sample_rate,
                            ));
                            if fallback_kind.is_none() {
                                fallback_format = Some(match &kind {
                                    AndroidManagedStreamKind::F32(_) => "f32",
                                    AndroidManagedStreamKind::I32(_) => "i32",
                                    AndroidManagedStreamKind::I32Pcm(_) => "s32",
                                    AndroidManagedStreamKind::I16(_) => "s16",
                                });
                                fallback_kind = Some(kind);
                                fallback_rate = actual_rate.max(1) as u32;
                                fallback_api = Some(audio_api_label(actual_api));
                                fallback_sharing = Some(sharing_label(actual_sharing));
                            }
                            continue;
                        }

                        let sample_format = match &kind {
                            AndroidManagedStreamKind::F32(_) => "f32",
                            AndroidManagedStreamKind::I32(_) => "i32",
                            AndroidManagedStreamKind::I32Pcm(_) => "s32",
                            AndroidManagedStreamKind::I16(_) => "s16",
                        };
                        let exclusive_error = if sharing_label(actual_sharing) == "exclusive" {
                            None
                        } else {
                            (!exclusive_notes.is_empty()).then(|| exclusive_notes.join(" | "))
                        };
                        let mut stream = AndroidManagedStream {
                            kind,
                            actual_sample_rate: actual_rate.max(1) as u32,
                            active_audio_api: audio_api_label(actual_api),
                            active_sharing: sharing_label(actual_sharing),
                            sample_format,
                            exclusive_error,
                        };
                        stream.note_telemetry(&callback_data);
                        return Ok(stream);
                    }
                    Err(error) => {
                        if sharing_mode == SharingMode::Exclusive {
                            exclusive_notes.push(error.clone());
                        }
                        last_error = Some(error);
                        continue;
                    }
                }
            }
        }
    }

    if let Some(kind) = fallback_kind {
        let mut stream = AndroidManagedStream {
            kind,
            actual_sample_rate: fallback_rate.max(1),
            active_audio_api: fallback_api.unwrap_or("Unspecified"),
            active_sharing: fallback_sharing.unwrap_or("Unspecified"),
            sample_format: fallback_format.unwrap_or("f32"),
            exclusive_error: (!exclusive_notes.is_empty()).then(|| exclusive_notes.join(" | ")),
        };
        stream.note_telemetry(&callback_data);
        return Ok(stream);
    }

    Err(last_error.unwrap_or_else(|| {
        format!(
            "No Android managed output stream could be opened for '{}' at {} Hz",
            selected_device.product_name, target_sample_rate
        )
    }))
}

#[cfg(target_os = "android")]
fn select_android_output_device(target_sample_rate: u32) -> Result<AudioDeviceInfo, String> {
    let mut devices = AudioDeviceInfo::request(AudioDeviceDirection::Output)
        .map_err(|e| format!("Failed to enumerate Android output devices: {}", e))?;

    if devices.is_empty() {
        return Err("No Android output devices found".to_string());
    }

    devices.sort_by_key(|device| {
        (
            android_output_device_priority(device.device_type),
            !android_device_supports_sample_rate(device, target_sample_rate),
            !android_device_supports_stereo(device),
            !android_device_supports_f32(device),
            device.id,
        )
    });

    for device in &devices {
        dev_eprintln!(
            "Android output candidate '{}' (id {}, type {:?}, sample_rates={:?}, channel_counts={:?}, formats={:?})",
            device.product_name,
            device.id,
            device.device_type,
            device.sample_rates,
            device.channel_counts,
            device.formats,
        );
    }

    Ok(devices.remove(0))
}

#[cfg(target_os = "android")]
fn android_device_supports_sample_rate(device: &AudioDeviceInfo, target_sample_rate: u32) -> bool {
    device.sample_rates.is_empty() || device.sample_rates.contains(&(target_sample_rate as i32))
}

#[cfg(target_os = "android")]
fn android_device_supports_stereo(device: &AudioDeviceInfo) -> bool {
    device.channel_counts.is_empty() || device.channel_counts.iter().any(|channels| *channels >= 2)
}

#[cfg(target_os = "android")]
fn android_device_supports_f32(device: &AudioDeviceInfo) -> bool {
    device.formats.is_empty() || device.formats.contains(&AudioFormat::F32)
}

#[cfg(target_os = "android")]
fn android_device_supports_dap_native_strategy(device_type: AudioDeviceType) -> bool {
    matches!(
        device_type,
        AudioDeviceType::WiredHeadphones
            | AudioDeviceType::WiredHeadset
            | AudioDeviceType::LineAnalog
            | AudioDeviceType::LineDigital
    )
}

#[cfg(target_os = "android")]
fn android_output_device_priority(device_type: AudioDeviceType) -> u8 {
    match device_type {
        AudioDeviceType::UsbDevice
        | AudioDeviceType::UsbHeadset
        | AudioDeviceType::UsbAccessory
        | AudioDeviceType::Dock => 0,
        AudioDeviceType::WiredHeadphones
        | AudioDeviceType::WiredHeadset
        | AudioDeviceType::LineAnalog
        | AudioDeviceType::LineDigital
        | AudioDeviceType::Hdmi
        | AudioDeviceType::HdmiArc
        | AudioDeviceType::HdmiEarc => 1,
        AudioDeviceType::BluetoothA2DP
        | AudioDeviceType::BluetoothSCO
        | AudioDeviceType::BleBroadcast
        | AudioDeviceType::BleCentral
        | AudioDeviceType::BleCentralBroadcast
        | AudioDeviceType::BleHearingAid
        | AudioDeviceType::BleHeadset
        | AudioDeviceType::BleSpeaker
        | AudioDeviceType::HearingAid => 2,
        AudioDeviceType::BuiltinSpeaker => 3,
        AudioDeviceType::BuiltinEarpiece => 4,
        AudioDeviceType::BuiltinSpeakerSafe => 5,
        _ => 6,
    }
}

#[cfg(target_os = "android")]
fn android_frames_per_callback(target_sample_rate: u32) -> i32 {
    ((target_sample_rate / 100).clamp(96, 1024)) as i32
}

#[cfg(target_os = "android")]
fn audio_api_label(audio_api: AudioApi) -> &'static str {
    match audio_api {
        AudioApi::AAudio => "AAudio",
        AudioApi::OpenSLES => "OpenSLES",
        AudioApi::Unspecified => "Unspecified",
    }
}

/// Resolve user audio-API preference to ordered Oboe candidates.
/// Bluetooth always uses Oboe's default — exclusive mode is wrong for the
/// mixer path. Explicit pref tried first, Unspecified as safety net.
#[cfg(target_os = "android")]
fn audio_api_attempts(pref: AudioApiPreference, is_bluetooth: bool) -> Vec<AudioApi> {
    if is_bluetooth {
        return vec![AudioApi::Unspecified];
    }
    match pref {
        AudioApiPreference::Auto | AudioApiPreference::AAudio => {
            vec![AudioApi::AAudio, AudioApi::Unspecified]
        }
        AudioApiPreference::OpenSLES => vec![AudioApi::OpenSLES, AudioApi::Unspecified],
    }
}

#[cfg(target_os = "android")]
fn sharing_label(sharing: SharingMode) -> &'static str {
    match sharing {
        SharingMode::Exclusive => "exclusive",
        SharingMode::Shared => "shared",
    }
}

/// Convert a linear volume slider value (0.0–1.0) to an exponential gain.
/// 1.0 → 0 dB, 0.0 → -∞ dB (silence). The slider position maps linearly to dB.
/// Exponent 2.0 gives a −40 dB range so 50 % slider → −20 dB (perceived ~¼ loudness).
///
/// Above 1.0 (extended volume) gain scales linearly to MAX_VOLUME (+6 dB at
/// 200 %), matching the Android LoudnessEnhancer mapping.
#[inline]
fn volume_to_gain(volume: f32) -> f32 {
    if volume <= 0.0 {
        0.0
    } else if volume <= 1.0 {
        10.0_f32.powf(2.0 * (volume - 1.0))
    } else {
        // Linear extension so 2.0 → 2.0 (+6.02 dB).
        volume.clamp(1.0, MAX_VOLUME)
    }
}

/// Run the DSP effects that are actually active. Inactive effects keep their
/// control mutexes out of the real-time callback. An active effect whose lock
/// is busy is counted as skipped instead of being silently bypassed.
#[inline]
fn process_dsp_effects(data: &AudioCallbackData, output: &mut [f32], channels: usize) {
    if data.pitch_shift_forces_dsp.load(Ordering::Relaxed) {
        match data.pitch_shifter.try_lock() {
            Some(mut pitch) => pitch.process(output, channels),
            None => {
                data.dsp_skipped_pitch.fetch_add(1, Ordering::Relaxed);
            }
        }
    }
    if data.eq_forces_dsp.load(Ordering::Relaxed) {
        match data.equalizer.try_lock() {
            Some(mut eq) => eq.process(output, channels),
            None => {
                data.dsp_skipped_eq.fetch_add(1, Ordering::Relaxed);
            }
        }
    }
    if data.crossfeed_forces_dsp.load(Ordering::Relaxed) {
        match data.crossfeed.try_lock() {
            Some(mut crossfeed) => crossfeed.process(output, channels),
            None => {
                data.dsp_skipped_crossfeed.fetch_add(1, Ordering::Relaxed);
            }
        }
    }
    if data.fx_enabled.load(Ordering::Relaxed) {
        match data.fx.try_lock() {
            Some(mut fx) => fx.process(output, channels),
            None => {
                data.dsp_skipped_fx.fetch_add(1, Ordering::Relaxed);
            }
        }
    }
    if data.convolver_enabled.load(Ordering::Relaxed) {
        match data.convolver.try_lock() {
            Some(mut convolver) => convolver.process(output, channels),
            None => {
                data.dsp_skipped_convolver.fetch_add(1, Ordering::Relaxed);
            }
        }
    }
    if data.compressor_enabled.load(Ordering::Relaxed)
        || data.limiter_enabled.load(Ordering::Relaxed)
    {
        match data.dynamics.try_lock() {
            Some(mut dynamics) => dynamics.process(output, channels),
            None => {
                data.dsp_skipped_dynamics.fetch_add(1, Ordering::Relaxed);
            }
        }
    }
}

/// Apply managed PCM master gain after the DSP chain and measure the output.
#[inline]
fn apply_managed_master_gain(data: &AudioCallbackData, output: &mut [f32], volume: f32) {
    let mut peak = 0.0f32;
    let mut clipped = 0u64;
    let mut non_finite = 0u64;
    for sample in output.iter_mut() {
        *sample *= volume;
        if sample.is_finite() {
            let magnitude = sample.abs();
            if magnitude > peak {
                peak = magnitude;
            }
            if magnitude > 1.0 {
                clipped += 1;
            }
        } else {
            non_finite += 1;
        }
    }
    data.note_output_peak(peak, clipped, non_finite);
}

#[inline]
fn speed_input_samples(output_frames: usize, channels: usize, speed: f32) -> usize {
    (output_frames as f64 * f64::from(speed) + 2.0) as usize * channels
}

pub(crate) struct FinishedTrack {
    source: AudioSource,
    next_playback_id: Option<u64>,
}

impl AudioCallbackData {
    /// Capture the handoff under the sources lock. By the time Dart polls the
    /// event, a short successor may have finished or another play may be live.
    fn report_track_finished(&self, source: AudioSource, next: Option<&AudioSource>) {
        let _ = self.finished_tracks.try_send(FinishedTrack {
            source,
            next_playback_id: next.map(|source| source.playback_id),
        });
    }
}

/// The real-time audio callback.
///
/// This function MUST NOT:
/// - Allocate memory
/// - Block on mutexes (we use try_lock where possible)
/// - Perform I/O
#[inline]
pub(crate) fn audio_callback(
    output: &mut [f32],
    data: &AudioCallbackData,
    event_tx: &Sender<AudioEvent>,
) {
    if data.is_paused() {
        data.fill_silence(output);
        return;
    }
    audio_callback_unpaused(output, data, event_tx, false);
}

#[inline]
fn audio_callback_unpaused(
    output: &mut [f32],
    data: &AudioCallbackData,
    event_tx: &Sender<AudioEvent>,
    defer_master_gain: bool,
) {
    data.apply_pending_equalizer();

    // Listening Lab: pre-matched A/B buffers switch inside the source at the
    // same sample position. Bypass DSP/EQ/ReplayGain so both versions share
    // one neutral path; only the user's output volume scales both equally.
    if let Some(mut sources) = data.sources.try_lock() {
        if sources.current().is_some_and(|source| source.is_lab()) {
            let (read, old_source) = sources.read(output);
            if let Some(source) = old_source {
                data.report_track_finished(source, sources.current());
            }
            if read < output.len() {
                output[read..].fill(0.0);
            }
            let gain = data.get_gain();
            if gain != 1.0 {
                for sample in output[..read].iter_mut() {
                    *sample *= gain;
                }
            }
            data.publish_progress_snapshot(&sources);
            return;
        }
    }

    // Passthrough path: raw samples from decoder straight to output.
    if data.pipeline_mode.load(Ordering::Relaxed) == PipelineMode::Dop as u8 {
        let mut marker_is_fa = data.dop_marker_phase.load(Ordering::Relaxed);
        let mut sources = match data.lock_sources_rt() {
            Some(s) => s,
            None => {
                data.dsd_lock_misses.fetch_add(1, Ordering::Relaxed);
                data.fill_silence(output);
                return;
            }
        };
        let (read, old_source) = sources.read(output);
        data.note_source_carrier(sources.current());
        if let Some(source) = old_source {
            data.report_track_finished(source, sources.current());
        }
        if read < output.len() {
            data.dsd_starved_samples
                .fetch_add((output.len() - read) as u64, Ordering::Relaxed);
            data.fill_silence(&mut output[read..]);
        }
        if data.dop_wire_silence.load(Ordering::Relaxed) {
            crate::audio::dsd_engine::dsd::dop::frame_dop_f32(
                output,
                data.channels,
                &mut marker_is_fa,
            );
            data.dop_marker_phase.store(marker_is_fa, Ordering::Relaxed);
        }
        data.publish_progress_snapshot(&sources);
        return;
    }

    // Passthrough: raw samples from decoder straight to output. Volume is
    // intentionally never applied here — bit-perfect means the DAC (UAC2
    // hardware volume) is the only volume authority. Software gain would
    // corrupt the stream.
    if data.is_passthrough() || data.is_volume_only() {
        let mut sources = match data.lock_sources_rt() {
            Some(s) => s,
            None => {
                data.dsd_lock_misses.fetch_add(1, Ordering::Relaxed);
                data.fill_silence(output);
                return;
            }
        };

        let (read, old_source) = sources.read_without_replaygain(output);
        data.note_source_carrier(sources.current());
        if let Some(source) = old_source {
            data.report_track_finished(source, sources.current());
        }
        if read < output.len() {
            data.dsd_starved_samples
                .fetch_add((output.len() - read) as u64, Ordering::Relaxed);
            data.fill_silence(&mut output[read..]);
        }
        data.publish_progress_snapshot(&sources);
        data.capture_visualizer(output);
        return;
    }

    // --- DSP path: full processing chain ---

    let volume = (!defer_master_gain).then(|| data.get_gain());
    let speed = data.get_playback_speed();
    let channels = data.channels();

    if channels == 0 {
        data.report_output_lost(
            event_tx,
            "audio callback configured with zero channels (output silenced)",
        );
        output.fill(0.0);
        return;
    }

    let mut sources = match data.sources.try_lock() {
        Some(s) => s,
        None => {
            data.pcm_source_lock_misses.fetch_add(1, Ordering::Relaxed);
            output.fill(0.0);
            return;
        }
    };

    data.note_source_carrier(sources.current());

    // Only touch crossfader state when a fade can exist. A disabled crossfade
    // must not contend with the command loop's auto-fade check on every block.
    let mut crossfader = None;
    if data.crossfade_configured.load(Ordering::Relaxed)
        || data.crossfade_active.load(Ordering::Relaxed)
    {
        match data.crossfader.try_lock() {
            Some(c) => crossfader = Some(c),
            None => {
                data.pcm_crossfader_lock_misses
                    .fetch_add(1, Ordering::Relaxed);
                // Never take the ordinary gapless read path during a fade: it
                // drops both fade gains and can advance at EOF behind the
                // crossfader's back. Stay non-blocking and preserve both sources
                // until the next callback can acquire the fade state.
                if data.crossfade_active.load(Ordering::Relaxed) {
                    output.fill(0.0);
                    return;
                }
            }
        }
    }

    let fading =
        crossfader.as_ref().map(|c| c.is_active()).unwrap_or(false) && sources.next().is_some();

    if fading {
        let crossfader = crossfader.as_mut().expect("fade requires crossfader state");
        let mut buf_a = match data.mix_buffer_a.try_lock() {
            Some(b) => b,
            None => {
                data.pcm_mix_buffer_lock_misses
                    .fetch_add(1, Ordering::Relaxed);
                output.fill(0.0);
                return;
            }
        };
        let mut buf_b = match data.mix_buffer_b.try_lock() {
            Some(b) => b,
            None => {
                data.pcm_mix_buffer_lock_misses
                    .fetch_add(1, Ordering::Relaxed);
                output.fill(0.0);
                return;
            }
        };

        let needed = output.len();
        if buf_a.len() < needed || buf_b.len() < needed {
            data.report_output_lost(
                event_tx,
                &format!(
                    "crossfade mix buffers too small for a {} sample callback (output silenced)",
                    needed
                ),
            );
            output.fill(0.0);
            return;
        }

        let had_current = sources.current().is_some();
        let had_next = sources.next().is_some();
        let read_a = sources
            .current_mut()
            .map(|s| s.read(&mut buf_a[..needed]))
            .unwrap_or(0);
        let read_b = sources
            .next_mut()
            .map(|s| s.read(&mut buf_b[..needed]))
            .unwrap_or(0);

        if read_a < needed {
            buf_a[read_a..needed].fill(0.0);
            if had_current && sources.current().is_some_and(|s| !s.is_finished()) {
                data.pcm_starved_samples
                    .fetch_add((needed - read_a) as u64, Ordering::Relaxed);
            }
        }
        if read_b < needed {
            buf_b[read_b..needed].fill(0.0);
            if had_next && sources.next().is_some_and(|s| !s.is_finished()) {
                data.pcm_starved_samples
                    .fetch_add((needed - read_b) as u64, Ordering::Relaxed);
            }
        }

        let _ = crossfader.mix(&buf_a[..needed], &buf_b[..needed], output, channels);

        if !crossfader.is_active() {
            data.crossfade_active.store(false, Ordering::Relaxed);
            if let Some(source) = sources.advance_to_next() {
                data.report_track_finished(source, sources.current());
            }
        }
        data.publish_progress_snapshot(&sources);
    } else {
        if (speed - 1.0).abs() < 0.001 {
            let had_current = sources.current().is_some();
            let (read, old_source) = sources.read(output);

            if let Some(source) = old_source {
                data.report_track_finished(source, sources.current());
            }

            if read < output.len() {
                output[read..].fill(0.0);
                if had_current && sources.current().is_some_and(|s| !s.is_finished()) {
                    data.pcm_starved_samples
                        .fetch_add((output.len() - read) as u64, Ordering::Relaxed);
                }
            }
            data.publish_progress_snapshot(&sources);
        } else {
            let mut speed_buf = match data.speed_buffer.try_lock() {
                Some(b) => b,
                None => {
                    data.pcm_speed_lock_misses.fetch_add(1, Ordering::Relaxed);
                    output.fill(0.0);
                    return;
                }
            };
            let mut frac_pos = match data.speed_frac_pos.try_lock() {
                Some(p) => p,
                None => {
                    data.pcm_speed_lock_misses.fetch_add(1, Ordering::Relaxed);
                    output.fill(0.0);
                    return;
                }
            };

            let output_frames = output.len() / channels;
            let input_samples_needed = speed_input_samples(output_frames, channels, speed);

            if speed_buf.len() < input_samples_needed {
                output.fill(0.0);
                return;
            }

            let had_current = sources.current().is_some();
            let (read, old_source) = sources.read(&mut speed_buf[..input_samples_needed]);

            if let Some(source) = old_source {
                data.report_track_finished(source, sources.current());
            }

            if had_current
                && sources.current().is_some_and(|s| !s.is_finished())
                && read < input_samples_needed
            {
                data.pcm_starved_samples
                    .fetch_add((input_samples_needed - read) as u64, Ordering::Relaxed);
            }
            data.publish_progress_snapshot(&sources);

            if read < channels {
                output.fill(0.0);
                return;
            }

            let input_frames = read / channels;

            for out_frame in 0..output_frames {
                let in_pos = *frac_pos;
                let in_frame = in_pos as usize;
                let frac = (in_pos - in_frame as f64) as f32;

                if in_frame + 1 >= input_frames {
                    for ch in 0..channels {
                        output[out_frame * channels + ch] = 0.0;
                    }
                } else {
                    for ch in 0..channels {
                        let s0 = speed_buf[in_frame * channels + ch];
                        let s1 = speed_buf[(in_frame + 1) * channels + ch];
                        output[out_frame * channels + ch] = s0 + (s1 - s0) * frac;
                    }
                }

                *frac_pos += speed as f64;
            }

            let consumed_frames = (*frac_pos) as usize;
            *frac_pos -= consumed_frames as f64;
        }
    }

    // Release playback state before the effect chain: command handling must not
    // wait on the source/crossfade locks while the callback runs effects.
    drop(crossfader);
    drop(sources);
    process_dsp_effects(data, output, channels);
    if let Some(volume) = volume {
        apply_managed_master_gain(data, output, volume);
    }
    data.capture_visualizer(output);
}

/// Cumulative callback health counters, sampled on the control thread. Logging
/// changes (rather than periodic values) makes a transient dropout visible
/// without adding work to the realtime callback.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
struct CallbackHealthSnapshot {
    source_lock_misses: u64,
    crossfader_lock_misses: u64,
    mix_buffer_lock_misses: u64,
    speed_lock_misses: u64,
    starved_samples: u64,
    skipped_dsp_stages: u64,
    callback_overruns: u64,
    xrun_count: Option<u32>,
}

impl CallbackHealthSnapshot {
    fn sample(data: &AudioCallbackData) -> Self {
        let pcm = data.pcm_callback_stats();
        let managed = data.managed_output_stats();
        Self {
            source_lock_misses: pcm.source_lock_misses,
            crossfader_lock_misses: pcm.crossfader_lock_misses,
            mix_buffer_lock_misses: pcm.mix_buffer_lock_misses,
            speed_lock_misses: pcm.speed_lock_misses,
            starved_samples: pcm.starved_samples,
            skipped_dsp_stages: pcm.skipped_pitch
                + pcm.skipped_eq
                + pcm.skipped_crossfeed
                + pcm.skipped_fx
                + pcm.skipped_convolver
                + pcm.skipped_dynamics,
            callback_overruns: managed.callback_overruns,
            xrun_count: managed.xrun_count,
        }
    }
}

/// Emit at most one line per second when callback health counters change. The
/// command loop already runs every 50 ms, so this costs only atomic loads; the
/// audio callback still performs no logging.
fn log_callback_health_change(
    data: &AudioCallbackData,
    previous: &mut CallbackHealthSnapshot,
    last_log: &mut std::time::Instant,
) {
    let current = CallbackHealthSnapshot::sample(data);
    if current == *previous || last_log.elapsed() < std::time::Duration::from_secs(1) {
        return;
    }
    *previous = current;
    *last_log = std::time::Instant::now();
    let (position, buffer_level) = match data.progress_snapshot() {
        Some(progress) => (
            format!("{:.2}", progress.position_secs),
            format!("{:.3}", progress.buffer_level),
        ),
        None => ("?".to_string(), "?".to_string()),
    };
    log::info!(
        "[audio-health] position={} buffer={} paused={} source={} source_lock_misses={} crossfade_lock_misses={} mix_buffer_lock_misses={} speed_lock_misses={} starved_samples={} skipped_dsp_stages={} callback_overruns={} xrun_count={:?}",
        position,
        buffer_level,
        data.is_paused(),
        data.has_playback_source(),
        current.source_lock_misses,
        current.crossfader_lock_misses,
        current.mix_buffer_lock_misses,
        current.speed_lock_misses,
        current.starved_samples,
        current.skipped_dsp_stages,
        current.callback_overruns,
        current.xrun_count,
    );
}

/// Command processing loop running in the audio thread.
fn command_processing_loop(
    command_rx: Receiver<AudioCommand>,
    finished_rx: Receiver<FinishedTrack>,
    event_tx: Sender<AudioEvent>,
    callback_data: Arc<AudioCallbackData>,
    state: Arc<AtomicU8>,
    decoders: Arc<Mutex<Vec<DecoderHandle>>>,
    sample_rate: u32,
    shutdown: Arc<AtomicBool>,
    mut supervisor: Option<&mut dyn ManagedOutputSupervisor>,
) {
    // Throttles the near-end diagnostic to one line per approach so a
    // successor that never becomes ready is visible without log spam.
    let mut near_end_logged = false;
    let mut callback_health = CallbackHealthSnapshot::sample(&callback_data);
    let mut last_callback_health_log = std::time::Instant::now();
    loop {
        // Check shutdown flag
        if shutdown.load(Ordering::Acquire) {
            break;
        }

        update_managed_output(&mut supervisor, &callback_data, &shutdown);

        // Check for finished tracks
        while let Ok(FinishedTrack {
            source,
            next_playback_id,
        }) = finished_rx.try_recv()
        {
            let path = source.info.path.to_string_lossy().to_string();
            // Rust-side counterpart of Dart's "engineHasSource=false" handoff
            // check: when a track ends with no engine current source, the
            // successor was lost somewhere after it was queued.
            let engine_current = callback_data
                .sources
                .lock()
                .current()
                .map(|s| s.info.path.to_string_lossy().to_string());
            log::info!(
                "[crossfade] track finished: {} engine_current={:?}",
                path,
                engine_current
            );
            let _ = event_tx.try_send(AudioEvent::TrackEnded {
                source: source.identity(),
                next_playback_id,
            });

            // Crossfade completed — restore Playing state. This is the
            // natural bookend: a crossfade always ends with advance_to_next()
            // pushing the old source through finished_tracks.
            if state.load(Ordering::Relaxed) == PlaybackState::Crossfading as u8 {
                state.store(PlaybackState::Playing as u8, Ordering::Relaxed);
                let _ = event_tx.try_send(AudioEvent::StateChanged(PlaybackState::Playing));
            } else {
                // If no next source was queued for gapless transition,
                // the engine is outputting silence. Mark as stopped so
                // the Dart layer can detect the failure and fall back.
                let sources = callback_data.sources.lock();
                if sources.current().is_none() {
                    drop(sources);
                    state.store(PlaybackState::Stopped as u8, Ordering::Relaxed);
                    update_managed_output(&mut supervisor, &callback_data, &shutdown);
                    let _ = event_tx.try_send(AudioEvent::StateChanged(PlaybackState::Stopped));
                }
            }
        }

        match command_rx.recv_timeout(std::time::Duration::from_millis(50)) {
            Ok(command) => {
                match command {
                    AudioCommand::Play { path } => {
                        handle_play(
                            path,
                            &callback_data,
                            &state,
                            &decoders,
                            &event_tx,
                            sample_rate,
                        );
                    }
                    AudioCommand::PlayPrepared {
                        source,
                        decoder_handle,
                        completed,
                    } => {
                        handle_play_prepared(
                            source,
                            decoder_handle,
                            &callback_data,
                            &state,
                            &decoders,
                            &event_tx,
                            sample_rate,
                        );
                        let _ = completed.try_send(());
                    }
                    AudioCommand::QueueNext { path } => {
                        handle_queue_next(path, &callback_data, &decoders, &event_tx, sample_rate);
                    }
                    AudioCommand::QueueNextPrepared {
                        source,
                        decoder_handle,
                    } => {
                        handle_queue_next_prepared(
                            source,
                            decoder_handle,
                            &callback_data,
                            &decoders,
                        );
                    }
                    AudioCommand::Pause { completed } => {
                        // When the queue has ended, the current source is
                        // empty and state is already Stopped (see the track-ended
                        // handler above). Blindly flipping to Paused here leaves
                        // resume (audio_resume) silently "playing" nothing, which
                        // breaks resume after the queue ends. Skip the transition
                        // when there's no live source to pause.
                        let has_source = {
                            let _guard = callback_data.usb_render_gate.lock();
                            let has_source = callback_data.sources.lock().current().is_some();
                            if has_source {
                                callback_data.set_paused(true);
                                state.store(PlaybackState::Paused as u8, Ordering::Relaxed);
                            }
                            has_source
                        };
                        update_managed_output(&mut supervisor, &callback_data, &shutdown);
                        if has_source {
                            let _ =
                                event_tx.try_send(AudioEvent::StateChanged(PlaybackState::Paused));
                        }
                        let _ = completed.try_send(());
                    }
                    AudioCommand::Resume { completed } => {
                        let has_source = callback_data.sources.lock().current().is_some();
                        if has_source {
                            callback_data.set_paused(false);
                            state.store(PlaybackState::Playing as u8, Ordering::Relaxed);
                            update_managed_output(&mut supervisor, &callback_data, &shutdown);
                            let _ =
                                event_tx.try_send(AudioEvent::StateChanged(PlaybackState::Playing));
                        }
                        let _ = completed.try_send(());
                    }
                    AudioCommand::Stop { completed } => {
                        {
                            let _guard = callback_data.flush_held_usb_audio();
                            let mut sources = callback_data.sources.lock();
                            sources.stop();
                            callback_data.clear_progress_snapshot();
                        }
                        callback_data.crossfader.lock().reset();
                        callback_data.pitch_shifter.lock().reset();
                        callback_data
                            .crossfade_active
                            .store(false, Ordering::Relaxed);
                        state.store(PlaybackState::Stopped as u8, Ordering::Relaxed);
                        update_managed_output(&mut supervisor, &callback_data, &shutdown);
                        let _ = event_tx.try_send(AudioEvent::StateChanged(PlaybackState::Stopped));
                        let _ = completed.try_send(());
                    }
                    AudioCommand::Seek { position_secs } => {
                        handle_seek(
                            position_secs,
                            &callback_data,
                            &state,
                            &decoders,
                            &event_tx,
                            sample_rate,
                        );
                    }
                    AudioCommand::SetVolume { volume } => {
                        callback_data.set_volume(volume.clamp(0.0, MAX_VOLUME));
                    }
                    AudioCommand::SetReplayGain { gain_db } => {
                        // Store the default for spawns (next track, seek
                        // re-spawn), apply live to the current source so a
                        // settings change takes effect on the running track,
                        // and keep the callback out of bit-perfect passthrough
                        // whenever gain is non-neutral.
                        callback_data.set_replaygain_db(gain_db);
                        if let Some(current) = callback_data.sources.lock().current_mut() {
                            current.set_replaygain_db(gain_db);
                        }
                        log::info!(
                            "[replaygain] set gain_db={} forces_dsp={}",
                            gain_db,
                            gain_db != 0.0
                        );
                    }
                    AudioCommand::SetReplayGainDefault { gain_db } => {
                        // Pre-queueing the next gapless track: only the spawn
                        // default changes so the running track keeps its gain.
                        callback_data.set_replaygain_db(gain_db);
                    }
                    AudioCommand::SetCrossfade {
                        enabled,
                        duration_secs,
                    } => {
                        let mut crossfader = callback_data.crossfader.lock();
                        crossfader.set_enabled(enabled);
                        crossfader.set_duration(duration_secs);
                        let still_active = crossfader.is_active();
                        drop(crossfader);
                        callback_data
                            .crossfade_active
                            .store(still_active, Ordering::Relaxed);
                        // Crossfade needs the DSP path. Force out of passthrough
                        // when enabled so the mix runs even on a verified
                        // bit-perfect output (e.g. phone speaker at native rate).
                        callback_data
                            .crossfade_forces_dsp
                            .store(enabled, Ordering::Relaxed);
                        callback_data
                            .crossfade_configured_secs_bits
                            .store(duration_secs.to_bits(), Ordering::Relaxed);
                        callback_data
                            .crossfade_configured
                            .store(enabled, Ordering::Relaxed);
                        log::info!(
                            "[crossfade] set enabled={} duration={:.1}s forces_dsp={}",
                            enabled,
                            duration_secs,
                            enabled
                        );
                    }
                    AudioCommand::SetRepeatOne { enabled } => {
                        handle_set_repeat_one(enabled, &callback_data, &state, &event_tx);
                    }
                    AudioCommand::SetCrossfadeCurve { curve } => {
                        callback_data.crossfader.lock().set_curve(curve);
                    }
                    AudioCommand::SetPlaybackSpeed { speed } => {
                        callback_data.set_playback_speed(speed);
                        *callback_data.speed_frac_pos.lock() = 0.0;
                    }
                    AudioCommand::SetEqualizer {
                        enabled,
                        preamp_db,
                        specs,
                    } => {
                        // Biquad computation belongs on the control thread, not
                        // behind the live filter-state lock or in the callback.
                        let params = if enabled {
                            EqParams::from_specs(&specs, preamp_db, sample_rate)
                        } else {
                            EqParams::disabled()
                        };
                        callback_data.queue_equalizer_params(params);
                    }
                    AudioCommand::SetCrossfeed { level } => {
                        callback_data.crossfeed.lock().set_level(level);
                        // Crossfeed needs the DSP path (see EQ). Force out of
                        // passthrough when active so it runs even on a verified
                        // bit-perfect USB output.
                        callback_data
                            .crossfeed_forces_dsp
                            .store(level.is_active(), Ordering::Relaxed);
                        log::info!("[crossfeed] set level={level:?}");
                    }
                    AudioCommand::SetPitchShift { semitones } => {
                        log::info!("[PITCH] command handler: SetPitchShift({semitones})");
                        callback_data.pitch_shifter.lock().set_semitones(semitones);
                        // Pitch shift needs the DSP path (see crossfade).
                        callback_data
                            .pitch_shift_forces_dsp
                            .store(semitones != 0.0, Ordering::Relaxed);
                        log::info!("[PITCH] forces_dsp = {}", semitones != 0.0);
                    }
                    AudioCommand::SetCompressor {
                        enabled,
                        threshold_db,
                        ratio,
                        attack_ms,
                        release_ms,
                        makeup_gain_db,
                    } => {
                        callback_data.dynamics.lock().set_compressor(
                            enabled,
                            threshold_db,
                            ratio,
                            attack_ms,
                            release_ms,
                            makeup_gain_db,
                        );
                        callback_data
                            .compressor_enabled
                            .store(enabled, Ordering::Relaxed);
                    }
                    AudioCommand::SetLimiter {
                        enabled,
                        input_gain_db,
                        ceiling_db,
                        release_ms,
                    } => {
                        callback_data.dynamics.lock().set_limiter(
                            enabled,
                            input_gain_db,
                            ceiling_db,
                            release_ms,
                        );
                        callback_data
                            .limiter_enabled
                            .store(enabled, Ordering::Relaxed);
                    }
                    AudioCommand::SetPipelineMode { passthrough } => {
                        let mode = if passthrough {
                            PipelineMode::Passthrough
                        } else if callback_data.pipeline_mode.load(Ordering::Relaxed)
                            == PipelineMode::VolumeOnly as u8
                        {
                            PipelineMode::VolumeOnly
                        } else {
                            PipelineMode::Dsp
                        };
                        // Keep an active DoP stream in DoP mode. The new base
                        // mode is restored when the raw override ends.
                        callback_data.set_base_pipeline_mode(mode);
                    }
                    AudioCommand::SetVolumeOnly { enabled } => {
                        let mode = if enabled {
                            PipelineMode::VolumeOnly
                        } else if callback_data.base_pipeline_mode.load(Ordering::Relaxed)
                            == PipelineMode::VolumeOnly as u8
                        {
                            PipelineMode::Dsp
                        } else if callback_data.base_pipeline_mode.load(Ordering::Relaxed)
                            == PipelineMode::Passthrough as u8
                        {
                            PipelineMode::Passthrough
                        } else {
                            PipelineMode::Dsp
                        };
                        callback_data.set_base_pipeline_mode(mode);
                    }
                    AudioCommand::SetDopOverride { is_dop } => {
                        callback_data.set_dop_override(is_dop);
                    }
                    AudioCommand::SetFx {
                        enabled,
                        balance,
                        tempo,
                        damp,
                        filter_hz,
                        delay_ms,
                        size,
                        mix,
                        feedback,
                        width,
                    } => {
                        callback_data.fx.lock().set(
                            enabled, balance, tempo, damp, filter_hz, delay_ms, size, mix,
                            feedback, width,
                        );
                        callback_data.fx_enabled.store(enabled, Ordering::Relaxed);
                    }
                    AudioCommand::SetConvolver { enabled, mix } => {
                        callback_data.convolver.lock().set(enabled, mix);
                        callback_data
                            .convolver_enabled
                            .store(enabled, Ordering::Relaxed);
                    }
                    AudioCommand::SetConvolverIr { coeffs } => {
                        callback_data.convolver.lock().load_ir(coeffs);
                    }
                    AudioCommand::ClearConvolverIr => {
                        callback_data.convolver.lock().clear_ir();
                        callback_data
                            .convolver_enabled
                            .store(false, Ordering::Relaxed);
                    }
                    AudioCommand::CrossfadeToNext | AudioCommand::SkipToNext => {
                        handle_skip_to_next(&callback_data, &state, &event_tx);
                    }
                    AudioCommand::Shutdown => {
                        // Stop everything and exit
                        {
                            let mut sources = callback_data.sources.lock();
                            sources.stop();
                            callback_data.clear_progress_snapshot();
                        }
                        for decoder in decoders.lock().drain(..) {
                            decoder.stop();
                        }
                        break;
                    }
                }
            }
            Err(crossbeam_channel::RecvTimeoutError::Timeout) => {
                // No command - continue loop
            }
            Err(crossbeam_channel::RecvTimeoutError::Disconnected) => {
                // Channel closed - exit
                break;
            }
        }

        update_managed_output(&mut supervisor, &callback_data, &shutdown);
        log_callback_health_change(
            &callback_data,
            &mut callback_health,
            &mut last_callback_health_log,
        );

        // Report the successor as ready only once it actually holds audio:
        // install time is not readiness, and a stale "ready" makes the Dart
        // queue bookkeeping diverge from what the engine can play.
        report_next_ready(&callback_data, &event_tx);

        // Auto-crossfade: start when the current track is near its end.
        maybe_start_auto_crossfade(&callback_data, &state, &event_tx, &mut near_end_logged);

        // Clean up finished decoders
        decoders.lock().retain(|d| d.is_running());
    }
}

fn spawn_decoder(
    path: PathBuf,
    sample_rate: u32,
    channels: usize,
    seek_secs: Option<f64>,
    callback_data: &AudioCallbackData,
) -> anyhow::Result<(AudioSource, DecoderHandle)> {
    spawn_decoder_in_range(
        path,
        sample_rate,
        channels,
        seek_secs,
        PlaybackRange::default(),
        callback_data,
    )
}

fn spawn_decoder_in_range(
    path: PathBuf,
    sample_rate: u32,
    channels: usize,
    seek_secs: Option<f64>,
    range: PlaybackRange,
    callback_data: &AudioCallbackData,
) -> anyhow::Result<(AudioSource, DecoderHandle)> {
    let file_type = detect_file_type(&path);
    if range != PlaybackRange::default() && !matches!(file_type, FileType::Standard) {
        anyhow::bail!("CUE playback ranges are not supported for DSD/WavPack sources");
    }
    match file_type {
        FileType::Dsd => {
            // Match the payload format the live engine was created for — the
            // format cannot change without recreating the engine, so the
            // preference-derived mode may differ (e.g. a DAP-native engine,
            // or DoP after the host degraded the same file to PCM
            // decimation). Inferring this from the pipeline flags spawned a
            // DoP decoder into a native stream: every DoP word's low byte is
            // 0x00, which is silence on the native wire.
            let output_mode = match callback_data.engine_dsd_mode() {
                EngineDsdMode::Native => crate::audio::dsd_engine::dsd::DsdOutputMode::Native,
                EngineDsdMode::Dop => crate::audio::dsd_engine::dsd::DsdOutputMode::Dop,
                EngineDsdMode::Pcm => crate::audio::dsd_engine::dsd::DsdOutputMode::PcmDecimation,
            };
            let (source, thread) = if let Some(seek) = seek_secs {
                DsdDecoderThread::spawn_with_seek(
                    path,
                    output_mode,
                    sample_rate,
                    channels,
                    Some(seek),
                )
            } else {
                DsdDecoderThread::spawn(path, output_mode, sample_rate, channels)
            }?;
            Ok((source, DecoderHandle::Dsd(thread)))
        }
        FileType::WavPack => {
            let (source, handle) = if let Some(seek) = seek_secs {
                WavpackDecoderThread::spawn_with_seek(path, sample_rate, channels, Some(seek))
            } else {
                WavpackDecoderThread::spawn(path, sample_rate, channels)
            }?;
            Ok((source, handle))
        }
        FileType::Standard => {
            let (source, thread) =
                DecoderThread::spawn_with_seek(path, sample_rate, channels, seek_secs, range)?;
            Ok((source, DecoderHandle::Symphonia(thread)))
        }
    }
}

/// Whether re-loading `path` should keep the queued successor.
///
/// A replay of the track that is already current (session/route recovery) must
/// not drop the fade/gapless queue: Dart does not re-queue after a plain
/// replay, so losing the successor here disables the end-of-track handoff.
/// Any real track change replaces the timeline and its successor with it.
fn replay_keeps_successor(sources: &SourceProvider, path: &Path, range: PlaybackRange) -> bool {
    sources
        .current()
        .map(|current| current.info.path == path && current.info.range == range)
        .unwrap_or(false)
}

fn handle_play(
    path: PathBuf,
    callback_data: &AudioCallbackData,
    state: &Arc<AtomicU8>,
    decoders: &Arc<Mutex<Vec<DecoderHandle>>>,
    event_tx: &Sender<AudioEvent>,
    sample_rate: u32,
) {
    let _guard = callback_data.flush_held_usb_audio();
    state.store(PlaybackState::Buffering as u8, Ordering::Relaxed);
    let _ = event_tx.try_send(AudioEvent::StateChanged(PlaybackState::Buffering));

    // A successor is invalidated only when a fade already consumed part of it
    // (seeking away mid-fade): its read position is mid-track, so it must be
    // respawned from the beginning after the new current source is installed.
    let mut invalidated_successor: Option<(SourceInfo, f32)> = None;
    let repeat_one = callback_data.is_repeat_one();
    {
        let mut sources = callback_data.sources.lock();
        if replay_keeps_successor(&sources, &path, PlaybackRange::default()) {
            if repeat_one {
                // Repeat One replay must start the same track from the top,
                // not hand off to a successor queued by an earlier mode.
                log::info!("[repeat-one] replay of current track: clearing queued successor");
                sources.clear_next();
            } else {
                log::info!("[crossfade] replay of current track: keeping queued successor");
                if callback_data.crossfade_active.load(Ordering::Relaxed)
                    || callback_data.crossfader.lock().is_active()
                {
                    invalidated_successor = sources
                        .next()
                        .map(|next| (next.info.clone(), next.replaygain_db()));
                }
            }
            sources.take_current();
        } else {
            if sources.has_next() {
                log::info!("[crossfade] play: dropping queued successor for the new track");
            }
            sources.stop();
        }
    }
    callback_data.crossfader.lock().reset();
    callback_data
        .crossfade_active
        .store(false, Ordering::Relaxed);

    match spawn_decoder(
        path.clone(),
        sample_rate,
        callback_data.channels(),
        None,
        callback_data,
    ) {
        Ok((source, handle)) => {
            source.set_replaygain_db(callback_data.get_replaygain_db());
            start_playback_source(source, handle, callback_data, state, decoders, event_tx);
            if let Some((info, replaygain_db)) = invalidated_successor {
                requeue_successor_from_info(
                    info,
                    replaygain_db,
                    callback_data,
                    decoders,
                    sample_rate,
                );
            }
        }
        Err(e) => {
            let _ = event_tx.try_send(AudioEvent::Error {
                message: format!("Failed to decode {}: {}", path.display(), e),
            });
            state.store(PlaybackState::Idle as u8, Ordering::Relaxed);
        }
    }
}

fn handle_play_prepared(
    source: AudioSource,
    decoder_handle: DecoderHandle,
    callback_data: &AudioCallbackData,
    state: &Arc<AtomicU8>,
    decoders: &Arc<Mutex<Vec<DecoderHandle>>>,
    event_tx: &Sender<AudioEvent>,
    sample_rate: u32,
) {
    let _guard = callback_data.flush_held_usb_audio();
    state.store(PlaybackState::Buffering as u8, Ordering::Relaxed);
    let _ = event_tx.try_send(AudioEvent::StateChanged(PlaybackState::Buffering));

    source.set_replaygain_db(callback_data.get_replaygain_db());

    let mut invalidated_successor: Option<(SourceInfo, f32)> = None;
    let repeat_one = callback_data.is_repeat_one();
    {
        let path = source.info.path.clone();
        let mut sources = callback_data.sources.lock();
        if replay_keeps_successor(&sources, &path, source.info.range) {
            if repeat_one {
                log::info!("[repeat-one] replay of current track: clearing queued successor");
                sources.clear_next();
            } else {
                log::info!("[crossfade] replay of current track: keeping queued successor");
                if callback_data.crossfade_active.load(Ordering::Relaxed)
                    || callback_data.crossfader.lock().is_active()
                {
                    invalidated_successor = sources
                        .next()
                        .map(|next| (next.info.clone(), next.replaygain_db()));
                }
            }
            sources.take_current();
        } else {
            if sources.has_next() {
                log::info!("[crossfade] play: dropping queued successor for the new track");
            }
            sources.stop();
        }
    }
    callback_data.crossfader.lock().reset();
    callback_data
        .crossfade_active
        .store(false, Ordering::Relaxed);

    start_playback_source(
        source,
        decoder_handle,
        callback_data,
        state,
        decoders,
        event_tx,
    );

    if let Some((info, replaygain_db)) = invalidated_successor {
        requeue_successor_from_info(info, replaygain_db, callback_data, decoders, sample_rate);
    }
}

fn handle_set_repeat_one(
    enabled: bool,
    callback_data: &AudioCallbackData,
    state: &AtomicU8,
    event_tx: &Sender<AudioEvent>,
) {
    let mut sources = callback_data.sources.lock();
    callback_data.set_repeat_one(enabled);
    if !enabled {
        return;
    }

    // Progress and the UI already follow the incoming source. Finish a fade
    // that has started, without rewinding or falling back to the outgoing song.
    let mut crossfader = callback_data.crossfader.lock();
    if callback_data.crossfade_active.load(Ordering::Relaxed) && sources.has_next() {
        if let Some(retired) = sources.advance_to_next() {
            callback_data.report_track_finished(retired, sources.current());
        }
    } else {
        sources.clear_next();
    }
    crossfader.reset();
    callback_data
        .crossfade_active
        .store(false, Ordering::Relaxed);
    callback_data
        .next_ready_reported
        .store(true, Ordering::Relaxed);
    callback_data.publish_progress_snapshot(&sources);
    if state.load(Ordering::Relaxed) == PlaybackState::Crossfading as u8 {
        state.store(PlaybackState::Playing as u8, Ordering::Relaxed);
        let _ = event_tx.try_send(AudioEvent::StateChanged(PlaybackState::Playing));
    }
}

fn handle_queue_next(
    path: PathBuf,
    callback_data: &AudioCallbackData,
    decoders: &Arc<Mutex<Vec<DecoderHandle>>>,
    event_tx: &Sender<AudioEvent>,
    sample_rate: u32,
) {
    if callback_data.is_repeat_one() {
        log::info!("[repeat-one] ignoring queue request for {}", path.display());
        return;
    }

    match spawn_decoder(
        path.clone(),
        sample_rate,
        callback_data.channels(),
        None,
        callback_data,
    ) {
        Ok((source, handle)) => {
            source.set_replaygain_db(callback_data.get_replaygain_db());
            queue_playback_source(source, handle, callback_data, decoders);
        }
        Err(e) => {
            let _ = event_tx.try_send(AudioEvent::Error {
                message: format!("Failed to decode next track {}: {}", path.display(), e),
            });
        }
    }
}

fn handle_queue_next_prepared(
    source: AudioSource,
    decoder_handle: DecoderHandle,
    callback_data: &AudioCallbackData,
    decoders: &Arc<Mutex<Vec<DecoderHandle>>>,
) {
    if callback_data.is_repeat_one() {
        log::info!(
            "[repeat-one] ignoring prepared queue request for {}",
            source.info.path.display()
        );
        decoder_handle.stop();
        return;
    }
    source.set_replaygain_db(callback_data.get_replaygain_db());
    queue_playback_source(source, decoder_handle, callback_data, decoders);
}

fn start_playback_source(
    mut source: AudioSource,
    decoder_handle: DecoderHandle,
    callback_data: &AudioCallbackData,
    state: &Arc<AtomicU8>,
    decoders: &Arc<Mutex<Vec<DecoderHandle>>>,
    event_tx: &Sender<AudioEvent>,
) {
    source.set_ready();
    source.set_playing();

    {
        let mut sources = callback_data.sources.lock();
        sources.set_current(source);
        callback_data.publish_progress_snapshot(&sources);
    }
    callback_data.set_paused(false);
    decoders.lock().push(decoder_handle);

    state.store(PlaybackState::Playing as u8, Ordering::Relaxed);
    let _ = event_tx.try_send(AudioEvent::StateChanged(PlaybackState::Playing));
}

fn queue_playback_source(
    mut source: AudioSource,
    decoder_handle: DecoderHandle,
    callback_data: &AudioCallbackData,
    decoders: &Arc<Mutex<Vec<DecoderHandle>>>,
) {
    source.set_ready();

    callback_data.sources.lock().queue_next(source);
    // Install time is not readiness: arm the report latch, and let the
    // command loop emit NextTrackReady once real audio is buffered.
    callback_data
        .next_ready_reported
        .store(false, Ordering::Relaxed);
    decoders.lock().push(decoder_handle);
}

/// Emit [`AudioEvent::NextTrackReady`] once the queued successor actually holds
/// audio, instead of at install time when its decoder may still fail.
///
/// The lock-free latch keeps this free in the common case: it starts `true`
/// ("nothing to report"), is armed by queueing a successor, and only then does
/// the command loop take the sources lock each iteration until the successor
/// is playable.
fn report_next_ready(callback_data: &AudioCallbackData, event_tx: &Sender<AudioEvent>) {
    if callback_data.next_ready_reported.load(Ordering::Relaxed) {
        return;
    }

    let sources = callback_data.sources.lock();
    if !sources.has_next() {
        // The waiter (e.g. a failed successor respawn) went away; re-arm the
        // latch so the command loop stops taking the sources lock.
        drop(sources);
        callback_data
            .next_ready_reported
            .store(true, Ordering::Relaxed);
        return;
    }
    if !sources.next_has_enough_buffer(0.1) {
        return;
    }
    let source = sources.next().map(AudioSource::identity);
    drop(sources);

    callback_data
        .next_ready_reported
        .store(true, Ordering::Relaxed);
    if let Some(source) = source {
        let _ = event_tx.try_send(AudioEvent::NextTrackReady { source });
    }
}

/// Scheduling margin for the lock-free near-end precheck. A progress snapshot
/// can be one callback old, so the command loop starts taking the realtime
/// locks slightly before the authoritative fade threshold.
const CROSSFADE_NEAR_END_MARGIN_SECS: f64 = 0.25;

/// Conservative lock-free gate for auto-crossfade. Returns `false` only when
/// the published progress proves the current track is farther from its end
/// than one (clamped) fade plus a small margin. Unknown durations and missing
/// snapshots fall through to the authoritative check under the locks.
fn auto_crossfade_may_be_near_end(callback_data: &AudioCallbackData) -> bool {
    let configured = f32::from_bits(
        callback_data
            .crossfade_configured_secs_bits
            .load(Ordering::Relaxed),
    );
    if configured <= 0.0 {
        return true;
    }
    let Some(progress) = callback_data.progress_snapshot() else {
        return true;
    };
    let duration = progress.duration_secs.unwrap_or(0.0);
    if duration <= 0.0 {
        return true;
    }
    let remaining = duration - progress.position_secs;
    if !remaining.is_finite() || remaining <= 0.0 {
        return true;
    }
    let effective = clamp_crossfade_secs(configured, duration) as f64;
    if effective <= 0.0 {
        return true;
    }
    remaining <= effective + CROSSFADE_NEAR_END_MARGIN_SECS
}

/// Start the automatic crossfade when the current track is near its end and the
/// queued successor has buffered audio.
///
/// Both locks are held across the entire check+start to prevent the audio
/// callback from doing a hard gapless transition between the remaining check
/// and the `crossfader.start()` call. Skipped entirely in passthrough
/// (bit-perfect) and under 432 Hz tuning (see [`AudioCallbackData::is_crossfade_allowed`]).
///
/// `near_end_logged` throttles a diagnostic to one line per approach so a
/// successor that never becomes ready is visible in logcat instead of failing
/// silently. Returns `true` when a fade was started.
fn maybe_start_auto_crossfade(
    callback_data: &AudioCallbackData,
    state: &Arc<AtomicU8>,
    event_tx: &Sender<AudioEvent>,
    near_end_logged: &mut bool,
) -> bool {
    if callback_data.is_repeat_one() {
        *near_end_logged = false;
        return false;
    }

    if !callback_data.is_crossfade_allowed() {
        return false;
    }

    // Fast path: if a crossfade is already in flight there is nothing to
    // trigger. Read the lock-free mirror so the real-time callback's
    // `crossfader` try_lock is never contended during the fade (a failed
    // try_lock drops the fade gains and emits the outgoing track at full
    // volume = audible chopping).
    if callback_data.crossfade_active.load(Ordering::Relaxed) {
        return false;
    }

    // Disabled crossfade is the common case. Check the lock-free mirror before
    // taking the source/crossfader locks that the real-time callback needs.
    if !callback_data.crossfade_configured.load(Ordering::Relaxed) {
        return false;
    }

    // Avoid taking the realtime locks for the whole track: the published
    // progress can prove the fade threshold is still far away.
    if !auto_crossfade_may_be_near_end(callback_data) {
        *near_end_logged = false;
        return false;
    }

    let sources = callback_data.sources.lock();
    let mut crossfader = callback_data.crossfader.lock();
    let configured = crossfader.configured_duration_secs();
    if !(crossfader.is_enabled()
        && !crossfader.is_active()
        && sources.has_next()
        && configured > 0.0)
    {
        *near_end_logged = false;
        return false;
    }

    let Some(current) = sources.current() else {
        *near_end_logged = false;
        return false;
    };

    let remaining = current.remaining_secs();
    // Clamp the fade to at most half the track so a short source does not have
    // its start eaten by the fade-in.
    let effective = clamp_crossfade_secs(configured, current.info.duration_secs);
    if !(effective > 0.0 && remaining > 0.0 && remaining <= effective as f64) {
        *near_end_logged = false;
        return false;
    }

    // Do not start fading into an empty or still-loading decoder. A small
    // prebuffer also tolerates startup scheduling jitter without requiring the
    // entire fade (up to 12s) to fit in the source ring.
    if !sources.next_has_enough_buffer(0.1) {
        if !*near_end_logged {
            let next_buffered_secs = sources
                .next()
                .map(|next| {
                    let samples_per_second =
                        (next.info.output_sample_rate as f64 * next.info.channels as f64).max(1.0);
                    next.buffered_samples() as f64 / samples_per_second
                })
                .unwrap_or(0.0);
            log::info!(
                "[crossfade] near end without fade: remaining={:.2}s effective={:.2}s next_buffered={:.2}s",
                remaining,
                effective,
                next_buffered_secs
            );
            *near_end_logged = true;
        }
        return false;
    }

    let from = sources.current().map(AudioSource::identity);
    let to = sources.next().map(AudioSource::identity);

    crossfader.set_active_duration_secs(effective);
    crossfader.start();
    callback_data
        .crossfade_active
        .store(true, Ordering::Relaxed);
    state.store(PlaybackState::Crossfading as u8, Ordering::Relaxed);
    let _ = event_tx.try_send(AudioEvent::StateChanged(PlaybackState::Crossfading));
    if let (Some(from), Some(to)) = (from, to) {
        log::info!(
            "[crossfade] auto fade started: remaining={:.2}s duration={:.2}s from={} to={}",
            remaining,
            effective,
            from.path,
            to.path
        );
        let _ = event_tx.try_send(AudioEvent::CrossfadeStarted { from, to });
    }
    *near_end_logged = false;
    true
}

/// Re-queue a successor from the beginning after a seek or replay invalidated
/// the original source's read position (its decoder was stopped mid-track).
///
/// Returns `false` when the successor could not be respawned; its stale source
/// is then dropped so a later fade/gapless swap never plays mid-track garbage.
fn requeue_successor_from_info(
    info: SourceInfo,
    replaygain_db: f32,
    callback_data: &AudioCallbackData,
    decoders: &Arc<Mutex<Vec<DecoderHandle>>>,
    sample_rate: u32,
) -> bool {
    let channels = callback_data.channels();
    let spawn_result = if let Some((url, headers)) = info.http_origin.as_ref() {
        probe_http(url, headers.clone())
            .map_err(|e| anyhow::anyhow!("{}", e))
            .and_then(|probe_result| {
                DecoderThread::spawn_from_probe_result(
                    probe_result,
                    sample_rate,
                    channels,
                    None,
                    info.range,
                )
                .map(|(source, thread)| (source, DecoderHandle::Symphonia(thread)))
                .map_err(|e| anyhow::anyhow!("{}", e))
            })
    } else {
        spawn_decoder_in_range(
            info.path.clone(),
            sample_rate,
            channels,
            None,
            info.range,
            callback_data,
        )
    };

    match spawn_result {
        Ok((source, handle)) => {
            source.set_replaygain_db(replaygain_db);
            queue_playback_source(source, handle, callback_data, decoders);
            log::info!(
                "[crossfade] successor re-queued after invalidation: {}",
                info.path.display()
            );
            true
        }
        Err(e) => {
            log::warn!(
                "[crossfade] could not re-queue successor {}: {}",
                info.path.display(),
                e
            );
            callback_data.sources.lock().clear_next();
            false
        }
    }
}

/// Clamp the crossfade duration for a track of `track_total_secs`.
///
/// The fade is capped at half the track length so the fade-in never eats more
/// than the first half of a short source. Tracks whose duration is unknown
/// (`<= 0.0`) use the configured duration unchanged. The caller must skip
/// crossfade when the returned value is `<= 0.0` (only possible when
/// `configured` itself is `<= 0.0`).
fn clamp_crossfade_secs(configured: f32, track_total_secs: f64) -> f32 {
    if track_total_secs <= 0.0 {
        return configured;
    }
    let half = (track_total_secs * 0.5) as f32;
    configured.min(half)
}

/// Pick the source whose progress the UI should display.
///
/// Dart hands the playlist UI over to the incoming track the moment a crossfade
/// starts, so progress must follow the same handoff. Reporting the fading-out
/// source would let the position run past the incoming track's duration.
fn progress_source<'a>(
    crossfade_active: bool,
    sources: &'a SourceProvider,
) -> Option<&'a AudioSource> {
    if crossfade_active {
        sources.next().or_else(|| sources.current())
    } else {
        sources.current()
    }
}

fn handle_skip_to_next(
    callback_data: &AudioCallbackData,
    state: &Arc<AtomicU8>,
    event_tx: &Sender<AudioEvent>,
) {
    let paused = callback_data.is_paused();
    let _guard = paused.then(|| callback_data.usb_render_gate.lock());
    let mut sources = callback_data.sources.lock();
    let mut crossfader = callback_data.crossfader.lock();

    if !sources.has_next() {
        return;
    }

    // Manual skip crossfades when allowed (DSP path, no 432 Hz tuning) and the
    // fade length is sane for the incoming track; otherwise hard-cut.
    let started = if callback_data.is_crossfade_allowed()
        && crossfader.is_enabled()
        && !crossfader.is_active()
    {
        let configured = crossfader.configured_duration_secs();
        let next_total = sources.next().map(|s| s.info.duration_secs).unwrap_or(0.0);
        let effective = clamp_crossfade_secs(configured, next_total);
        if configured > 0.0 && effective > 0.0 {
            let from = sources.current().map(AudioSource::identity);
            let to = sources.next().map(AudioSource::identity);
            crossfader.set_active_duration_secs(effective);
            crossfader.start();
            callback_data
                .crossfade_active
                .store(crossfader.is_active(), Ordering::Relaxed);
            state.store(PlaybackState::Crossfading as u8, Ordering::Relaxed);
            let _ = event_tx.try_send(AudioEvent::StateChanged(PlaybackState::Crossfading));
            if let (Some(from), Some(to)) = (from, to) {
                let _ = event_tx.try_send(AudioEvent::CrossfadeStarted { from, to });
            }
            true
        } else {
            false
        }
    } else {
        false
    };

    if !started {
        // Immediate transition
        if paused {
            callback_data.request_output_flush();
        }
        sources.advance_to_next();
        state.store(PlaybackState::Playing as u8, Ordering::Relaxed);
    }
}

fn handle_seek(
    position_secs: f64,
    callback_data: &AudioCallbackData,
    state: &Arc<AtomicU8>,
    decoders: &Arc<Mutex<Vec<DecoderHandle>>>,
    event_tx: &Sender<AudioEvent>,
    sample_rate: u32,
) {
    let _guard = callback_data.usb_render_gate.lock();
    if callback_data
        .sources
        .lock()
        .current()
        .is_some_and(|source| source.is_lab())
    {
        // Lab excerpts are short and restart from the beginning; seeking is
        // neither needed nor a valid file re-spawn for a synthetic source.
        return;
    }
    let target_secs = position_secs.max(0.0);

    // The Dart UI hands the playlist over to the incoming track the moment a
    // crossfade starts (and progress follows it via `progress_source`), so a
    // seek during the fade must land in the incoming track, not the fading-out
    // one. As a side effect the seek then ends the fade: the outgoing source is
    // retired and the incoming source becomes the sole current.
    let (path, range, http_origin, replaygain_db, playback_id, successor, retire_current) = {
        let sources = callback_data.sources.lock();
        // Same predicate `progress_source` uses for progress: while the fade is
        // in flight the incoming source is the audible track, so the seek must
        // target it and retire the fading-out current (identity, not path: a
        // repeated path must not silently change which source is replaced).
        let crossfading =
            callback_data.crossfade_active.load(Ordering::Relaxed) && sources.next().is_some();
        let successor = sources
            .next()
            .map(|next| (next.info.clone(), next.replaygain_db()));
        if crossfading {
            let incoming = sources.next().unwrap();
            (
                incoming.info.path.clone(),
                incoming.info.range,
                incoming.info.http_origin.clone(),
                incoming.replaygain_db(),
                incoming.playback_id,
                successor,
                true,
            )
        } else {
            match sources.current() {
                Some(s) => (
                    s.info.path.clone(),
                    s.info.range,
                    s.info.http_origin.clone(),
                    s.replaygain_db(),
                    s.playback_id,
                    successor,
                    false,
                ),
                None => (
                    PathBuf::new(),
                    PlaybackRange::default(),
                    None,
                    0.0,
                    0,
                    None,
                    false,
                ),
            }
        }
    };

    if path.as_os_str().is_empty() {
        let _ = event_tx.try_send(AudioEvent::Error {
            message: "Seek failed: no track loaded".to_string(),
        });
        return;
    }

    callback_data.request_output_flush();
    let was_paused = callback_data.is_paused();

    state.store(PlaybackState::Buffering as u8, Ordering::Relaxed);
    let _ = event_tx.try_send(AudioEvent::StateChanged(PlaybackState::Buffering));

    // A seek that targets the current source replaces only it. The queued
    // successor (and its decoder) must survive: the Dart side keeps its
    // queued-track state across a seek and never re-queues, so dropping the
    // successor here turned the end-of-track handoff into a full reload
    // instead of a crossfade/gapless swap. A mid-fade seek instead targets the
    // successor, so both slots are cleared and the successor is respawned as
    // the new current below.
    let fade_was_active = callback_data.crossfade_active.load(Ordering::Relaxed)
        || callback_data.crossfader.lock().is_active();
    let retired_source = if retire_current {
        let mut sources = callback_data.sources.lock();
        let retired = sources.take_current();
        sources.clear_next();
        retired
    } else {
        callback_data.sources.lock().take_current()
    };
    callback_data.crossfader.lock().reset();
    callback_data.pitch_shifter.lock().reset();
    callback_data
        .crossfade_active
        .store(false, Ordering::Relaxed);
    *callback_data.speed_frac_pos.lock() = 0.0;

    // The old current decoder exits on its source's stop signal and is reaped
    // by the command loop. When a fade was in flight the successor already
    // consumed part of its source, so stop every decoder now and respawn it
    // from the beginning once the new current is installed. A mid-fade seek
    // promotes that successor to current, so the respawn picks up the seek
    // target and the faded-out source's completion is reported explicitly
    // below (the Dart handoff bookkeeping keys on that TrackEnded).
    if fade_was_active {
        let mut active_decoders = decoders.lock();
        for decoder in active_decoders.drain(..) {
            decoder.stop();
        }
    }

    // HTTP sources (Jellyfin/Subsonic/WebDAV): SourceInfo.path is a URL label
    // with the auth query stripped, so spawn_decoder would try to open it as a
    // local file and fail -> engine Idle -> playback stuck. Re-probe the
    // ranged stream and spawn the decoder with a start position; decode_thread
    // then seeks the HttpMediaSource to the target byte range.
    let spawn_result = if let Some((url, headers)) = http_origin.as_ref() {
        match probe_http(url, headers.clone()) {
            Ok(probe_result) => DecoderThread::spawn_from_probe_result(
                probe_result,
                sample_rate,
                callback_data.channels(),
                Some(target_secs),
                range,
            )
            .map(|(s, h)| (s, DecoderHandle::Symphonia(h)))
            .map_err(|e| anyhow::anyhow!("{}", e)),
            Err(e) => Err(anyhow::anyhow!("{}", e)),
        }
    } else {
        spawn_decoder_in_range(
            path.clone(),
            sample_rate,
            callback_data.channels(),
            Some(target_secs),
            range,
            callback_data,
        )
    };

    match spawn_result {
        Ok((mut source, handle)) => {
            source.playback_id = playback_id;
            source.set_replaygain_db(replaygain_db);
            source.set_ready();
            if !was_paused {
                source.set_playing();
            }

            {
                let mut sources = callback_data.sources.lock();
                sources.set_current(source);
                callback_data.publish_progress_snapshot(&sources);
            }
            callback_data.set_paused(was_paused);
            decoders.lock().push(handle);

            if retire_current {
                // A mid-fade seek retires the outgoing track. Publish its
                // completion so the Dart handoff bookkeeping observes the same
                // TrackEnded it would get from a naturally finished crossfade
                // (the fade is already reset, so this cannot finish it twice).
                // The seek consumed the incoming source instead of leaving it
                // queued, so only the successor check below may re-queue the
                // following track.
                if let Some(retired) = retired_source {
                    let _ = callback_data.finished_tracks.try_send(FinishedTrack {
                        source: retired,
                        next_playback_id: Some(playback_id),
                    });
                }
            } else if fade_was_active {
                if let Some((next_info, next_replaygain_db)) = successor {
                    requeue_successor_from_info(
                        next_info,
                        next_replaygain_db,
                        callback_data,
                        decoders,
                        sample_rate,
                    );
                }
            }

            let next_state = if was_paused {
                PlaybackState::Paused
            } else {
                PlaybackState::Playing
            };
            state.store(next_state as u8, Ordering::Relaxed);
            let _ = event_tx.try_send(AudioEvent::StateChanged(next_state));
        }
        Err(e) => {
            if fade_was_active {
                // The fade consumed part of the successor; without a live
                // current it cannot be respawned from a known position.
                callback_data.sources.lock().clear_next();
            }
            let _ = event_tx.try_send(AudioEvent::Error {
                message: format!(
                    "Seek failed for {} to {:.2}s: {}",
                    path.display(),
                    target_secs,
                    e
                ),
            });
            state.store(PlaybackState::Idle as u8, Ordering::Relaxed);
            let _ = event_tx.try_send(AudioEvent::StateChanged(PlaybackState::Idle));
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::audio::source::{AudioSource, SourceInfo};
    use crossbeam_channel::bounded;
    use std::path::PathBuf;

    fn build_source_with_path(
        path: &str,
        samples: &[f32],
        sample_rate: u32,
        channels: usize,
    ) -> AudioSource {
        let duration_secs = samples.len() as f64 / channels as f64 / sample_rate as f64;
        let info = SourceInfo {
            path: PathBuf::from(path),
            range: PlaybackRange::default(),
            original_sample_rate: sample_rate,
            output_sample_rate: sample_rate,
            channels,
            source_channels: channels,
            bits_per_sample: None,
            dsd_mode: None,
            resampled: false,
            remixed: false,
            total_samples: samples.len() as u64,
            duration_secs,
            http_origin: None,
        };
        let (mut source, mut producer) = AudioSource::new(info);

        assert_eq!(producer.write(samples), samples.len());
        producer.finish();
        source.set_ready();
        source.set_playing();
        source
    }

    fn build_source(samples: &[f32], sample_rate: u32, channels: usize) -> AudioSource {
        build_source_with_path("test.wav", samples, sample_rate, channels)
    }

    fn queued_source_info(path: &str, sample_rate: u32, channels: usize) -> SourceInfo {
        SourceInfo {
            path: PathBuf::from(path),
            range: PlaybackRange::default(),
            original_sample_rate: sample_rate,
            output_sample_rate: sample_rate,
            channels,
            source_channels: channels,
            bits_per_sample: None,
            dsd_mode: None,
            resampled: false,
            remixed: false,
            total_samples: sample_rate as u64 * channels as u64 * 2,
            duration_secs: 2.0,
            http_origin: None,
        }
    }

    fn build_callback_data(sample_rate: u32, channels: usize) -> AudioCallbackData {
        let (finished_tx, _finished_rx) = bounded(8);
        AudioCallbackData::new(
            sample_rate,
            channels,
            finished_tx,
            PipelineMode::Dsp,
            EngineDsdMode::Pcm,
        )
    }

    fn build_passthrough_callback_data(sample_rate: u32, channels: usize) -> AudioCallbackData {
        let (finished_tx, _finished_rx) = bounded(8);
        AudioCallbackData::new(
            sample_rate,
            channels,
            finished_tx,
            PipelineMode::Passthrough,
            EngineDsdMode::Pcm,
        )
    }

    fn build_dsd_engine_callback_data(mode: EngineDsdMode) -> AudioCallbackData {
        let (finished_tx, _finished_rx) = bounded(8);
        // Native-DSD DAP engines run their (raw bypass) pipeline as Dop.
        let pipeline = if mode == EngineDsdMode::Pcm {
            PipelineMode::Dsp
        } else {
            PipelineMode::Dop
        };
        let data = AudioCallbackData::new(352_800, 2, finished_tx, pipeline, mode);
        data.reconfigure_sample_rate(352_800);
        data
    }

    #[test]
    fn leaving_raw_override_restores_selected_pcm_processing() {
        let data = build_passthrough_callback_data(192_000, 2);
        data.set_dop_override(true);
        data.set_base_pipeline_mode(PipelineMode::Dsp);
        assert!(data.is_dop());

        data.set_dop_override(false);
        assert!(!data.is_dop());
        assert!(!data.is_passthrough());

        data.set_base_pipeline_mode(PipelineMode::Passthrough);
        data.set_dop_override(true);
        data.set_dop_override(false);
        assert!(data.is_passthrough());
    }

    #[test]
    fn wire_mode_scratch_buffers_do_not_scale_with_transport_rate() {
        let (finished_tx, _finished_rx) = bounded(8);
        let data = AudioCallbackData::new(
            5_644_800,
            2,
            finished_tx,
            PipelineMode::Dop,
            EngineDsdMode::Dop,
        );

        assert_eq!(data.mix_buffer_a.lock().len(), 8192 * 2);
        assert_eq!(data.mix_buffer_b.lock().len(), 8192 * 2);
        assert_eq!(data.speed_buffer.lock().len(), 8192 * 2 * 3);
    }

    fn put_u32_le(buf: &mut [u8], offset: usize, value: u32) {
        buf[offset..offset + 4].copy_from_slice(&value.to_le_bytes());
    }

    fn put_u64_le(buf: &mut [u8], offset: usize, value: u64) {
        buf[offset..offset + 8].copy_from_slice(&value.to_le_bytes());
    }

    /// Minimal stereo DSD64 DSF container. Mirrors the fixture the decoder
    /// integration tests build; the engine respawn tests need a real DSD
    /// file so `spawn_decoder` takes the DSD path.
    fn write_dsd_stereo_dsf(path: &std::path::Path, audio: &[u8]) {
        let mut buf = vec![0u8; 92];
        buf[0..4].copy_from_slice(b"DSD ");
        put_u64_le(&mut buf, 4, 28);
        put_u64_le(&mut buf, 12, 92 + audio.len() as u64);
        put_u64_le(&mut buf, 20, 0);
        buf[28..32].copy_from_slice(b"fmt ");
        put_u64_le(&mut buf, 32, 52);
        put_u32_le(&mut buf, 40, 1);
        put_u32_le(&mut buf, 44, 0);
        put_u32_le(&mut buf, 48, 2);
        put_u32_le(&mut buf, 52, 2);
        put_u32_le(&mut buf, 56, 2_822_400);
        put_u32_le(&mut buf, 60, 1);
        put_u64_le(&mut buf, 64, ((audio.len() / 2) * 8) as u64);
        put_u32_le(&mut buf, 72, 4096);
        put_u32_le(&mut buf, 76, 0);
        buf[80..84].copy_from_slice(b"data");
        put_u64_le(&mut buf, 84, 12 + audio.len() as u64);
        buf.extend_from_slice(audio);
        std::fs::write(path, &buf).unwrap();
    }

    fn run_callback(data: &AudioCallbackData, output_len: usize) -> Vec<f32> {
        let (event_tx, _event_rx) = bounded::<AudioEvent>(8);
        let mut output = vec![123.0; output_len];
        audio_callback(&mut output, data, &event_tx);
        output
    }

    #[test]
    fn engine_dsd_mode_roundtrips_and_defaults_to_pcm() {
        assert_eq!(
            build_callback_data(48_000, 2).engine_dsd_mode(),
            EngineDsdMode::Pcm
        );
        assert_eq!(
            build_dsd_engine_callback_data(EngineDsdMode::Native).engine_dsd_mode(),
            EngineDsdMode::Native
        );
        assert_eq!(
            build_dsd_engine_callback_data(EngineDsdMode::Dop).engine_dsd_mode(),
            EngineDsdMode::Dop
        );
    }

    /// Regression for DSD silence after seeking on a native-DSD DAP.
    ///
    /// A native-DSD engine runs its raw bypass as [`PipelineMode::Dop`], so a
    /// respawn that infers DoP from the pipeline flag spawns a DoP decoder
    /// into a native stream. The native render loop reads only each word's low
    /// byte, and a DoP word's low byte is always 0x00 — silence. The respawn
    /// must follow the payload format recorded at engine creation instead.
    #[test]
    fn dsd_respawn_matches_engine_payload_format_not_pipeline_flags() {
        let path = std::env::temp_dir().join(format!(
            "flick_engine_dsd_respawn_{}.dsf",
            std::process::id()
        ));
        write_dsd_stereo_dsf(&path, &[0x69u8; 16_384]);

        let native_engine = build_dsd_engine_callback_data(EngineDsdMode::Native);
        // The bug required this combination: native payload, Dop pipeline.
        assert!(native_engine.is_dop());
        assert_eq!(native_engine.engine_dsd_mode(), EngineDsdMode::Native);

        let (source, handle) =
            spawn_decoder(path.clone(), 352_800, 2, Some(0.25), &native_engine).unwrap();
        assert_eq!(
            source.info.output_sample_rate, 352_800,
            "a native engine must respawn a native decoder after seek"
        );
        assert_ne!(
            source.info.output_sample_rate, 176_400,
            "176 400 Hz is the DoP carrier the old inference selected"
        );
        drop(handle);

        let dop_engine = build_dsd_engine_callback_data(EngineDsdMode::Dop);
        let (dop_source, dop_handle) =
            spawn_decoder(path.clone(), 176_400, 2, Some(0.25), &dop_engine).unwrap();
        assert_eq!(
            dop_source.info.output_sample_rate, 176_400,
            "a DoP engine must still respawn a DoP decoder"
        );
        drop(dop_handle);

        let pcm_engine = build_dsd_engine_callback_data(EngineDsdMode::Pcm);
        let (pcm_source, pcm_handle) =
            spawn_decoder(path.clone(), 176_400, 2, None, &pcm_engine).unwrap();
        assert_eq!(
            pcm_source.info.output_sample_rate, 176_400,
            "a PCM-decimation engine respawns the PCM decimation pipeline"
        );
        drop(pcm_handle);

        let _ = std::fs::remove_file(&path);
    }

    #[test]
    fn crossfade_callback_renders_both_tracks_and_can_fade_again() {
        let data = build_callback_data(48_000, 2);
        let outgoing: Vec<f32> = (0..96_000).flat_map(|_| [0.25, 0.0]).collect();
        let incoming: Vec<f32> = (0..96_000).flat_map(|_| [0.0, 0.25]).collect();
        {
            let mut sources = data.sources.lock();
            sources.set_current(build_source(&outgoing, 48_000, 2));
            sources.queue_next(build_source(&incoming, 48_000, 2));
        }
        {
            let mut fade = data.crossfader.lock();
            fade.set_enabled(true);
            fade.set_duration(1.0);
            fade.set_curve(crate::audio::crossfader::CrossfadeCurve::Linear);
            fade.start();
        }
        data.crossfade_active.store(true, Ordering::Relaxed);

        let output = run_callback(&data, 48_000);
        let midpoint = run_callback(&data, 48_000);
        assert!((output[0] - 0.25).abs() < 1e-6);
        assert!(output[1].abs() < 1e-6);
        assert!((midpoint[0] - 0.125).abs() < 1e-6);
        assert!(
            (midpoint[1] - 0.125).abs() < 1e-6,
            "the incoming track must actually reach the rendered output"
        );
        assert!(!data.crossfade_active.load(Ordering::Relaxed));
        assert_eq!(
            data.sources.lock().current().unwrap().position_samples(),
            96_000
        );

        // The incoming source continues from its consumed fade-in position,
        // and the same callback/crossfader can mix a third track afterwards.
        data.sources
            .lock()
            .queue_next(build_source(&outgoing, 48_000, 2));
        data.crossfader.lock().start();
        data.crossfade_active.store(true, Ordering::Relaxed);
        run_callback(&data, 48_000);
        let midpoint = run_callback(&data, 48_000);
        assert!((midpoint[0] - 0.125).abs() < 1e-6);
        assert!((midpoint[1] - 0.125).abs() < 1e-6);
        assert!(!data.crossfade_active.load(Ordering::Relaxed));
        let continued = run_callback(&data, 4);
        assert_eq!(continued, vec![0.25, 0.0, 0.25, 0.0]);
    }

    #[test]
    fn crossfade_lock_contention_must_not_consume_or_hard_advance_sources() {
        let (finished_tx, finished_rx) = bounded(8);
        let data = AudioCallbackData::new(
            48_000,
            2,
            finished_tx,
            PipelineMode::Dsp,
            EngineDsdMode::Pcm,
        );
        {
            let mut sources = data.sources.lock();
            sources.set_current(build_source(&[0.25, 0.25], 48_000, 2));
            sources.queue_next(build_source(&[0.5; 8], 48_000, 2));
        }
        let mut fade = data.crossfader.lock();
        fade.set_enabled(true);
        fade.set_duration(1.0);
        fade.start();
        data.crossfade_active.store(true, Ordering::Relaxed);

        let output = run_callback(&data, 4);
        assert_eq!(output, vec![0.0; 4]);
        let sources = data.sources.lock();
        assert_eq!(sources.current().unwrap().position_samples(), 0);
        assert_eq!(sources.next().unwrap().position_samples(), 0);
        assert!(
            finished_rx.try_recv().is_err(),
            "contention must not end the outgoing track"
        );
        assert!(data.crossfade_active.load(Ordering::Relaxed));
    }

    #[test]
    fn replay_of_current_track_keeps_successor() {
        let mut provider = SourceProvider::new(48_000, 2);
        provider.set_current(build_source_with_path("a.flac", &[0.25, 0.25], 48_000, 2));
        provider.queue_next(build_source_with_path("b.flac", &[0.5, 0.5], 48_000, 2));

        assert!(replay_keeps_successor(
            &provider,
            std::path::Path::new("a.flac"),
            PlaybackRange::default()
        ));
        assert!(!replay_keeps_successor(
            &provider,
            std::path::Path::new("b.flac"),
            PlaybackRange::default(),
        ));

        // The seek/replay primitive keeps the successor queued.
        provider.take_current();
        assert!(!replay_keeps_successor(
            &provider,
            std::path::Path::new("a.flac"),
            PlaybackRange::default(),
        ));
        assert!(provider.has_next());
    }

    #[test]
    fn changing_cue_segments_is_not_a_replay_of_the_shared_file() {
        let mut provider = SourceProvider::new(48_000, 2);
        let first = PlaybackRange {
            start_secs: 0.0,
            end_secs: Some(0.4),
        };
        let second = PlaybackRange {
            start_secs: 0.4,
            end_secs: None,
        };
        let mut current = build_source_with_path("album.flac", &[0.25; 8], 48_000, 2);
        current.info.range = first;
        provider.set_current(current);

        assert!(replay_keeps_successor(
            &provider,
            Path::new("album.flac"),
            first
        ));
        assert!(!replay_keeps_successor(
            &provider,
            Path::new("album.flac"),
            second
        ));
        assert!(!replay_keeps_successor(
            &provider,
            Path::new("album.flac"),
            PlaybackRange::default(),
        ));
    }

    #[test]
    fn same_file_cue_handoff_preserves_samples_and_the_finished_identity() {
        let (data, finished_rx) = build_callback_data_with_finished(48_000, 2);
        data.set_pipeline_mode(PipelineMode::Passthrough);
        let first = PlaybackRange {
            start_secs: 0.0,
            end_secs: Some(2.0 / 48_000.0),
        };
        let second = PlaybackRange {
            start_secs: 2.0 / 48_000.0,
            end_secs: None,
        };
        let mut outgoing = build_source_with_path("album.flac", &[0.1, -0.1, 0.2, -0.2], 48_000, 2);
        let mut incoming = build_source_with_path("album.flac", &[0.3, -0.3, 0.4, -0.4], 48_000, 2);
        outgoing.info.range = first;
        incoming.info.range = second;
        {
            let mut sources = data.sources.lock();
            sources.set_current(outgoing);
            sources.queue_next(incoming);
        }

        assert_eq!(
            run_callback(&data, 6),
            vec![0.1, -0.1, 0.2, -0.2, 0.3, -0.3]
        );
        let finished = finished_rx
            .try_recv()
            .expect("outgoing CUE segment finished");
        assert_eq!(finished.source.identity().range, first);
        assert!(finished_rx.try_recv().is_err(), "handoff is reported once");
        let sources = data.sources.lock();
        let current = sources.current().unwrap();
        assert_eq!(current.identity().range, second);
        assert_eq!(finished.next_playback_id, Some(current.playback_id));
        assert_eq!(current.position_samples(), 2);
    }

    #[test]
    fn auto_crossfade_starts_when_successor_is_buffered() {
        let data = build_callback_data(48_000, 2);
        let (event_tx, event_rx) = bounded::<AudioEvent>(8);
        {
            let mut sources = data.sources.lock();
            let outgoing = build_source(&[0.25; 96_000], 48_000, 2);
            // 1.0s track moved to 0.75s leaves 0.25s, inside the 0.5s fade.
            outgoing.set_position_secs(0.75);
            sources.set_current(outgoing);
            sources.queue_next(build_source(&[0.5; 96_000], 48_000, 2));
            data.publish_progress_snapshot(&sources);
        }
        {
            let mut fade = data.crossfader.lock();
            fade.set_enabled(true);
            fade.set_duration(0.5);
        }
        data.crossfade_configured.store(true, Ordering::Relaxed);
        data.crossfade_configured_secs_bits
            .store(0.5f32.to_bits(), Ordering::Relaxed);
        let state = Arc::new(AtomicU8::new(PlaybackState::Playing as u8));
        let mut near_end_logged = false;

        assert!(maybe_start_auto_crossfade(
            &data,
            &state,
            &event_tx,
            &mut near_end_logged
        ));

        assert!(data.crossfade_active.load(Ordering::Relaxed));
        assert!(data.crossfader.lock().is_active());
        assert_eq!(
            state.load(Ordering::Relaxed),
            PlaybackState::Crossfading as u8
        );
        let events: Vec<AudioEvent> = event_rx.try_iter().collect();
        assert!(
            events
                .iter()
                .any(|event| matches!(event, AudioEvent::CrossfadeStarted { .. })),
            "starting the fade must emit CrossfadeStarted"
        );
    }

    #[test]
    fn auto_crossfade_waits_until_successor_has_audio() {
        let data = build_callback_data(48_000, 2);
        let (event_tx, _event_rx) = bounded::<AudioEvent>(8);
        let (next, mut next_producer) =
            AudioSource::new(queued_source_info("next.flac", 48_000, 2));
        {
            let mut sources = data.sources.lock();
            let outgoing = build_source(&[0.25; 96_000], 48_000, 2);
            outgoing.set_position_secs(0.75);
            sources.set_current(outgoing);
            sources.queue_next(next);
        }
        {
            let mut fade = data.crossfader.lock();
            fade.set_enabled(true);
            fade.set_duration(0.5);
        }
        data.crossfade_configured.store(true, Ordering::Relaxed);
        let state = Arc::new(AtomicU8::new(PlaybackState::Playing as u8));
        let mut near_end_logged = false;

        // A single frame is not a playable prebuffer.
        assert_eq!(next_producer.write(&[0.1, 0.1]), 2);
        assert!(!maybe_start_auto_crossfade(
            &data,
            &state,
            &event_tx,
            &mut near_end_logged
        ));
        assert!(!data.crossfade_active.load(Ordering::Relaxed));

        // Enough audio buffered: the fade starts.
        let chunk = vec![0.1f32; 48_000];
        assert_eq!(next_producer.write(&chunk), chunk.len());
        assert!(maybe_start_auto_crossfade(
            &data,
            &state,
            &event_tx,
            &mut near_end_logged
        ));
        assert!(data.crossfade_active.load(Ordering::Relaxed));
    }

    #[test]
    fn next_ready_event_fires_only_after_buffered_audio() {
        let data = build_callback_data(48_000, 2);
        let (event_tx, event_rx) = bounded::<AudioEvent>(8);

        // Nothing queued: no event.
        report_next_ready(&data, &event_tx);
        assert!(event_rx.try_recv().is_err());

        let (next, mut producer) = AudioSource::new(queued_source_info("next.flac", 48_000, 2));
        data.sources.lock().queue_next(next);
        data.next_ready_reported.store(false, Ordering::Relaxed);

        // Queued but empty: still no event.
        report_next_ready(&data, &event_tx);
        assert!(event_rx.try_recv().is_err());

        // Once real audio is buffered the event reports the successor path.
        let chunk = vec![0.1f32; 24_000];
        assert_eq!(producer.write(&chunk), chunk.len());
        report_next_ready(&data, &event_tx);
        match event_rx.try_recv().expect("expected NextTrackReady") {
            AudioEvent::NextTrackReady { source } => assert_eq!(source.path, "next.flac"),
            other => panic!("expected NextTrackReady, got {:?}", other),
        }

        // Latched: queued readiness is reported exactly once.
        report_next_ready(&data, &event_tx);
        assert!(event_rx.try_recv().is_err());
    }

    #[test]
    fn progress_source_follows_the_incoming_track_during_a_crossfade() {
        let data = build_callback_data(48_000, 2);
        let outgoing = build_source_with_path("outgoing.flac", &[0.25; 8], 48_000, 2);
        let incoming = build_source_with_path("incoming.flac", &[0.5; 8], 48_000, 2);
        {
            let mut sources = data.sources.lock();
            sources.set_current(outgoing);
            sources.queue_next(incoming);
        }

        {
            let sources = data.sources.lock();
            let idle = progress_source(false, &sources).expect("current source");
            assert_eq!(idle.info.path, PathBuf::from("outgoing.flac"));

            let fading = progress_source(true, &sources).expect("incoming source");
            assert_eq!(fading.info.path, PathBuf::from("incoming.flac"));
        }

        // Without a queued successor the current source stays authoritative.
        data.sources.lock().clear_next();
        let sources = data.sources.lock();
        let fading_without_next = progress_source(true, &sources).expect("current source");
        assert_eq!(
            fading_without_next.info.path,
            PathBuf::from("outgoing.flac")
        );
    }

    /// Minimal 16-bit PCM WAV so the real Symphonia spawn path can be
    /// exercised without fixtures in the repo (`.wav` -> FileType::Standard).
    fn write_test_wav(path: &std::path::Path, sample_rate: u32, channels: u16, seconds: f32) {
        let frames = (sample_rate as f64 * seconds as f64) as u32;
        let data_bytes = frames * channels as u32 * 2;
        let mut bytes = Vec::with_capacity(44 + data_bytes as usize);
        bytes.extend_from_slice(b"RIFF");
        bytes.extend_from_slice(&(36 + data_bytes).to_le_bytes());
        bytes.extend_from_slice(b"WAVE");
        bytes.extend_from_slice(b"fmt ");
        bytes.extend_from_slice(&16u32.to_le_bytes());
        bytes.extend_from_slice(&1u16.to_le_bytes()); // PCM
        bytes.extend_from_slice(&channels.to_le_bytes());
        bytes.extend_from_slice(&sample_rate.to_le_bytes());
        bytes.extend_from_slice(&(sample_rate * channels as u32 * 2).to_le_bytes());
        bytes.extend_from_slice(&(channels * 2).to_le_bytes());
        bytes.extend_from_slice(&16u16.to_le_bytes());
        bytes.extend_from_slice(b"data");
        bytes.extend_from_slice(&data_bytes.to_le_bytes());
        bytes.resize(44 + data_bytes as usize, 0);
        std::fs::write(path, bytes).unwrap();
    }

    fn seek_test_fixtures(tag: &str) -> (PathBuf, PathBuf) {
        let dir = std::env::temp_dir();
        let current = dir.join(format!("flick_{}_{}_current.wav", tag, std::process::id()));
        let successor = dir.join(format!(
            "flick_{}_{}_successor.wav",
            tag,
            std::process::id()
        ));
        write_test_wav(&current, 48_000, 2, 1.0);
        write_test_wav(&successor, 48_000, 2, 1.0);
        (current, successor)
    }

    fn load_current_and_successor(
        data: &AudioCallbackData,
        decoders: &Arc<Mutex<Vec<DecoderHandle>>>,
        current_path: &Path,
        successor_path: &Path,
    ) {
        let (current, current_handle) =
            spawn_decoder(current_path.to_path_buf(), 48_000, 2, None, data).unwrap();
        data.sources.lock().set_current(current);
        decoders.lock().push(current_handle);

        let (successor, successor_handle) =
            spawn_decoder(successor_path.to_path_buf(), 48_000, 2, None, data).unwrap();
        data.sources.lock().queue_next(successor);
        decoders.lock().push(successor_handle);
    }

    #[test]
    fn seek_keeps_queued_successor_alive() {
        let (current_path, successor_path) = seek_test_fixtures("plain");
        let data = build_callback_data(48_000, 2);
        let (event_tx, _event_rx) = bounded::<AudioEvent>(8);
        let decoders = Arc::new(Mutex::new(Vec::new()));
        let state = Arc::new(AtomicU8::new(PlaybackState::Playing as u8));
        load_current_and_successor(&data, &decoders, &current_path, &successor_path);

        handle_seek(0.25, &data, &state, &decoders, &event_tx, 48_000);

        {
            let sources = data.sources.lock();
            assert!(
                sources.current().is_some(),
                "seek must install a new current source"
            );
            assert!(
                sources.has_next(),
                "seek must not drop the queued successor"
            );
            assert_eq!(sources.next().unwrap().info.path, successor_path);
        }

        let _ = std::fs::remove_file(&current_path);
        let _ = std::fs::remove_file(&successor_path);
    }

    #[test]
    fn repeat_one_prepared_replay_clears_queued_successor() {
        let (current_path, successor_path) = seek_test_fixtures("repeat_one_prepared");
        let data = build_callback_data(48_000, 2);
        let (event_tx, _event_rx) = bounded::<AudioEvent>(8);
        let decoders = Arc::new(Mutex::new(Vec::new()));
        let state = Arc::new(AtomicU8::new(PlaybackState::Playing as u8));
        load_current_and_successor(&data, &decoders, &current_path, &successor_path);
        data.set_repeat_one(true);

        let (prepared, prepared_handle) =
            spawn_decoder(current_path.clone(), 48_000, 2, None, &data).unwrap();
        handle_play_prepared(
            prepared,
            prepared_handle,
            &data,
            &state,
            &decoders,
            &event_tx,
            48_000,
        );

        let sources = data.sources.lock();
        assert_eq!(
            sources.current().map(|source| source.info.path.clone()),
            Some(current_path.clone())
        );
        assert!(
            !sources.has_next(),
            "Repeat One replay must drop a successor queued before it was enabled"
        );
        drop(sources);

        let _ = std::fs::remove_file(&current_path);
        let _ = std::fs::remove_file(&successor_path);
    }

    #[test]
    fn enabling_repeat_one_during_fade_keeps_incoming_position_and_identity() {
        let (data, finished_rx) = build_callback_data_with_finished(48_000, 2);
        let (event_tx, event_rx) = bounded(8);
        let state = AtomicU8::new(PlaybackState::Crossfading as u8);
        let outgoing = build_source_with_path("first.wav", &[0.1; 512], 48_000, 2);
        let incoming = build_source_with_path("second.wav", &[0.2; 512], 48_000, 2);
        let outgoing_id = outgoing.playback_id;
        let incoming_id = incoming.playback_id;
        {
            let mut sources = data.sources.lock();
            sources.set_current(outgoing);
            sources.queue_next(incoming);
        }
        start_test_fade(&data);
        run_callback(&data, 8);
        let position = data.sources.lock().next().unwrap().position_samples();
        assert!(position > 0);

        handle_set_repeat_one(true, &data, &state, &event_tx);

        let sources = data.sources.lock();
        let current = sources.current().unwrap();
        assert_eq!(current.playback_id, incoming_id);
        assert_eq!(current.position_samples(), position);
        assert!(!sources.has_next());
        assert!(!data.crossfade_active.load(Ordering::Relaxed));
        assert!(data.is_repeat_one());
        let finished = finished_rx.try_recv().unwrap();
        assert_eq!(finished.source.playback_id, outgoing_id);
        assert_eq!(finished.next_playback_id, Some(incoming_id));
        assert!(finished_rx.try_recv().is_err());
        assert!(matches!(
            event_rx.try_recv(),
            Ok(AudioEvent::StateChanged(PlaybackState::Playing))
        ));
    }

    #[test]
    fn enabling_repeat_one_discards_unused_successor_without_a_handoff() {
        let (data, finished_rx) = build_callback_data_with_finished(48_000, 2);
        let (event_tx, _) = bounded(8);
        let state = AtomicU8::new(PlaybackState::Playing as u8);
        let outgoing = build_source_with_path("first.wav", &[0.1; 8], 48_000, 2);
        let incoming = build_source_with_path("second.wav", &[0.2; 8], 48_000, 2);
        let outgoing_id = outgoing.playback_id;
        {
            let mut sources = data.sources.lock();
            sources.set_current(outgoing);
            sources.queue_next(incoming);
        }

        handle_set_repeat_one(true, &data, &state, &event_tx);

        let sources = data.sources.lock();
        assert_eq!(sources.current().unwrap().playback_id, outgoing_id);
        assert!(!sources.has_next());
        assert!(finished_rx.try_recv().is_err());
    }

    #[test]
    fn repeat_one_suppresses_auto_crossfade() {
        let data = build_callback_data(48_000, 2);
        let (event_tx, event_rx) = bounded::<AudioEvent>(8);
        {
            let mut sources = data.sources.lock();
            let outgoing = build_source(&[0.25; 96_000], 48_000, 2);
            outgoing.set_position_secs(0.75);
            sources.set_current(outgoing);
            sources.queue_next(build_source(&[0.5; 96_000], 48_000, 2));
        }
        {
            let mut fade = data.crossfader.lock();
            fade.set_enabled(true);
            fade.set_duration(0.5);
        }
        data.crossfade_configured.store(true, Ordering::Relaxed);
        data.set_repeat_one(true);
        let state = Arc::new(AtomicU8::new(PlaybackState::Playing as u8));
        let mut near_end_logged = false;

        assert!(!maybe_start_auto_crossfade(
            &data,
            &state,
            &event_tx,
            &mut near_end_logged
        ));
        assert!(!data.crossfade_active.load(Ordering::Relaxed));
        assert!(!data.crossfader.lock().is_active());
        assert_eq!(state.load(Ordering::Relaxed), PlaybackState::Playing as u8);
        assert!(event_rx
            .try_iter()
            .all(|event| !matches!(event, AudioEvent::CrossfadeStarted { .. })));
    }

    #[test]
    fn repeat_one_ignores_queue_next_requests() {
        let data = build_callback_data(48_000, 2);
        let (event_tx, _event_rx) = bounded::<AudioEvent>(8);
        let decoders = Arc::new(Mutex::new(Vec::new()));
        data.set_repeat_one(true);

        handle_queue_next(
            PathBuf::from("/music/queued-after-repeat-one.flac"),
            &data,
            &decoders,
            &event_tx,
            48_000,
        );

        assert!(!data.sources.lock().has_next());
        assert!(decoders.lock().is_empty());
    }

    /// Like [`build_callback_data`] but returns the `finished_tracks` receiver
    /// so a test can assert that a seek retired its old source. The command
    /// loop is what turns that channel into `AudioEvent::TrackEnded`, and it is
    /// not running in unit tests.
    fn build_callback_data_with_finished(
        sample_rate: u32,
        channels: usize,
    ) -> (AudioCallbackData, Receiver<FinishedTrack>) {
        let (finished_tx, finished_rx) = bounded(8);
        let data = AudioCallbackData::new(
            sample_rate,
            channels,
            finished_tx,
            PipelineMode::Dsp,
            EngineDsdMode::Pcm,
        );
        (data, finished_rx)
    }

    fn start_test_fade(data: &AudioCallbackData) {
        {
            let mut fade = data.crossfader.lock();
            fade.set_enabled(true);
            fade.set_duration(0.5);
            fade.start();
        }
        data.crossfade_active.store(true, Ordering::Relaxed);
    }

    struct RecordingManagedOutput {
        active: Option<bool>,
        transitions: Sender<bool>,
    }

    impl ManagedOutputSupervisor for RecordingManagedOutput {
        fn update(&mut self, playback_active: bool, _shutdown: &AtomicBool) {
            if self.active != Some(playback_active) {
                self.active = Some(playback_active);
                self.transitions.try_send(playback_active).unwrap();
            }
        }
    }

    #[test]
    fn managed_pause_acknowledges_suspension_and_keeps_position_queue_and_fade() {
        let (data, finished_rx) = build_callback_data_with_finished(48_000, 2);
        let data = Arc::new(data);
        let source = build_source(&[0.1; 100], 48_000, 2);
        source.set_position_secs(0.25);
        {
            let mut sources = data.sources.lock();
            sources.set_current(source);
            sources.queue_next(build_source(&[0.2; 100], 48_000, 2));
            data.publish_progress_snapshot(&sources);
        }
        start_test_fade(&data);
        let state = Arc::new(AtomicU8::new(PlaybackState::Crossfading as u8));
        let (command_tx, command_rx) = bounded(8);
        let (event_tx, _event_rx) = bounded(32);
        let callback_event_tx = event_tx.clone();
        let (transition_tx, transition_rx) = bounded(16);
        let thread_data = data.clone();
        let thread_state = state.clone();
        let thread = std::thread::spawn(move || {
            let mut output = RecordingManagedOutput {
                active: None,
                transitions: transition_tx,
            };
            command_processing_loop(
                command_rx,
                finished_rx,
                event_tx,
                thread_data,
                thread_state,
                Arc::new(Mutex::new(Vec::new())),
                48_000,
                Arc::new(AtomicBool::new(false)),
                Some(&mut output),
            );
        });
        let timeout = std::time::Duration::from_secs(2);
        assert!(transition_rx.recv_timeout(timeout).unwrap());

        let (completed, completion) = bounded(1);
        command_tx.send(AudioCommand::Pause { completed }).unwrap();
        completion.recv_timeout(timeout).unwrap();
        assert!(!transition_rx
            .try_recv()
            .expect("output suspended before pause completes"));
        assert_eq!(state.load(Ordering::Relaxed), PlaybackState::Paused as u8);
        {
            let sources = data.sources.lock();
            assert_eq!(sources.current().unwrap().position_secs(), 0.25);
            assert!(sources.has_next());
        }
        assert!(data.crossfader.lock().is_active());
        let mut silence = [1.0f32; 8];
        audio_callback(&mut silence, &data, &callback_event_tx);
        assert_eq!(silence, [0.0; 8]);
        assert_eq!(data.sources.lock().current().unwrap().position_secs(), 0.25);

        let (completed, completion) = bounded(1);
        command_tx.send(AudioCommand::Resume { completed }).unwrap();
        completion.recv_timeout(timeout).unwrap();
        assert_eq!(state.load(Ordering::Relaxed), PlaybackState::Playing as u8);
        assert!(transition_rx.recv_timeout(timeout).unwrap());
        assert!(!data.is_paused());
        let (completed, completion) = bounded(1);
        command_tx.send(AudioCommand::Stop { completed }).unwrap();
        completion.recv_timeout(timeout).unwrap();
        assert!(!transition_rx.try_recv().unwrap());

        // Resume without a source must not reactivate a silent media stream.
        let (completed, completion) = bounded(1);
        command_tx.send(AudioCommand::Resume { completed }).unwrap();
        completion.recv_timeout(timeout).unwrap();
        let (completed, completion) = bounded(1);
        command_tx.send(AudioCommand::Pause { completed }).unwrap();
        completion.recv_timeout(timeout).unwrap();
        assert!(transition_rx.try_recv().is_err());
        assert_eq!(state.load(Ordering::Relaxed), PlaybackState::Stopped as u8);
        command_tx.send(AudioCommand::Shutdown).unwrap();
        thread.join().unwrap();
    }

    #[test]
    fn managed_fresh_and_prepared_play_restart_output_after_stop() {
        let (path, unused_path) = seek_test_fixtures("managed_play");
        let (data, finished_rx) = build_callback_data_with_finished(48_000, 2);
        let data = Arc::new(data);
        let thread_data = data.clone();
        let (command_tx, command_rx) = bounded(8);
        let (event_tx, _event_rx) = bounded(32);
        let (transition_tx, transition_rx) = bounded(16);
        let state = Arc::new(AtomicU8::new(PlaybackState::Idle as u8));
        let thread_state = state.clone();
        let thread = std::thread::spawn(move || {
            let mut output = RecordingManagedOutput {
                active: None,
                transitions: transition_tx,
            };
            command_processing_loop(
                command_rx,
                finished_rx,
                event_tx,
                thread_data,
                thread_state,
                Arc::new(Mutex::new(Vec::new())),
                48_000,
                Arc::new(AtomicBool::new(false)),
                Some(&mut output),
            );
        });
        let timeout = std::time::Duration::from_secs(2);
        assert!(!transition_rx.recv_timeout(timeout).unwrap());
        command_tx
            .send(AudioCommand::Play { path: path.clone() })
            .unwrap();
        assert!(transition_rx.recv_timeout(timeout).unwrap());
        let (completed, completion) = bounded(1);
        command_tx.send(AudioCommand::Stop { completed }).unwrap();
        completion.recv_timeout(timeout).unwrap();
        assert!(!transition_rx.try_recv().unwrap());

        let (source, decoder_handle) = spawn_decoder(path.clone(), 48_000, 2, None, &data).unwrap();
        let (completed, completion) = bounded(1);
        command_tx
            .send(AudioCommand::PlayPrepared {
                source,
                decoder_handle,
                completed,
            })
            .unwrap();
        completion.recv_timeout(timeout).unwrap();
        assert_eq!(state.load(Ordering::Relaxed), PlaybackState::Playing as u8);
        // A pause requested immediately after play returns must take effect
        // once, even if the managed output is still finishing its startup.
        let (completed, completion) = bounded(1);
        command_tx.send(AudioCommand::Pause { completed }).unwrap();
        completion.recv_timeout(timeout).unwrap();
        assert_eq!(state.load(Ordering::Relaxed), PlaybackState::Paused as u8);
        assert!(data.is_paused());
        assert!(transition_rx.recv_timeout(timeout).unwrap());
        assert!(!transition_rx.recv_timeout(timeout).unwrap());
        command_tx.send(AudioCommand::Shutdown).unwrap();
        thread.join().unwrap();
        let _ = std::fs::remove_file(path);
        let _ = std::fs::remove_file(unused_path);
    }

    #[test]
    fn direct_usb_render_waits_for_the_seek_and_its_first_decoded_samples() {
        let data = build_passthrough_callback_data(48_000, 2);
        data.sources
            .lock()
            .set_current(build_source(&[0.75; 8], 48_000, 2));
        let (event_tx, _event_rx) = bounded(8);
        let mut output = [0.0; 4];
        assert!(data.render_for_direct_usb(&mut output, &event_tx, 0, false));
        assert_eq!(output, [0.75; 4]);

        let seek = data.usb_render_gate.lock();
        data.request_output_flush();
        let generation = data.output_flush_generation();
        assert!(!data.render_for_direct_usb(&mut output, &event_tx, generation, true));

        let (source, mut decoder) = AudioSource::new(queued_source_info("seek.wav", 48_000, 2));
        data.sources.lock().set_current(source);
        drop(seek);
        assert!(!data.render_for_direct_usb(&mut output, &event_tx, 0, true));
        assert_eq!(decoder.write(&[0.25, -0.25]), 2);
        assert!(!data.render_for_direct_usb(&mut output, &event_tx, generation, true));
        assert_eq!(decoder.write(&[0.5, -0.5]), 2);
        assert!(data.render_for_direct_usb(&mut output, &event_tx, generation, true));
        assert_eq!(output, [0.25, -0.25, 0.5, -0.5]);
    }

    #[test]
    fn direct_usb_dsp_render_leaves_master_gain_to_the_writer() {
        let data = build_callback_data(48_000, 2);
        data.set_playback_speed(1.0);
        data.set_volume(0.5);
        data.sources
            .lock()
            .set_current(build_source(&[0.5; 8], 48_000, 2));
        let (event_tx, _event_rx) = bounded(8);
        let mut output = [0.0; 4];
        assert!(data.render_for_direct_usb(&mut output, &event_tx, 0, false));
        assert_eq!(output, [0.5; 4]);
        audio_callback(&mut output, &data, &event_tx);
        assert_eq!(output, [0.5 * data.get_gain(); 4]);
    }

    #[test]
    fn direct_usb_refill_waits_for_the_dsp_input_at_faster_speed() {
        let data = build_callback_data(48_000, 2);
        data.set_playback_speed(2.0);
        let (source, mut decoder) = AudioSource::new(queued_source_info("seek.wav", 48_000, 2));
        data.sources.lock().set_current(source);
        let (event_tx, _event_rx) = bounded(8);
        let mut output = [0.0; 4];

        assert_eq!(decoder.write(&[0.25; 4]), 4);
        assert!(!data.render_for_direct_usb(&mut output, &event_tx, 0, true));
        assert_eq!(decoder.write(&[0.5; 8]), 8);
        assert!(data.render_for_direct_usb(&mut output, &event_tx, 0, true));
        assert_eq!(output, [0.25, 0.25, 0.5, 0.5]);
    }

    #[test]
    fn output_flush_is_requested_only_for_audio_a_seek_or_pause_made_stale() {
        let (path, unused_path) = seek_test_fixtures("output_flush");
        let (data, finished_rx) = build_callback_data_with_finished(48_000, 2);
        let data = Arc::new(data);
        let thread_data = data.clone();
        let (command_tx, command_rx) = bounded(8);
        let (event_tx, _event_rx) = bounded(64);
        let state = Arc::new(AtomicU8::new(PlaybackState::Idle as u8));
        let thread = std::thread::spawn(move || {
            command_processing_loop(
                command_rx,
                finished_rx,
                event_tx,
                thread_data,
                state,
                Arc::new(Mutex::new(Vec::new())),
                48_000,
                Arc::new(AtomicBool::new(false)),
                None,
            );
        });
        let timeout = std::time::Duration::from_secs(2);
        // Commands run in order, so a completed Pause/Resume proves every
        // earlier command has been handled.
        let pause = || {
            let (completed, completion) = bounded(1);
            command_tx.send(AudioCommand::Pause { completed }).unwrap();
            completion.recv_timeout(timeout).unwrap();
        };
        let resume = || {
            let (completed, completion) = bounded(1);
            command_tx.send(AudioCommand::Resume { completed }).unwrap();
            completion.recv_timeout(timeout).unwrap();
        };
        let stop = || {
            let (completed, completion) = bounded(1);
            command_tx.send(AudioCommand::Stop { completed }).unwrap();
            completion.recv_timeout(timeout).unwrap();
        };

        command_tx
            .send(AudioCommand::Play { path: path.clone() })
            .unwrap();
        pause();
        assert_eq!(
            data.output_flush_generation(),
            0,
            "playing a track and pausing it keeps the queued audio for resume"
        );

        command_tx
            .send(AudioCommand::Seek { position_secs: 0.1 })
            .unwrap();
        pause();
        assert_eq!(data.output_flush_generation(), 1, "seek drops queued audio");
        assert!(data.is_paused(), "a paused seek stays paused");

        stop();
        assert_eq!(
            data.output_flush_generation(),
            2,
            "stopping while paused drops the audio held by the pause"
        );

        command_tx
            .send(AudioCommand::Play { path: path.clone() })
            .unwrap();
        resume();
        assert_eq!(
            data.output_flush_generation(),
            3,
            "a new source replacing a paused one drops the held audio"
        );
        assert!(!data.is_paused());

        stop();
        assert_eq!(
            data.output_flush_generation(),
            3,
            "stopping while playing leaves the final tail to finish"
        );
        command_tx
            .send(AudioCommand::Play { path: path.clone() })
            .unwrap();
        pause();
        assert_eq!(data.output_flush_generation(), 3);

        command_tx.send(AudioCommand::Shutdown).unwrap();
        thread.join().unwrap();
        let _ = std::fs::remove_file(path);
        let _ = std::fs::remove_file(unused_path);
    }

    #[test]
    fn managed_output_stays_active_through_gapless_and_suspends_at_queue_end() {
        let (data, finished_rx) = build_callback_data_with_finished(48_000, 2);
        let data = Arc::new(data);
        {
            let mut sources = data.sources.lock();
            sources.set_current(build_source(&[0.1; 100], 48_000, 2));
            sources.queue_next(build_source(&[0.2; 100], 48_000, 2));
            // Mirror the callback's publication: the supervisor no longer locks
            // the sources to decide whether output should stay active.
            data.publish_progress_snapshot(&sources);
        }
        let thread_data = data.clone();
        let (command_tx, command_rx) = bounded(8);
        let (event_tx, event_rx) = bounded(32);
        let (transition_tx, transition_rx) = bounded(16);
        let thread = std::thread::spawn(move || {
            let mut output = RecordingManagedOutput {
                active: None,
                transitions: transition_tx,
            };
            command_processing_loop(
                command_rx,
                finished_rx,
                event_tx,
                thread_data,
                Arc::new(AtomicU8::new(PlaybackState::Playing as u8)),
                Arc::new(Mutex::new(Vec::new())),
                48_000,
                Arc::new(AtomicBool::new(false)),
                Some(&mut output),
            );
        });
        let timeout = std::time::Duration::from_secs(2);
        assert!(transition_rx.recv_timeout(timeout).unwrap());

        {
            let mut sources = data.sources.lock();
            let finished = sources.advance_to_next().unwrap();
            data.report_track_finished(finished, sources.current());
            data.publish_progress_snapshot(&sources);
        }
        while !matches!(
            event_rx.recv_timeout(timeout).unwrap(),
            AudioEvent::TrackEnded { .. }
        ) {}
        assert!(
            transition_rx.try_recv().is_err(),
            "gapless must not pause output"
        );
        assert!(data.sources.lock().current().is_some());

        {
            let mut sources = data.sources.lock();
            let finished = sources.advance_to_next().unwrap();
            data.report_track_finished(finished, sources.current());
            data.publish_progress_snapshot(&sources);
        }
        while !matches!(
            event_rx.recv_timeout(timeout).unwrap(),
            AudioEvent::StateChanged(PlaybackState::Stopped)
        ) {}
        assert!(!transition_rx
            .try_recv()
            .expect("queue end must suspend output"));
        command_tx.send(AudioCommand::Shutdown).unwrap();
        thread.join().unwrap();
    }

    #[test]
    fn managed_output_update_does_not_wait_for_sources_lock() {
        let data = Arc::new(build_callback_data(48_000, 2));
        {
            let mut sources = data.sources.lock();
            sources.set_current(build_source(&[0.1; 100], 48_000, 2));
            data.publish_progress_snapshot(&sources);
        }

        // Simulate a control-side critical section holding the realtime lock.
        let guard = data.sources.lock();
        let (transition_tx, transition_rx) = bounded(1);
        let thread_data = data.clone();
        let worker = std::thread::spawn(move || {
            let mut output = RecordingManagedOutput {
                active: None,
                transitions: transition_tx,
            };
            let mut supervisor: Option<&mut dyn ManagedOutputSupervisor> = Some(&mut output);
            update_managed_output(&mut supervisor, &thread_data, &AtomicBool::new(false));
        });

        let received = transition_rx.recv_timeout(std::time::Duration::from_millis(500));
        drop(guard);
        worker.join().unwrap();
        assert!(
            received.is_ok(),
            "managed-output update must not block on the realtime sources lock"
        );
    }

    #[test]
    fn cue_seek_preserves_bounds_and_targets_the_incoming_segment_during_fade() {
        let (path, unused_path) = seek_test_fixtures("cue_seek");
        let (data, finished_rx) = build_callback_data_with_finished(48_000, 2);
        let (event_tx, _event_rx) = bounded::<AudioEvent>(16);
        let decoders = Arc::new(Mutex::new(Vec::new()));
        let state = Arc::new(AtomicU8::new(PlaybackState::Playing as u8));
        let first = PlaybackRange {
            start_secs: 0.1,
            end_secs: Some(0.4),
        };
        let second = PlaybackRange {
            start_secs: 0.4,
            end_secs: Some(0.8),
        };
        for (index, range) in [first, second].into_iter().enumerate() {
            let (mut source, handle) =
                spawn_decoder_in_range(path.clone(), 48_000, 2, None, range, &data).unwrap();
            source.set_ready();
            let mut sources = data.sources.lock();
            if index == 0 {
                sources.set_current(source);
            } else {
                sources.queue_next(source);
            }
            decoders.lock().push(handle);
        }

        handle_seek(0.15, &data, &state, &decoders, &event_tx, 48_000);
        {
            let sources = data.sources.lock();
            let current = sources.current().unwrap();
            assert_eq!(current.info.range, first);
            assert!((current.info.duration_secs - 0.3).abs() < 1e-9);
            assert!((current.position_secs() - 0.15).abs() < 1e-9);
            assert_eq!(sources.next().unwrap().info.range, second);
        }
        assert!(finished_rx.try_recv().is_err());

        start_test_fade(&data);
        handle_seek(0.05, &data, &state, &decoders, &event_tx, 48_000);
        {
            let sources = data.sources.lock();
            let current = sources.current().unwrap();
            assert_eq!(current.info.range, second);
            assert!((current.info.duration_secs - 0.4).abs() < 1e-9);
            assert!((current.position_secs() - 0.05).abs() < 1e-9);
            assert!(!sources.has_next());
        }
        assert_eq!(finished_rx.try_recv().unwrap().source.info.range, first);
        for handle in decoders.lock().drain(..) {
            handle.join().unwrap();
        }
        let _ = std::fs::remove_file(path);
        let _ = std::fs::remove_file(unused_path);
    }

    #[test]
    fn respawned_cue_successor_keeps_its_range_and_replaygain() {
        let (path, unused_path) = seek_test_fixtures("cue_requeue");
        let data = build_callback_data(48_000, 2);
        let decoders = Arc::new(Mutex::new(Vec::new()));
        let range = PlaybackRange {
            start_secs: 0.4,
            end_secs: Some(0.8),
        };
        let (source, handle) =
            spawn_decoder_in_range(path.clone(), 48_000, 2, None, range, &data).unwrap();
        source.set_position_secs(0.2);
        let info = source.info.clone();
        handle.join().unwrap();
        drop(source);

        assert!(requeue_successor_from_info(
            info, -3.0, &data, &decoders, 48_000
        ));
        {
            let sources = data.sources.lock();
            let next = sources.next().unwrap();
            assert_eq!(next.info.range, range);
            assert_eq!(next.position_secs(), 0.0);
            assert_eq!(next.replaygain_db(), -3.0);
            assert!((next.info.duration_secs - 0.4).abs() < 1e-9);
        }
        for handle in decoders.lock().drain(..) {
            handle.join().unwrap();
        }
        let _ = std::fs::remove_file(path);
        let _ = std::fs::remove_file(unused_path);
    }

    #[test]
    fn seek_during_fade_targets_incoming_track_and_ends_the_fade() {
        let (current_path, successor_path) = seek_test_fixtures("fade");
        let (data, finished_rx) = build_callback_data_with_finished(48_000, 2);
        let (event_tx, _event_rx) = bounded::<AudioEvent>(8);
        let decoders = Arc::new(Mutex::new(Vec::new()));
        let state = Arc::new(AtomicU8::new(PlaybackState::Crossfading as u8));
        load_current_and_successor(&data, &decoders, &current_path, &successor_path);
        start_test_fade(&data);

        handle_seek(0.25, &data, &state, &decoders, &event_tx, 48_000);

        {
            let sources = data.sources.lock();
            let current = sources.current().expect("seek installs the incoming track");
            assert_eq!(
                current.info.path, successor_path,
                "a mid-fade seek must land in the incoming track, not the fading-out one"
            );
            assert!(
                !sources.has_next(),
                "the seek consumed the incoming track; the old current must not come back"
            );
        }
        assert!(!data.crossfade_active.load(Ordering::Relaxed));
        assert!(
            !data.crossfader.lock().is_active(),
            "the seek completes the fade instead of mixing into a retired source"
        );
        assert_eq!(state.load(Ordering::Relaxed), PlaybackState::Playing as u8);
        assert_eq!(
            decoders.lock().len(),
            1,
            "the seek stops both fade decoders and installs one decoder for the incoming track"
        );

        // The retired source is published as finished so the Dart handoff
        // bookkeeping completes the exact-once handoff for the fade.
        let retired = finished_rx
            .try_recv()
            .expect("mid-fade seek must report the retired outgoing track as finished");
        assert_eq!(retired.source.info.path, current_path);

        let _ = std::fs::remove_file(&current_path);
        let _ = std::fs::remove_file(&successor_path);
    }

    #[test]
    fn seek_during_paused_fade_keeps_playback_paused() {
        let (current_path, successor_path) = seek_test_fixtures("fadepaused");
        let (data, finished_rx) = build_callback_data_with_finished(48_000, 2);
        let (event_tx, _event_rx) = bounded::<AudioEvent>(8);
        let decoders = Arc::new(Mutex::new(Vec::new()));
        let state = Arc::new(AtomicU8::new(PlaybackState::Crossfading as u8));
        load_current_and_successor(&data, &decoders, &current_path, &successor_path);
        start_test_fade(&data);
        data.set_paused(true);

        handle_seek(0.4, &data, &state, &decoders, &event_tx, 48_000);

        assert_eq!(state.load(Ordering::Relaxed), PlaybackState::Paused as u8);
        assert!(
            !data.crossfade_active.load(Ordering::Relaxed),
            "a paused mid-fade seek still ends the fade overlap"
        );
        {
            let sources = data.sources.lock();
            assert_eq!(sources.current().unwrap().info.path, successor_path);
            assert!(!sources.has_next());
        }
        let retired = finished_rx
            .try_recv()
            .expect("the paused mid-fade seek must still report the retired track");
        assert_eq!(retired.source.info.path, current_path);

        let _ = std::fs::remove_file(&current_path);
        let _ = std::fs::remove_file(&successor_path);
    }

    /// A plain seek (no fade) must leave the queued successor untouched and
    /// must not retire any source: only a mid-fade seek retires a track.
    #[test]
    fn plain_seek_keeps_successor_and_retires_nothing() {
        let (current_path, successor_path) = seek_test_fixtures("nofade");
        let (data, finished_rx) = build_callback_data_with_finished(48_000, 2);
        let (event_tx, _event_rx) = bounded::<AudioEvent>(8);
        let decoders = Arc::new(Mutex::new(Vec::new()));
        let state = Arc::new(AtomicU8::new(PlaybackState::Playing as u8));
        load_current_and_successor(&data, &decoders, &current_path, &successor_path);

        handle_seek(0.1, &data, &state, &decoders, &event_tx, 48_000);

        {
            let sources = data.sources.lock();
            assert_eq!(sources.current().unwrap().info.path, current_path);
            assert!(sources.has_next());
            assert_eq!(sources.next().unwrap().info.path, successor_path);
        }
        assert_eq!(state.load(Ordering::Relaxed), PlaybackState::Playing as u8);
        assert!(
            finished_rx.try_recv().is_err(),
            "a plain seek retires nothing"
        );

        let _ = std::fs::remove_file(&current_path);
        let _ = std::fs::remove_file(&successor_path);
    }

    #[test]
    fn audio_output_lost_message_carries_dart_recovery_marker() {
        let message = audio_output_lost_message("managed output callback failure");
        assert!(message.starts_with("Audio engine output lost:"));
    }

    #[test]
    fn report_output_lost_latches_after_first_event() {
        let data = build_callback_data(48_000, 2);
        let (event_tx, event_rx) = bounded::<AudioEvent>(8);

        data.report_output_lost(&event_tx, "first failure");
        data.report_output_lost(&event_tx, "second failure");

        let event = event_rx
            .try_recv()
            .expect("first report should emit an event");
        match event {
            AudioEvent::Error { message } => {
                assert!(message.starts_with("Audio engine output lost:"));
                assert!(message.contains("first failure"));
            }
            _ => panic!("expected AudioEvent::Error"),
        }
        assert!(
            event_rx.try_recv().is_err(),
            "latch should suppress repeated reports"
        );
    }

    #[test]
    fn zero_channel_callback_reports_output_lost() {
        let data = build_callback_data(48_000, 0);
        let (event_tx, event_rx) = bounded::<AudioEvent>(8);

        let mut output = vec![1.0; 8];
        audio_callback(&mut output, &data, &event_tx);

        assert!(output.iter().all(|sample| *sample == 0.0));
        let event = event_rx
            .try_recv()
            .expect("zero channels should report output loss");
        match event {
            AudioEvent::Error { message } => assert!(message.contains("zero channels")),
            _ => panic!("expected AudioEvent::Error"),
        }
    }

    #[test]
    fn dsd_wire_silence_fills_with_silence_byte() {
        let data = build_passthrough_callback_data(705_600, 2);

        // DSD wire must get 0x69, not 0.0 (packs to DC = pop).
        data.set_dsd_wire_silence(true);
        let output = run_callback(&data, 16);
        assert!(output.iter().all(|s| (s.to_bits() & 0xFF) == 0x69));

        // PCM outputs keep true zero silence.
        data.set_dsd_wire_silence(false);
        let output = run_callback(&data, 16);
        assert!(output.iter().all(|s| s.to_bits() == 0));
    }

    #[test]
    fn callback_passthrough_ignores_volume() {
        let data = build_passthrough_callback_data(48_000, 2);
        let input = vec![0.0, 0.25, -0.5, 0.5, -0.25, 0.0, 1.0, -1.0];

        data.set_volume(0.25);
        data.sources
            .lock()
            .set_current(build_source(&input, 48_000, 2));

        let output = run_callback(&data, input.len());

        assert_eq!(output, input);
    }

    #[test]
    fn callback_volume_only_bypasses_dsp_but_leaves_gain_to_writer() {
        let data = build_passthrough_callback_data(48_000, 2);
        let input = vec![0.0, 0.25, -0.5, 0.5, -0.25, 0.0, 1.0, -1.0];
        data.set_pipeline_mode(PipelineMode::VolumeOnly);
        data.set_volume(0.25);
        data.set_432hz_tuning_enabled(true);
        data.sources
            .lock()
            .set_current(build_source(&input, 48_000, 2));

        let output = run_callback(&data, input.len());

        assert_eq!(
            output, input,
            "DSP and master gain must be bypassed in the callback"
        );
        assert!(data.is_volume_only());
        assert!(
            !data.is_passthrough(),
            "Volume only must never verify as bit-perfect"
        );
        assert!(
            data.get_gain() < 1.0,
            "writer still owns the single gain stage"
        );
    }

    #[test]
    fn callback_applies_volume_after_switching_to_dsp() {
        let data = build_passthrough_callback_data(48_000, 2);
        let input = vec![0.5, -0.5, 0.25, -0.25];

        data.set_volume(0.25);
        data.set_pipeline_mode(PipelineMode::Dsp);
        data.sources
            .lock()
            .set_current(build_source(&input, 48_000, 2));

        let output = run_callback(&data, input.len());

        let gain = volume_to_gain(0.25);
        let expected: Vec<f32> = input.iter().map(|s| s * gain).collect();
        assert_eq!(output, expected);
    }

    #[test]
    fn callback_applies_source_replaygain_in_dsp() {
        let data = build_callback_data(48_000, 2);
        let input = vec![0.8, -0.8, 0.8, -0.8];

        let mut source = build_source(&input, 48_000, 2);
        source.set_replaygain_db(-6.0);
        data.sources.lock().set_current(source);

        let output = run_callback(&data, input.len());

        let expected = 0.8 * 10.0f32.powf(-0.3); // -6 dB ≈ 0.501×
        for (got, want) in output.iter().zip(&[0.8, -0.8, 0.8, -0.8]) {
            assert!((got - want * expected / 0.8).abs() < 1e-6, "got {got}");
        }
    }

    #[test]
    fn nonneutral_replaygain_forces_dsp_out_of_passthrough() {
        let data = build_passthrough_callback_data(48_000, 2);
        assert!(data.is_passthrough());

        data.set_replaygain_db(3.0);
        assert!(!data.is_passthrough());

        data.set_replaygain_db(0.0);
        assert!(data.is_passthrough());
    }

    #[test]
    fn active_crossfeed_forces_dsp_out_of_passthrough() {
        let data = build_passthrough_callback_data(48_000, 2);
        assert!(data.is_passthrough());

        data.crossfeed.lock().set_level(CrossfeedLevel::Default);
        data.crossfeed_forces_dsp
            .store(CrossfeedLevel::Default.is_active(), Ordering::Relaxed);
        assert!(!data.is_passthrough());

        data.crossfeed.lock().set_level(CrossfeedLevel::Off);
        data.crossfeed_forces_dsp
            .store(CrossfeedLevel::Off.is_active(), Ordering::Relaxed);
        assert!(data.is_passthrough());
    }

    #[test]
    fn callback_passthrough_zero_fills_tail_on_underrun() {
        let data = build_passthrough_callback_data(48_000, 2);
        let input = vec![0.5, -0.5, 0.25, -0.25];

        data.sources
            .lock()
            .set_current(build_source(&input, 48_000, 2));

        let output = run_callback(&data, 8);

        assert_eq!(output, vec![0.5, -0.5, 0.25, -0.25, 0.0, 0.0, 0.0, 0.0]);
    }

    #[test]
    fn callback_zero_fills_when_no_source_available() {
        let data = build_callback_data(48_000, 2);

        let output = run_callback(&data, 8);

        assert_eq!(output, vec![0.0; 8]);
    }

    #[test]
    fn callback_applies_gain_when_dsp() {
        let data = build_callback_data(48_000, 2);
        let input = vec![0.5, -0.5, 0.25, -0.25];

        data.set_volume(0.5);
        data.sources
            .lock()
            .set_current(build_source(&input, 48_000, 2));

        let output = run_callback(&data, input.len());

        let gain = volume_to_gain(0.5);
        let expected: Vec<f32> = input.iter().map(|s| s * gain).collect();
        assert_eq!(output, expected);
    }

    #[test]
    fn volume_to_gain_extended_range_is_linear_above_unity() {
        assert_eq!(volume_to_gain(1.0), 1.0);
        assert_eq!(volume_to_gain(1.5), 1.5);
        assert_eq!(volume_to_gain(2.0), 2.0);
        assert_eq!(volume_to_gain(5.0), 2.0);
        assert!(volume_to_gain(0.5) < 1.0);
    }

    #[test]
    fn audio_api_preference_str_round_trip() {
        for pref in [
            AudioApiPreference::Auto,
            AudioApiPreference::AAudio,
            AudioApiPreference::OpenSLES,
        ] {
            assert_eq!(AudioApiPreference::from_str(pref.as_str()), pref);
        }
        assert_eq!(
            AudioApiPreference::from_str("garbage"),
            AudioApiPreference::Auto
        );
    }

    #[cfg(target_os = "android")]
    #[test]
    fn audio_api_attempts_bluetooth_defers_to_oboe() {
        for pref in [
            AudioApiPreference::Auto,
            AudioApiPreference::AAudio,
            AudioApiPreference::OpenSLES,
        ] {
            assert_eq!(
                audio_api_attempts(pref, true),
                vec![AudioApi::Unspecified],
                "bluetooth must always use the Oboe default regardless of preference"
            );
        }
    }

    #[cfg(target_os = "android")]
    #[test]
    fn audio_api_attempts_wired_puts_preference_first() {
        assert_eq!(
            audio_api_attempts(AudioApiPreference::Auto, false),
            vec![AudioApi::AAudio, AudioApi::Unspecified]
        );
        assert_eq!(
            audio_api_attempts(AudioApiPreference::AAudio, false),
            vec![AudioApi::AAudio, AudioApi::Unspecified]
        );
        assert_eq!(
            audio_api_attempts(AudioApiPreference::OpenSLES, false),
            vec![AudioApi::OpenSLES, AudioApi::Unspecified]
        );
    }

    fn build_dop_callback_data() -> AudioCallbackData {
        let (finished_tx, _finished_rx) = bounded(8);
        let data = AudioCallbackData::new(
            48_000,
            2,
            finished_tx,
            PipelineMode::Dop,
            EngineDsdMode::Dop,
        );
        data.set_dop_wire_silence(true);
        data
    }

    #[test]
    fn managed_burst_chunks_oversized_callback_and_preserves_samples() {
        // 26_490 frames is the exact Bluetooth burst that used to silence the
        // output when it exceeded the 16_384-frame scratch buffer.
        let total_frames = 26_490usize;
        let samples: Vec<f32> = (0..total_frames * 2)
            .map(|index| ((index % 977) as f32 / 977.0) * 0.5 - 0.25)
            .collect();

        let reference_data = build_callback_data(48_000, 2);
        reference_data
            .sources
            .lock()
            .set_current(build_source(&samples, 48_000, 2));
        let reference = run_callback(&reference_data, total_frames * 2);

        let chunked_data = build_callback_data(48_000, 2);
        chunked_data
            .sources
            .lock()
            .set_current(build_source(&samples, 48_000, 2));
        let (event_tx, _event_rx) = bounded::<AudioEvent>(64);
        let mut scratch = vec![0.0f32; 32_768];
        let mut output = vec![0.0f32; total_frames * 2];
        let (chunks, panicked) = render_managed_burst(
            &mut scratch,
            total_frames,
            chunked_data.dsp_burst_frames_cap(),
            |chunk| audio_callback(chunk, &chunked_data, &event_tx),
            |start, frames, chunk| {
                output[start * 2..(start + frames) * 2].copy_from_slice(&chunk[..frames * 2]);
            },
        );

        assert!(!panicked);
        assert_eq!(chunks, 2, "26_490 frames must split into 16_384 + 10_106");
        assert_eq!(output, reference);

        chunked_data.note_oboe_burst(total_frames, chunks);
        assert_eq!(chunked_data.oboe_burst_stats(), (26_490, 1));
    }

    #[test]
    fn managed_burst_splits_only_past_the_scratch_boundary() {
        let capture = |scratch_frames: usize, cap: usize, total_frames: usize| {
            let mut scratch = vec![0.0f32; scratch_frames * ANDROID_DIRECT_CHANNELS];
            let mut spans: Vec<(usize, usize)> = Vec::new();
            let (chunks, panicked) = render_managed_burst(
                &mut scratch,
                total_frames,
                cap,
                |chunk| chunk.fill(1.0),
                |start, frames, chunk| {
                    assert_eq!(chunk.len(), frames * ANDROID_DIRECT_CHANNELS);
                    spans.push((start, frames));
                },
            );
            assert!(!panicked);
            (chunks, spans)
        };

        let (chunks, spans) = capture(16_384, usize::MAX, 16_384);
        assert_eq!(chunks, 1);
        assert_eq!(spans, vec![(0, 16_384)]);

        let (chunks, spans) = capture(16_384, usize::MAX, 16_385);
        assert_eq!(chunks, 2);
        assert_eq!(spans, vec![(0, 16_384), (16_384, 1)]);

        // The internal DSP capacity caps the chunk size even when the scratch
        // buffer is larger (e.g. after a low-rate reconfigure).
        let (chunks, spans) = capture(16_384, 1_000, 2_500);
        assert_eq!(chunks, 3);
        assert_eq!(spans, vec![(0, 1_000), (1_000, 1_000), (2_000, 500)]);
    }

    #[test]
    fn managed_output_telemetry_reports_peak_burst_and_chunking() {
        let data = build_callback_data(48_000, 2);
        assert_eq!(data.oboe_burst_stats(), (0, 0));

        data.note_oboe_burst(4_096, 1);
        assert_eq!(data.oboe_burst_stats(), (4_096, 0));

        data.note_oboe_burst(26_490, 2);
        assert_eq!(data.oboe_burst_stats(), (26_490, 1));

        data.note_oboe_burst(1_024, 1);
        assert_eq!(data.oboe_burst_stats(), (26_490, 1));
    }

    #[test]
    fn dsp_burst_cap_tracks_reconfigured_buffers() {
        let data = build_callback_data(48_000, 2);
        assert_eq!(data.dsp_burst_frames_cap(), 48_000);

        data.reconfigure_sample_rate(176_400);
        assert_eq!(data.dsp_burst_frames_cap(), 17_640);

        data.reconfigure_sample_rate(44_100);
        assert_eq!(data.dsp_burst_frames_cap(), 8_192);
    }

    #[test]
    fn managed_burst_preserves_dop_marker_phase_across_chunks() {
        let total_frames = 10_000usize;
        let reference = build_dop_callback_data();
        let reference_output = run_callback(&reference, total_frames * ANDROID_DIRECT_CHANNELS);

        let chunked = build_dop_callback_data();
        let (event_tx, _event_rx) = bounded::<AudioEvent>(64);
        let mut scratch = vec![0.0f32; 4_096 * ANDROID_DIRECT_CHANNELS];
        let mut output = vec![0.0f32; total_frames * ANDROID_DIRECT_CHANNELS];
        let (chunks, panicked) = render_managed_burst(
            &mut scratch,
            total_frames,
            usize::MAX,
            |chunk| audio_callback(chunk, &chunked, &event_tx),
            |start, frames, chunk| {
                output[start * ANDROID_DIRECT_CHANNELS..(start + frames) * ANDROID_DIRECT_CHANNELS]
                    .copy_from_slice(&chunk[..frames * ANDROID_DIRECT_CHANNELS]);
            },
        );

        assert!(!panicked);
        assert_eq!(
            chunks, 3,
            "10_000 frames must split into 4_096 + 4_096 + 1_808"
        );
        assert_eq!(output, reference_output);

        // Markers alternate per frame without restarting at chunk boundaries.
        let marker =
            |frame: usize| (output[frame * ANDROID_DIRECT_CHANNELS].to_bits() >> 24) & 0xff;
        assert_eq!(marker(0), 0x05);
        assert_eq!(marker(1), 0xfa);
        assert_eq!(marker(4_095), 0xfa);
        assert_eq!(marker(4_096), 0x05);
    }

    #[test]
    fn managed_burst_keeps_crossfade_state_across_chunks() {
        let build = || {
            let data = build_callback_data(48_000, 2);
            let outgoing: Vec<f32> = (0..96_000).flat_map(|_| [0.25, 0.0]).collect();
            let incoming: Vec<f32> = (0..96_000).flat_map(|_| [0.0, 0.25]).collect();
            {
                let mut sources = data.sources.lock();
                sources.set_current(build_source(&outgoing, 48_000, 2));
                sources.queue_next(build_source(&incoming, 48_000, 2));
            }
            {
                let mut fade = data.crossfader.lock();
                fade.set_enabled(true);
                fade.set_duration(1.0);
                fade.set_curve(crate::audio::crossfader::CrossfadeCurve::Linear);
                fade.start();
            }
            data.crossfade_active.store(true, Ordering::Relaxed);
            data
        };

        let reference = build();
        let reference_first = run_callback(&reference, 48_000);
        let reference_second = run_callback(&reference, 48_000);

        let chunked = build();
        let (event_tx, _event_rx) = bounded::<AudioEvent>(64);
        let mut scratch = vec![0.0f32; 4_096 * ANDROID_DIRECT_CHANNELS];
        let mut first = vec![0.0f32; 48_000];
        let mut second = vec![0.0f32; 48_000];
        let mut render_burst = |output: &mut Vec<f32>| {
            let (chunks, panicked) = render_managed_burst(
                &mut scratch,
                output.len() / ANDROID_DIRECT_CHANNELS,
                usize::MAX,
                |chunk| audio_callback(chunk, &chunked, &event_tx),
                |start, frames, chunk| {
                    output[start * ANDROID_DIRECT_CHANNELS
                        ..(start + frames) * ANDROID_DIRECT_CHANNELS]
                        .copy_from_slice(&chunk[..frames * ANDROID_DIRECT_CHANNELS]);
                },
            );
            assert!(!panicked);
            assert_eq!(chunks, 6, "24_000 frames at 4_096-frame chunks");
        };
        render_burst(&mut first);
        render_burst(&mut second);

        assert_eq!(first, reference_first);
        assert_eq!(second, reference_second);
        assert!(!chunked.crossfade_active.load(Ordering::Relaxed));
        assert_eq!(
            chunked.sources.lock().current().unwrap().position_samples(),
            96_000
        );
    }

    #[test]
    fn managed_burst_reports_panics_after_completed_chunks() {
        let mut scratch = vec![0.0f32; 2_048 * ANDROID_DIRECT_CHANNELS];
        let mut rendered = 0usize;
        let mut spans: Vec<(usize, usize)> = Vec::new();
        let (chunks, panicked) = render_managed_burst(
            &mut scratch,
            2_500,
            1_000,
            |chunk| {
                rendered += 1;
                if rendered == 2 {
                    panic!("simulated render panic");
                }
                chunk.fill(1.0);
            },
            |start, frames, _chunk| spans.push((start, frames)),
        );

        assert!(panicked);
        assert_eq!(chunks, 1);
        assert_eq!(spans, vec![(0, 1_000)]);
    }

    #[test]
    fn pcm_callback_counts_source_lock_miss_and_silences_block() {
        let data = build_callback_data(48_000, 2);
        let _sources = data.sources.lock();

        let output = run_callback(&data, 16);

        assert!(output.iter().all(|sample| *sample == 0.0));
        assert_eq!(data.pcm_callback_stats().source_lock_misses, 1);
    }

    #[test]
    fn pcm_callback_counts_starved_samples_on_short_read() {
        let data = build_callback_data(48_000, 2);
        let (mut source, _producer) =
            AudioSource::new(queued_source_info("empty-current.flac", 48_000, 2));
        source.set_ready();
        source.set_playing();
        data.sources.lock().set_current(source);

        let output = run_callback(&data, 16);

        assert!(output.iter().all(|sample| *sample == 0.0));
        let stats = data.pcm_callback_stats();
        assert_eq!(stats.starved_samples, 16);
        assert_eq!(stats.source_lock_misses, 0);
    }

    #[test]
    fn pcm_callback_does_not_count_natural_eof_as_starvation() {
        let data = build_callback_data(48_000, 2);
        data.sources
            .lock()
            .set_current(build_source(&[0.5, 0.5, -0.5, -0.5], 48_000, 2));

        let output = run_callback(&data, 16);

        assert_eq!(output[..4], [0.5, 0.5, -0.5, -0.5]);
        assert!(output[4..].iter().all(|sample| *sample == 0.0));
        assert_eq!(data.pcm_callback_stats().starved_samples, 0);
    }

    #[test]
    fn pcm_callback_records_peak_and_clipping_after_volume() {
        let data = build_callback_data(48_000, 2);
        data.set_volume(2.0);
        data.sources
            .lock()
            .set_current(build_source(&[0.75, -0.75, 0.125, -0.125], 48_000, 2));

        let output = run_callback(&data, 4);

        assert_eq!(output, vec![1.5, -1.5, 0.25, -0.25]);
        let stats = data.pcm_callback_stats();
        assert_eq!(stats.peak, 1.5);
        assert_eq!(stats.clipped_samples, 2);
        assert_eq!(stats.non_finite_samples, 0);
    }

    #[test]
    fn active_effect_lock_miss_is_counted_as_skipped() {
        let data = build_callback_data(48_000, 2);
        data.sources
            .lock()
            .set_current(build_source(&[0.1; 8], 48_000, 2));
        data.eq_forces_dsp.store(true, Ordering::Relaxed);
        let _eq = data.equalizer.lock();

        let output = run_callback(&data, 8);

        assert_eq!(output, vec![0.1; 8]);
        assert_eq!(data.pcm_callback_stats().skipped_eq, 1);
    }

    #[test]
    fn progress_snapshot_is_readable_while_sources_are_locked() {
        let data = build_callback_data(48_000, 2);
        let source = build_source(&[0.25; 96_000], 48_000, 2);
        source.set_position_secs(0.75);

        let mut sources = data.sources.lock();
        sources.set_current(source);
        data.publish_progress_snapshot(&sources);

        let progress = data
            .progress_snapshot()
            .expect("published progress must survive a held source lock");
        assert_eq!(progress.position_secs, 0.75);
        assert!(progress.duration_secs.is_some());
    }

    #[test]
    fn auto_crossfade_does_not_start_when_configuration_mirror_is_disabled() {
        let data = build_callback_data(48_000, 2);
        let (event_tx, _event_rx) = bounded::<AudioEvent>(8);
        {
            let mut sources = data.sources.lock();
            let outgoing = build_source(&[0.25; 96_000], 48_000, 2);
            outgoing.set_position_secs(0.75);
            sources.set_current(outgoing);
            sources.queue_next(build_source(&[0.5; 96_000], 48_000, 2));
        }
        {
            let mut fade = data.crossfader.lock();
            fade.set_enabled(true);
            fade.set_duration(0.5);
        }
        let state = Arc::new(AtomicU8::new(PlaybackState::Playing as u8));
        let mut near_end_logged = false;

        assert!(!maybe_start_auto_crossfade(
            &data,
            &state,
            &event_tx,
            &mut near_end_logged
        ));
        assert!(!data.crossfade_active.load(Ordering::Relaxed));
    }

    #[test]
    fn auto_crossfade_far_from_end_does_not_wait_for_sources_lock() {
        let data = Arc::new(build_callback_data(48_000, 2));
        {
            let mut sources = data.sources.lock();
            let outgoing = build_source(&[0.25; 96_000], 48_000, 2);
            // 0.9s remaining is outside the 0.5s fade plus the precheck margin.
            outgoing.set_position_secs(0.1);
            sources.set_current(outgoing);
            sources.queue_next(build_source(&[0.5; 96_000], 48_000, 2));
            data.publish_progress_snapshot(&sources);
        }
        {
            let mut fade = data.crossfader.lock();
            fade.set_enabled(true);
            fade.set_duration(0.5);
        }
        data.crossfade_configured.store(true, Ordering::Relaxed);
        data.crossfade_configured_secs_bits
            .store(0.5f32.to_bits(), Ordering::Relaxed);

        // Simulate a control-side critical section holding the realtime lock.
        let guard = data.sources.lock();
        let (result_tx, result_rx) = bounded(1);
        let thread_data = data.clone();
        let state = Arc::new(AtomicU8::new(PlaybackState::Playing as u8));
        let (event_tx, _event_rx) = bounded::<AudioEvent>(8);
        let worker = std::thread::spawn(move || {
            let mut near_end_logged = false;
            let started =
                maybe_start_auto_crossfade(&thread_data, &state, &event_tx, &mut near_end_logged);
            let _ = result_tx.try_send(started);
        });

        let started = result_rx.recv_timeout(std::time::Duration::from_millis(500));
        drop(guard);
        worker.join().unwrap();
        assert_eq!(
            started.expect("auto-crossfade must not block on the realtime sources lock"),
            false
        );
        assert!(!data.crossfade_active.load(Ordering::Relaxed));
    }

    #[test]
    fn managed_output_telemetry_accumulates() {
        let data = build_callback_data(48_000, 2);
        data.note_managed_callback(1_922, std::time::Duration::from_micros(1_000), 96_000);
        data.note_managed_callback(480, std::time::Duration::from_millis(11), 48_000);
        data.note_managed_telemetry(true, Some(3), 192, 960, 9_600);

        let stats = data.managed_output_stats();
        assert_eq!(stats.callback_count, 2);
        assert_eq!(stats.callback_frames_total, 2_402);
        assert!(stats.xrun_count_supported);
        assert_eq!(stats.xrun_count, Some(3));
        assert_eq!(stats.callback_duration_us_max, 11_000);
        assert_eq!(stats.callback_overruns, 1);
        assert_eq!(stats.frames_per_burst, 192);
        assert_eq!(stats.buffer_size_frames, 960);
        assert_eq!(stats.buffer_capacity_frames, 9_600);
    }

    #[test]
    fn managed_output_does_not_report_unavailable_xruns_as_zero_or_stale() {
        let data = build_callback_data(48_000, 2);
        assert_eq!(data.managed_output_stats().xrun_count, None);
        data.note_managed_telemetry(true, Some(7), 192, 960, 9_600);
        assert_eq!(data.managed_output_stats().xrun_count, Some(7));

        data.note_managed_telemetry(true, None, 192, 960, 9_600);
        assert!(data.managed_output_stats().xrun_count_supported);
        assert_eq!(data.managed_output_stats().xrun_count, None);

        data.note_managed_telemetry(false, None, 0, 0, 0);
        let stats = data.managed_output_stats();
        assert!(!stats.xrun_count_supported);
        assert_eq!(stats.xrun_count, None);
        assert_eq!(stats.frames_per_burst, 0);
        assert_eq!(stats.buffer_size_frames, 0);
        assert_eq!(stats.buffer_capacity_frames, 0);
    }

    #[test]
    fn eq_mailbox_contention_keeps_previous_processing_until_next_block() {
        let data = build_callback_data(48_000, 2);
        data.sources
            .lock()
            .set_current(build_source(&[0.5; 64], 48_000, 2));
        let previous = EqParams::from_specs(&[], -6.0, 48_000);
        data.queue_equalizer_params(previous);
        let expected = 0.5 * previous.preamp_linear;
        assert!(run_callback(&data, 8)
            .iter()
            .all(|sample| (*sample - expected).abs() < 1e-6));

        data.queue_equalizer_params(EqParams::disabled());
        let pending = data.pending_equalizer.lock();
        let during_update = run_callback(&data, 8);
        assert!(during_update
            .iter()
            .all(|sample| (*sample - expected).abs() < 1e-6));
        assert_eq!(data.pcm_callback_stats().skipped_eq, 0);
        assert!(data.equalizer_update_pending.load(Ordering::Acquire));
        drop(pending);

        assert_eq!(run_callback(&data, 8), vec![0.5; 8]);
        assert!(!data.eq_forces_dsp.load(Ordering::Relaxed));
        assert!(!data.equalizer_update_pending.load(Ordering::Acquire));
    }

    #[test]
    fn eq_updates_never_lock_live_state_and_latest_pending_value_wins() {
        let data = build_callback_data(48_000, 2);
        data.sources
            .lock()
            .set_current(build_source(&[0.5; 64], 48_000, 2));
        let live = data.equalizer.lock();
        data.queue_equalizer_params(EqParams::from_specs(&[], 6.0, 48_000));
        let latest = EqParams::from_specs(&[], -12.0, 48_000);
        data.queue_equalizer_params(latest);
        drop(live);

        let expected = 0.5 * latest.preamp_linear;
        assert!(run_callback(&data, 8)
            .iter()
            .all(|sample| (*sample - expected).abs() < 1e-6));
        assert_eq!(data.pcm_callback_stats().skipped_eq, 0);
        assert_eq!(data.pcm_callback_stats().source_lock_misses, 0);
    }

    #[test]
    fn eq_enable_and_disable_take_effect_at_passthrough_block_boundaries() {
        let data = build_passthrough_callback_data(96_000, 2);
        data.sources
            .lock()
            .set_current(build_source(&[0.5; 64], 96_000, 2));
        let params = EqParams::from_specs(&[], -6.0, 96_000);
        data.queue_equalizer_params(params);
        assert!(run_callback(&data, 8)
            .iter()
            .all(|sample| (*sample - 0.5 * params.preamp_linear).abs() < 1e-6));
        assert!(!data.is_passthrough());

        data.queue_equalizer_params(EqParams::disabled());
        assert_eq!(run_callback(&data, 8), vec![0.5; 8]);
        assert!(data.is_passthrough());
    }

    #[test]
    fn progress_polling_during_pcm_render_does_not_contend_with_sources() {
        for sample_rate in [44_100, 48_000, 96_000] {
            let data = Arc::new(build_callback_data(sample_rate, 2));
            data.sources
                .lock()
                .set_current(build_source(&vec![0.25; 80_000], sample_rate, 2));
            let polling_data = Arc::clone(&data);
            let polling = thread::spawn(move || {
                for _ in 0..10_000 {
                    let _ = polling_data.progress_snapshot();
                }
            });
            for _ in 0..20 {
                // The reporter's largest device burst was 1,922 frames.
                assert_eq!(run_callback(&data, 1_922 * 2), vec![0.25; 1_922 * 2]);
            }
            polling.join().unwrap();
            assert_eq!(data.pcm_callback_stats().source_lock_misses, 0);
            assert_eq!(data.pcm_callback_stats().starved_samples, 0);
            assert!(data.progress_snapshot().unwrap().position_secs > 0.0);
        }
    }

    #[test]
    fn reconfigure_sample_rate_clears_progress_snapshot() {
        let data = build_callback_data(48_000, 2);
        {
            let mut sources = data.sources.lock();
            sources.set_current(build_source(&[0.25; 64], 48_000, 2));
            data.publish_progress_snapshot(&sources);
        }
        assert!(data.progress_snapshot().is_some());

        data.reconfigure_sample_rate(96_000);

        assert!(data.progress_snapshot().is_none());
    }

    #[test]
    fn pcm_decimation_track_never_scores_as_raw_dsd() {
        use crate::audio::dsd_engine::dsd::{DsdOutputMode, DsdRate};
        use crate::audio::strategy::{select_strategy_excluded, DeviceCaps, OutputStrategy};

        let dsd = DsdRate::Dsd64;
        let decimated = strategy_track_info(176_400, Some(dsd), Some(DsdOutputMode::PcmDecimation));
        assert!(!decimated.is_dsd);
        assert_eq!(
            select_strategy_excluded(
                &decimated,
                &DeviceCaps {
                    confirmed_dap_native: true,
                    supports_native_dsd: true,
                    supports_dop: true,
                    max_dsd_carrier_rate: 705_600,
                    ..DeviceCaps::default()
                },
                &[],
            ),
            OutputStrategy::DapNative,
            "explicit PCM decimation must not select a raw DSD strategy"
        );
        assert!(!strategy_track_info(176_400, None, None).is_dsd);
        assert!(strategy_track_info(176_400, Some(dsd), Some(DsdOutputMode::Native)).is_dsd);
        assert!(strategy_track_info(176_400, Some(dsd), Some(DsdOutputMode::Dop)).is_dsd);
        let decimated_again =
            strategy_track_info(176_400, Some(dsd), Some(DsdOutputMode::PcmDecimation));
        assert_eq!(decimated_again.sample_rate, 176_400);
        assert_eq!(decimated_again.channels, ANDROID_DIRECT_CHANNELS);
        assert!(!decimated_again.is_dsd);
        assert_eq!(decimated_again.dsd_rate, None);
    }
}
