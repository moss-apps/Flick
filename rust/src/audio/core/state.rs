//! Playback settings that must survive audio engine recreation.

use crate::audio::crossfader::CrossfadeCurve;
use crate::audio::equalizer::EqBandSpec;
use std::sync::atomic::{AtomicBool, AtomicU32, AtomicU8, Ordering};

const PENDING_VOLUME_NONE: u32 = 0xFFFF_FFFF;

/// Pending and persisted playback settings shared by the engine manager and
/// the control API. Values are consumed once when a new engine is created,
/// except the last volume which is re-applied as a safe fallback.
pub struct PlaybackSettings {
    pending_volume: AtomicU32,
    last_volume: AtomicU32,
    pending_crossfade_enabled: AtomicU8,
    pending_crossfade_duration: AtomicU32,
    pending_crossfade_curve: AtomicU8,
    crossfade_pins_output_rate: AtomicBool,
    pending_eq: std::sync::Mutex<Option<(bool, f32, Vec<EqBandSpec>)>>,
    pending_crossfeed: AtomicU32,
}

impl Default for PlaybackSettings {
    fn default() -> Self {
        Self::new()
    }
}

impl PlaybackSettings {
    pub const fn new() -> Self {
        Self {
            pending_volume: AtomicU32::new(0),
            // ponytail: mirror of the last volume the app pushed. Pending
            // volume is one-shot and consumed on the first engine recreate, so
            // reopening the stream on a sample-rate change would otherwise drop
            // to the callback default of 1.0 = full-scale blast.
            last_volume: AtomicU32::new(1.0f32.to_bits()),
            pending_crossfade_enabled: AtomicU8::new(u8::MAX),
            pending_crossfade_duration: AtomicU32::new(0xFFFF_FFFF),
            pending_crossfade_curve: AtomicU8::new(u8::MAX),
            crossfade_pins_output_rate: AtomicBool::new(false),
            pending_eq: std::sync::Mutex::new(None),
            pending_crossfeed: AtomicU32::new(u32::MAX),
        }
    }

    pub fn set_pending_volume(&self, volume: f32) {
        self.pending_volume
            .store(volume.to_bits(), Ordering::Relaxed);
        self.last_volume.store(volume.to_bits(), Ordering::Relaxed);
    }

    pub fn take_pending_volume(&self) -> Option<f32> {
        let bits = self.pending_volume.load(Ordering::Relaxed);
        if bits == PENDING_VOLUME_NONE {
            return None;
        }
        self.pending_volume
            .store(PENDING_VOLUME_NONE, Ordering::Relaxed);
        Some(f32::from_bits(bits))
    }

    pub fn last_volume(&self) -> f32 {
        f32::from_bits(self.last_volume.load(Ordering::Relaxed))
    }

    pub fn set_pending_crossfade(&self, enabled: bool, duration_secs: f32) {
        self.pending_crossfade_enabled
            .store(if enabled { 1 } else { 0 }, Ordering::Relaxed);
        self.pending_crossfade_duration
            .store(duration_secs.to_bits(), Ordering::Relaxed);
    }

    pub fn set_pending_crossfade_curve(&self, curve: CrossfadeCurve) {
        let raw = match curve {
            CrossfadeCurve::EqualPower => 0,
            CrossfadeCurve::Linear => 1,
            CrossfadeCurve::SquareRoot => 2,
            CrossfadeCurve::SCurve => 3,
        };
        self.pending_crossfade_curve.store(raw, Ordering::Relaxed);
    }

    pub fn take_pending_crossfade(&self) -> Option<(bool, f32, CrossfadeCurve)> {
        let enabled_raw = self
            .pending_crossfade_enabled
            .swap(u8::MAX, Ordering::Relaxed);
        if enabled_raw == u8::MAX {
            return None;
        }
        let enabled = enabled_raw == 1;
        let dur_bits = self
            .pending_crossfade_duration
            .swap(0xFFFF_FFFF, Ordering::Relaxed);
        let duration_secs = if dur_bits == 0xFFFF_FFFF {
            3.0
        } else {
            f32::from_bits(dur_bits)
        };
        let curve_raw = self
            .pending_crossfade_curve
            .swap(u8::MAX, Ordering::Relaxed);
        let curve = match curve_raw {
            1 => CrossfadeCurve::Linear,
            2 => CrossfadeCurve::SquareRoot,
            3 => CrossfadeCurve::SCurve,
            _ => CrossfadeCurve::EqualPower,
        };
        Some((enabled, duration_secs, curve))
    }

    pub fn set_pending_equalizer(&self, enabled: bool, preamp_db: f32, specs: Vec<EqBandSpec>) {
        *self
            .pending_eq
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner()) = Some((enabled, preamp_db, specs));
    }

    pub fn take_pending_equalizer(&self) -> Option<(bool, f32, Vec<EqBandSpec>)> {
        self.pending_eq
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner())
            .take()
    }

    pub fn set_pending_crossfeed(&self, level: u8) {
        self.pending_crossfeed
            .store(u32::from(level), Ordering::Relaxed);
    }

    pub fn take_pending_crossfeed(&self) -> Option<u8> {
        let raw = self.pending_crossfeed.swap(u32::MAX, Ordering::Relaxed);
        if raw == u32::MAX {
            None
        } else {
            Some(raw as u8)
        }
    }

    /// While crossfade is enabled the output clock stays pinned to the rate of
    /// the track that started playback, so mismatched-rate successors can still
    /// be queued and faded; explicit plays still renegotiate to the native rate.
    pub fn set_crossfade_pins_output_rate(&self, enabled: bool) {
        self.crossfade_pins_output_rate
            .store(enabled, Ordering::Relaxed);
    }

    pub fn crossfade_pins_output_rate(&self) -> bool {
        self.crossfade_pins_output_rate.load(Ordering::Relaxed)
    }
}
