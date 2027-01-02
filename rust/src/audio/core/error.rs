//! Typed errors for the public engine API.

#[derive(Debug, thiserror::Error)]
pub enum EngineError {
    #[error("an engine is already active in this process")]
    AlreadyActive,
    #[error("the engine has been released")]
    Released,
    #[error("the engine is not initialized")]
    NotInitialized,
    #[error("invalid request: {0}")]
    InvalidRequest(String),
    #[error("playback engine error: {0}")]
    Engine(String),
}

impl EngineError {
    pub fn engine(message: impl Into<String>) -> Self {
        Self::Engine(message.into())
    }
}
