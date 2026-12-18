package com.mossapps.flick

internal interface PlaybackWakeLockHandle {
    val isHeld: Boolean
    fun acquire(timeoutMillis: Long)
    fun renew(timeoutMillis: Long)
    fun release()
}

internal interface WakeLockRenewal {
    fun cancel()
}

/**
 * Owns the playback wake lock lifecycle independently of notification updates.
 *
 * The lock is always acquired with a finite timeout and renewed while playback
 * stays active, so a missed pause/stop notification can never leave it held
 * indefinitely. Repeated updates are idempotent.
 */
internal class PlaybackWakeLock(
    private val handle: PlaybackWakeLockHandle,
    private val scheduleRenewal: (delayMillis: Long, action: () -> Unit) -> WakeLockRenewal,
    private val log: (String) -> Unit = {},
    private val timeoutMillis: Long = DEFAULT_TIMEOUT_MILLIS,
    private val renewalDelayMillis: Long = DEFAULT_RENEWAL_DELAY_MILLIS,
) {
    companion object {
        const val DEFAULT_TIMEOUT_MILLIS = 60L * 60L * 1000L

        // Renew before the one-hour timeout so a delayed handler cannot let
        // the lock expire while playback is still active.
        const val DEFAULT_RENEWAL_DELAY_MILLIS = DEFAULT_TIMEOUT_MILLIS - 5L * 60L * 1000L
    }

    private var shouldHold = false
    private var renewal: WakeLockRenewal? = null

    fun update(playing: Boolean) {
        shouldHold = playing
        if (playing) {
            if (!handle.isHeld) {
                handle.acquire(timeoutMillis)
                log("Acquired PARTIAL_WAKE_LOCK")
            }
            if (renewal == null) {
                scheduleNextRenewal()
            }
        } else {
            cancelRenewal()
            if (handle.isHeld) {
                handle.release()
                log("Released PARTIAL_WAKE_LOCK")
            }
        }
    }

    fun release() = update(false)

    private fun scheduleNextRenewal() {
        renewal = scheduleRenewal(renewalDelayMillis) {
            renewal = null
            if (!shouldHold) return@scheduleRenewal
            if (handle.isHeld) {
                handle.renew(timeoutMillis)
                log("Renewed PARTIAL_WAKE_LOCK")
            } else {
                handle.acquire(timeoutMillis)
                log("Reacquired PARTIAL_WAKE_LOCK")
            }
            scheduleNextRenewal()
        }
    }

    private fun cancelRenewal() {
        renewal?.cancel()
        renewal = null
    }
}
