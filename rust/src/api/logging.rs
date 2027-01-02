use crate::frb_generated::StreamSink;

pub fn register_log_sink(sink: StreamSink<String>) {
    crate::audio::core::logging::set_log_sink(Some(Box::new(move |msg| {
        let _ = sink.add(msg);
    })));
}

pub(crate) fn forward_to_sink(msg: String) {
    crate::audio::core::logging::forward_to_sink(msg);
}
