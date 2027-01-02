//! Process-wide engine manager instance shared by core callers and adapters.

use crate::audio::manager::EngineManager;
use once_cell::sync::Lazy;

static ENGINE_MANAGER: Lazy<EngineManager> = Lazy::new(EngineManager::new);

pub fn engine_manager() -> &'static EngineManager {
    &ENGINE_MANAGER
}
