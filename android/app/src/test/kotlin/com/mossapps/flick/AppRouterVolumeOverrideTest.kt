package com.mossapps.flick

import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class AppRouterVolumeOverrideTest {
    private var mediaVolume = 7
    private var route = "speaker"
    private var muted = false
    private var fixed = false
    private val writes = mutableListOf<Int>()

    private fun lease(write: (Int) -> Unit = { mediaVolume = it }) = AppRouterVolumeOverride(
        readVolume = { mediaVolume },
        writeVolume = { writes += it; write(it) },
        readRoute = { route },
        isMuted = { muted },
        canChangeVolume = { !fixed },
    )

    @Test
    fun restoresOriginalVolumeExactlyOnceAfterStop() {
        val override = lease()
        override.begin()
        override.begin()
        assertEquals(0, mediaVolume)
        override.observeVolume(0) // Our own change is not a user override.
        override.finish()
        override.finish()
        assertEquals(7, mediaVolume)
        assertEquals(listOf(0, 7), writes)
    }

    @Test
    fun alreadyZeroDoesNotAcquireVolumeOrLaterUnmute() {
        mediaVolume = 0
        val override = lease()
        override.begin()
        override.finish()
        assertEquals(0, mediaVolume)
        assertEquals(emptyList<Int>(), writes)
    }

    @Test
    fun alreadyMutedIsLeftUntouched() {
        muted = true
        val override = lease()
        override.begin()
        override.finish()
        assertEquals(7, mediaVolume)
        assertEquals(emptyList<Int>(), writes)
    }

    @Test
    fun userVolumeChangeIsNotOverwrittenOrForcedBackToZero() {
        val override = lease()
        override.begin()
        mediaVolume = 3
        override.observeVolume(3)
        override.finish()
        assertEquals(3, mediaVolume)
        assertEquals(listOf(0), writes)
    }

    @Test
    fun userReturningVolumeToZeroDoesNotRestoreTheOldLevel() {
        val override = lease()
        override.begin()
        mediaVolume = 3
        override.observeVolume(3)
        mediaVolume = 0
        override.observeVolume(0)
        override.finish()
        assertEquals(0, mediaVolume)
        assertEquals(listOf(0), writes)
    }

    @Test
    fun finalVolumeCheckProtectsAgainstAMissedChange() {
        val override = lease()
        override.begin()
        mediaVolume = 4
        override.finish()
        assertEquals(4, mediaVolume)
        assertEquals(listOf(0), writes)
    }

    @Test
    fun changedOutputDoesNotReceiveTheOldRoutesVolume() {
        val override = lease()
        override.begin()
        route = "headphones"
        override.observeRoute()
        route = "speaker" // Even a round trip invalidates the old lease.
        override.observeRoute()
        override.finish()
        assertEquals(0, mediaVolume)
        assertEquals(listOf(0), writes)
    }

    @Test
    fun finalRouteCheckProtectsAgainstAMissedDeviceCallback() {
        val override = lease()
        override.begin()
        route = "headphones"
        override.finish()
        assertEquals(0, mediaVolume)
        assertEquals(listOf(0), writes)
    }

    @Test
    fun usbDetachAbandonsRestorationEvenIfAndroidOutputListIsUnchanged() {
        val override = lease()
        override.begin()
        override.abandonRestoration()
        override.finish()
        assertEquals(0, mediaVolume)
        assertEquals(listOf(0), writes)
    }

    @Test
    fun startupFailureAfterMutingStillRestoresOnCleanup() {
        val override = lease {
            mediaVolume = it
            if (it == 0) error("Failed after applying volume")
        }
        assertThrows(IllegalStateException::class.java) { override.begin() }
        override.finish()
        assertEquals(7, mediaVolume)
        assertEquals(listOf(0, 7), writes)
    }

    @Test
    fun fixedVolumeFailsBeforeChangingAnything() {
        fixed = true
        val override = lease()
        assertThrows(IllegalStateException::class.java) { override.begin() }
        override.finish()
        assertEquals(emptyList<Int>(), writes)
    }

    @Test
    fun ignoredVolumeRequestIsReportedWithoutAnUnnecessaryRestore() {
        val override = lease { }
        assertThrows(IllegalStateException::class.java) { override.begin() }
        override.finish()
        assertEquals(7, mediaVolume)
        assertEquals(listOf(0), writes)
    }
}
