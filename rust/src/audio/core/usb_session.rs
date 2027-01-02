//! Direct USB reconnect and idle-resume session guard.

#[cfg(all(target_os = "android", feature = "uac2"))]
use crate::audio::commands::PlaybackState;
#[cfg(all(target_os = "android", feature = "uac2"))]
use crate::audio::core::engine_access::read_audio_engine;
use crate::audio::core::engine_access::with_audio_engine;
#[cfg(all(target_os = "android", feature = "uac2"))]
use crate::audio::core::engine_slot::engine_manager;
#[cfg(all(target_os = "android", feature = "uac2"))]
use once_cell::sync::Lazy;

#[cfg(all(target_os = "android", feature = "uac2"))]
#[derive(Clone, PartialEq, Eq)]
enum UsbReconnectTarget {
    Device(String),
    Idle(u64),
    Cancelled(Option<u64>),
}

// Scoped by a serialized PlayerService reconnect request. This also covers
// the second engine negotiation after the decoder discovers the actual rate.
#[cfg(all(target_os = "android", feature = "uac2"))]
static USB_RECONNECT_TARGET: Lazy<parking_lot::Mutex<Option<UsbReconnectTarget>>> =
    Lazy::new(|| parking_lot::Mutex::new(None));

#[cfg(all(target_os = "android", feature = "uac2"))]
pub fn set_android_usb_reconnect_target(device_name: Option<String>, cancel: bool) {
    let mut target = USB_RECONNECT_TARGET.lock();
    if cancel {
        if let Some(current) = target.as_ref() {
            let idle = match current {
                UsbReconnectTarget::Idle(ticket) => Some(*ticket),
                UsbReconnectTarget::Cancelled(ticket) => *ticket,
                UsbReconnectTarget::Device(_) => None,
            };
            *target = Some(UsbReconnectTarget::Cancelled(idle));
        }
    } else {
        *target = device_name.map(UsbReconnectTarget::Device);
    }
}

#[allow(dead_code)]
#[cfg(not(all(target_os = "android", feature = "uac2")))]
pub fn set_android_usb_reconnect_target(_device_name: Option<String>, _cancel: bool) {}

#[cfg(all(target_os = "android", feature = "uac2"))]
pub(crate) fn armed_usb_idle_resume() -> Option<u64> {
    let target = USB_RECONNECT_TARGET.lock();
    match target.as_ref() {
        Some(UsbReconnectTarget::Idle(ticket)) => Some(*ticket),
        Some(UsbReconnectTarget::Cancelled(ticket)) => *ticket,
        _ => None,
    }
}

#[allow(dead_code)]
#[cfg(not(all(target_os = "android", feature = "uac2")))]
pub(crate) fn armed_usb_idle_resume() -> Option<u64> {
    None
}

/// Release a genuinely paused direct USB output, keeping the registered DAC.
/// Returns a ticket that cannot be reused after USB registration changes.
pub fn audio_release_paused_usb_output() -> Result<Option<u64>, String> {
    #[cfg(all(target_os = "android", feature = "uac2"))]
    {
        if !read_audio_engine(|handle| {
            handle.state() == PlaybackState::Paused && handle.output_runtime().direct_usb_active
        })
        .unwrap_or(false)
        {
            return Ok(None);
        }
        let Some(ticket) = crate::uac2::capture_usb_idle_resume()? else {
            return Ok(None);
        };
        if let Err(error) = engine_manager().shutdown() {
            if engine_manager().is_rust_initialized() {
                crate::uac2::forget_usb_idle_resume(ticket);
                return Err(error);
            }
            // The manager detached the handle before teardown failed. Keep
            // the paused source marked closed instead of resuming a dead handle.
            log::error!("Direct USB idle output teardown failed: {error}");
        }
        return Ok(Some(ticket));
    }
    #[cfg(not(all(target_os = "android", feature = "uac2")))]
    Ok(None)
}

/// Guard the next play through both engine negotiation and decoder startup.
pub fn audio_arm_usb_idle_resume(ticket: u64) -> Result<(), String> {
    #[cfg(all(target_os = "android", feature = "uac2"))]
    {
        let mut target = USB_RECONNECT_TARGET.lock();
        if target.is_some() || !crate::uac2::owns_usb_idle_resume(ticket) {
            return Err("The paused USB DAC is no longer available".into());
        }
        *target = Some(UsbReconnectTarget::Idle(ticket));
        return Ok(());
    }
    #[cfg(not(all(target_os = "android", feature = "uac2")))]
    {
        let _ = ticket;
        Err("Direct USB idle resume is unavailable".into())
    }
}

/// Close a failed reopen without releasing the DAC. A successful play retires
/// the ticket; cancellation remains armed until any provisional output closes.
pub fn audio_finish_usb_idle_resume(ticket: u64, started: bool) -> Result<(), String> {
    #[cfg(all(target_os = "android", feature = "uac2"))]
    {
        if armed_usb_idle_resume() != Some(ticket) {
            return Ok(());
        }
        let result = if started {
            crate::uac2::forget_usb_idle_resume(ticket);
            Ok(())
        } else {
            engine_manager().shutdown()
        };
        set_android_usb_reconnect_target(None, false);
        return result;
    }
    #[cfg(not(all(target_os = "android", feature = "uac2")))]
    {
        let _ = (ticket, started);
        Ok(())
    }
}

pub fn start_guarded_play<T>(
    start: impl FnOnce(&crate::audio::engine::AudioEngineHandle) -> Result<T, String>,
) -> Result<T, String> {
    #[cfg(all(target_os = "android", feature = "uac2"))]
    {
        let target = USB_RECONNECT_TARGET.lock().clone();
        // USB readback must finish before holding either the reconnect target
        // or the engine manager lock, which Android also reads for diagnostics.
        let start_if_current = || {
            with_audio_engine(|handle| {
                let current = USB_RECONNECT_TARGET.lock();
                if *current != target {
                    return Err("Direct USB playback request was cancelled".into());
                }
                if target.is_some() && !handle.output_runtime().direct_usb_active {
                    return Err("Direct USB resume refused a managed output".into());
                }
                start(handle)
            })
        };
        return match target.as_ref() {
            None => start_if_current(),
            Some(UsbReconnectTarget::Cancelled(_)) => {
                Err("Direct USB reconnect was cancelled".into())
            }
            Some(UsbReconnectTarget::Device(device)) => {
                crate::uac2::with_live_usb_reconnect(device, start_if_current)
            }
            Some(UsbReconnectTarget::Idle(ticket)) => {
                crate::uac2::with_live_usb_idle_resume(*ticket, start_if_current)
            }
        };
    }
    #[cfg(not(all(target_os = "android", feature = "uac2")))]
    with_audio_engine(start)
}
