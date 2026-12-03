package com.mossapps.flick

/** A session-scoped volume lease, independent of Android and of DAC volume. */
internal class AppRouterVolumeOverride(
    private val readVolume: () -> Int,
    private val writeVolume: (Int) -> Unit,
    private val readRoute: () -> String,
    private val isMuted: () -> Boolean,
    private val canChangeVolume: () -> Boolean,
) {
    private var started = false
    private var originalVolume: Int? = null
    private var originalRoute: String? = null

    @Synchronized
    fun begin() {
        if (started) return
        started = true
        val volume = readVolume()
        // Already silent: do not acquire a lease or later unmute the phone.
        if (volume == 0 || isMuted()) return
        check(canChangeVolume()) { "Android Media volume cannot be changed on this device." }
        originalRoute = readRoute()
        originalVolume = volume
        // Keep the lease if this throws after applying the change: cleanup must
        // still be able to restore it after a partially failed start.
        writeVolume(0)
        check(readVolume() == 0) { "Android did not silence Media output. Stop routing and disable phone-output silencing." }
    }

    @Synchronized
    fun observeVolume(volume: Int) {
        // Once someone changes the level, even if they later return to zero,
        // their choice takes precedence. Never keep forcing the stream silent.
        if (volume != 0) originalVolume = null
    }

    @Synchronized
    fun observeRoute() {
        if (originalVolume != null && readRoute() != originalRoute) {
            originalVolume = null
        }
    }

    @Synchronized
    fun abandonRestoration() {
        originalVolume = null
    }

    @Synchronized
    fun finish() {
        val volume = originalVolume ?: return
        originalVolume = null // Release once, including when restoration fails.
        if (readVolume() == 0 && readRoute() == originalRoute) {
            writeVolume(volume)
        }
    }
}
