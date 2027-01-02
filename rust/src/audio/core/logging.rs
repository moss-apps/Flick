//! Engine-owned log forwarding without a dependency on the Flutter adapter.

use std::sync::{Mutex, OnceLock};

type LogForwarder = Box<dyn Fn(String) + Send>;

static LOG_SINK: OnceLock<Mutex<Option<LogForwarder>>> = OnceLock::new();

pub fn set_log_sink(forwarder: Option<Box<dyn Fn(String) + Send>>) {
    let cell = LOG_SINK.get_or_init(|| Mutex::new(None));
    if let Ok(mut guard) = cell.lock() {
        *guard = forwarder;
    }
}

pub fn forward_to_sink(msg: String) {
    let Some(cell) = LOG_SINK.get() else {
        return;
    };
    let Ok(guard) = cell.try_lock() else {
        return;
    };
    if let Some(forwarder) = guard.as_ref() {
        forwarder(msg);
    }
}
