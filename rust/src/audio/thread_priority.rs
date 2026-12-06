//! Best-effort realtime scheduling for audio-driving threads.
//!
//! The render loops (USB direct, DSD offload) block on the HAL/ioctl most of
//! the time, so a FIFO slot is safe and keeps their write cadence honest.
//! Producer threads that do blocking file I/O only get a nice bump: a
//! CPU-bound decoder must never hold a FIFO slot against the render loop.

/// Raise the current thread to render priority: `SCHED_FIFO` (prio 2) with a
/// best-effort nice -16 fallback when the scheduler policy is denied. No-op off
/// Android. Returns the `sched_setscheduler` error; the fallback result is
/// reported separately in the log.
#[cfg(target_os = "android")]
pub fn raise_audio_render_priority() -> Result<(), std::io::Error> {
    let param = libc::sched_param { sched_priority: 2 };
    unsafe {
        let result = libc::sched_setscheduler(0, libc::SCHED_FIFO, &param);
        if result != 0 {
            let err = std::io::Error::last_os_error();
            crate::dev_eprintln!(
                "[AudioSched] SCHED_FIFO failed (errno={}): {}",
                err.raw_os_error().unwrap_or(-1),
                err
            );
            apply_audio_nice(-16);
            return Err(err);
        }
    }
    crate::dev_eprintln!("[AudioSched] SCHED_FIFO priority=2 acquired");
    Ok(())
}

/// Apply a best-effort nice value and log the call result plus the effective
/// value, so a denied fallback is never reported as applied.
#[cfg(target_os = "android")]
fn apply_audio_nice(nice: i32) {
    unsafe {
        if libc::setpriority(libc::PRIO_PROCESS, 0, nice) != 0 {
            let err = std::io::Error::last_os_error();
            crate::dev_eprintln!(
                "[AudioSched] setpriority(nice={}) failed (errno={}): {}",
                nice,
                err.raw_os_error().unwrap_or(-1),
                err
            );
            return;
        }
        *libc::__errno() = 0;
        let effective = libc::getpriority(libc::PRIO_PROCESS, 0);
        if *libc::__errno() == 0 {
            crate::dev_eprintln!(
                "[AudioSched] setpriority(nice={}) applied (effective nice={})",
                nice,
                effective
            );
        } else {
            crate::dev_eprintln!(
                "[AudioSched] setpriority(nice={}) applied (effective nice unavailable)",
                nice
            );
        }
    }
}

/// Producer-side priority: nice -16 only. No-op off Android.
#[cfg(target_os = "android")]
pub fn raise_audio_decode_priority() {
    apply_audio_nice(-16);
}

#[cfg(not(target_os = "android"))]
pub fn raise_audio_render_priority() -> Result<(), std::io::Error> {
    Ok(())
}

#[cfg(not(target_os = "android"))]
pub fn raise_audio_decode_priority() {}
