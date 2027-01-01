//! Command definitions for audio engine control.
//!
//! Commands are sent from Dart through lock-free channels to avoid
//! blocking the audio thread.

use crate::audio::decoder_handle::DecoderHandle;
use crate::audio::equalizer::EqBandSpec;
use crate::audio::source::{AudioSource, SourceIdentity};
use std::path::PathBuf;

/// Commands that can be sent to the audio engine.
pub enum AudioCommand {
    /// Load and play a track immediately
    Play { path: PathBuf },
    /// Load and play a track using a pre-probed decoder/source pair, then
    /// acknowledge that the engine has left the previous playback state.
    PlayPrepared {
        source: AudioSource,
        decoder_handle: DecoderHandle,
        completed: crossbeam_channel::Sender<()>,
    },
    /// Queue a track for gapless playback (starts when current ends)
    QueueNext { path: PathBuf },
    /// Queue a track using a pre-probed decoder/source pair.
    QueueNextPrepared {
        source: AudioSource,
        decoder_handle: DecoderHandle,
    },
    /// Pause playback (maintains position), acknowledging output suspension.
    Pause {
        completed: crossbeam_channel::Sender<()>,
    },
    /// Resume playback from paused position, acknowledging the state change.
    Resume {
        completed: crossbeam_channel::Sender<()>,
    },
    /// Stop playback completely and clear buffers
    Stop {
        completed: crossbeam_channel::Sender<()>,
    },
    /// Seek to a position in seconds
    Seek { position_secs: f64 },
    /// Set the main volume (0.0 to 1.0)
    SetVolume { volume: f32 },
    /// Set the effective ReplayGain (dB) for the current track and the
    /// default applied to sources spawned afterwards (next track, seek
    /// re-spawn). 0.0 = ReplayGain off.
    SetReplayGain { gain_db: f32 },
    /// Set only the spawn-time default ReplayGain (dB). Used when pre-queueing
    /// the next gapless track: the running source keeps its own gain.
    SetReplayGainDefault { gain_db: f32 },
    /// Enable/disable crossfade and set duration
    SetCrossfade { enabled: bool, duration_secs: f32 },
    /// Set the crossfade curve type
    SetCrossfadeCurve {
        curve: crate::audio::crossfader::CrossfadeCurve,
    },
    /// Set playback speed (0.5 to 2.0)
    SetPlaybackSpeed { speed: f32 },
    /// Set EQ: enabled, broadband preamp (dB) and a variable list of band specs
    /// (real per-type biquads).
    SetEqualizer {
        enabled: bool,
        preamp_db: f32,
        specs: Vec<EqBandSpec>,
    },
    /// Set pitch shift in semitones (tempo preserved). 0 = bypass.
    SetPitchShift { semitones: f32 },
    /// Set BS2B crossfeed level (Off/Default/Crossfeed/CrossfeedEasy).
    SetCrossfeed {
        level: crate::audio::crossfeed::CrossfeedLevel,
    },
    /// Configure compressor settings.
    SetCompressor {
        enabled: bool,
        threshold_db: f32,
        ratio: f32,
        attack_ms: f32,
        release_ms: f32,
        makeup_gain_db: f32,
    },
    /// Configure limiter settings.
    SetLimiter {
        enabled: bool,
        input_gain_db: f32,
        ceiling_db: f32,
        release_ms: f32,
    },
    /// Configure spatial/time FX settings.
    SetFx {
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
    },
    /// Enable/disable the impulse-response convolver and set its wet/dry mix.
    SetConvolver { enabled: bool, mix: f32 },
    /// Load pre-decoded IR coefficients into the convolver (off-callback).
    /// `coeffs` is 1 (mono) or 2 (stereo L/R) tap vectors.
    SetConvolverIr { coeffs: Vec<Vec<f32>> },
    /// Remove the current IR (frees taps; convolver becomes no-op).
    ClearConvolverIr,
    /// Enable/disable Repeat One. Complete any fade already underway, then
    /// discard unused successors and suppress new handoffs.
    SetRepeatOne { enabled: bool },
    /// Switch pipeline mode at runtime (e.g. when Bit-perfect (DAP Internal) is toggled).
    SetPipelineMode { passthrough: bool },
    /// Toggle the volume-only Direct USB callback bypass.
    SetVolumeOnly { enabled: bool },
    /// Override pipeline to Dop for DoP DSD playback, or restore base mode.
    SetDopOverride { is_dop: bool },
    /// Trigger crossfade to next track immediately
    CrossfadeToNext,
    /// Skip to the next track (with crossfade if enabled)
    SkipToNext,
    /// Shutdown the audio engine
    Shutdown,
}

/// Current playback state reported back to Dart.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PlaybackState {
    /// Engine is idle, no track loaded
    Idle,
    /// Track is loaded and playing
    Playing,
    /// Playback is paused
    Paused,
    /// Currently buffering/loading
    Buffering,
    /// Crossfading between tracks
    Crossfading,
    /// Playback stopped (track ended or stop called)
    Stopped,
}

impl Default for PlaybackState {
    fn default() -> Self {
        Self::Idle
    }
}

/// Progress update sent to Dart via callbacks.
#[derive(Debug, Clone, Copy)]
pub struct PlaybackProgress {
    /// Current position in seconds
    pub position_secs: f64,
    /// Total duration in seconds (if known)
    pub duration_secs: Option<f64>,
    /// Current buffer fill level (0.0 to 1.0)
    pub buffer_level: f32,
}

/// Events emitted by the audio engine for Dart to handle.
#[derive(Debug, Clone)]
pub enum AudioEvent {
    /// Playback state changed
    StateChanged(PlaybackState),
    /// Progress update (sent periodically during playback)
    Progress(PlaybackProgress),
    /// A track finished, optionally handing off to another native source.
    TrackEnded {
        source: SourceIdentity,
        next_playback_id: Option<u64>,
    },
    /// Crossfade started between tracks
    CrossfadeStarted {
        from: SourceIdentity,
        to: SourceIdentity,
    },
    /// Error occurred during playback
    Error { message: String },
    /// Next track is ready (for gapless)
    NextTrackReady { source: SourceIdentity },
}
