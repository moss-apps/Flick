//! Engine-owned state and reusable public API.
//!
//! This module must not depend on the Flutter Rust Bridge adapter in
//! `crate::api`. The adapter layers on top of these types and functions.

pub mod dsd_context;
pub mod engine_access;
pub mod engine_slot;
pub mod error;
pub mod logging;
pub mod playback;
pub mod player;
pub mod state;
pub mod uac2_types;
pub mod usb_session;

pub use dsd_context::DsdContext;
pub use error::EngineError;
pub use player::{
    EngineConfig, FlickEngine, IdentityEvidence, OutputReport, PlayRequest, SourceReport,
};
pub use state::PlaybackSettings;
