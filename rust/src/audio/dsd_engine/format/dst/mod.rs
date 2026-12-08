//! Independent DST decoder for DSDIFF files.

mod arith;
mod bitreader;
mod frame;
mod header;
mod source_model;

pub use frame::DstFrameDecoder;
pub use header::MAX_CHANNELS;
