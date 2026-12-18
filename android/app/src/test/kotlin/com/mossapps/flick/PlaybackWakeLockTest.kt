package com.mossapps.flick

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class PlaybackWakeLockTest {
    private class FakeHandle : PlaybackWakeLockHandle {
        override var isHeld: Boolean = false
        var acquireCount = 0
        var renewCount = 0
        var releaseCount = 0
        val timeouts = mutableListOf<Long>()

        override fun acquire(timeoutMillis: Long) {
            acquireCount++
            timeouts += timeoutMillis
            isHeld = true
        }

        override fun renew(timeoutMillis: Long) {
            renewCount++
            timeouts += timeoutMillis
            isHeld = true
        }

        override fun release() {
            releaseCount++
            isHeld = false
        }
    }

    private class FakeRenewal : WakeLockRenewal {
        var cancelled = false
        override fun cancel() {
            cancelled = true
        }
    }

    private class FakeScheduler {
        val delays = mutableListOf<Long>()
        val actions = mutableListOf<() -> Unit>()
        val renewals = mutableListOf<FakeRenewal>()

        fun schedule(delayMillis: Long, action: () -> Unit): WakeLockRenewal {
            delays += delayMillis
            actions += action
            return FakeRenewal().also { renewals += it }
        }

        fun fire(index: Int = actions.lastIndex) {
            actions[index]()
        }
    }

    @Test
    fun acquiresWithFiniteTimeoutOnPlay() {
        val handle = FakeHandle()
        val scheduler = FakeScheduler()
        val lock = PlaybackWakeLock(handle, scheduler::schedule)

        lock.update(true)

        assertTrue(handle.isHeld)
        assertEquals(1, handle.acquireCount)
        assertEquals(listOf(PlaybackWakeLock.DEFAULT_TIMEOUT_MILLIS), handle.timeouts)
        assertEquals(listOf(PlaybackWakeLock.DEFAULT_RENEWAL_DELAY_MILLIS), scheduler.delays)
    }

    @Test
    fun releasesOnPauseAndDoesNotReleaseWhenUnheld() {
        val handle = FakeHandle()
        val scheduler = FakeScheduler()
        val lock = PlaybackWakeLock(handle, scheduler::schedule)

        lock.update(false)
        assertEquals(0, handle.releaseCount)

        lock.update(true)
        lock.update(false)
        assertFalse(handle.isHeld)
        assertEquals(1, handle.releaseCount)
        assertTrue(scheduler.renewals.single().cancelled)

        lock.update(false)
        assertEquals(1, handle.releaseCount)
    }

    @Test
    fun repeatedUpdatesDoNotDoubleAcquireOrReschedule() {
        val handle = FakeHandle()
        val scheduler = FakeScheduler()
        val lock = PlaybackWakeLock(handle, scheduler::schedule)

        lock.update(true)
        lock.update(true)
        lock.update(true)

        assertEquals(1, handle.acquireCount)
        assertEquals(1, scheduler.delays.size)
    }

    @Test
    fun resumesAfterPauseWithFreshFiniteAcquire() {
        val handle = FakeHandle()
        val scheduler = FakeScheduler()
        val lock = PlaybackWakeLock(handle, scheduler::schedule)

        lock.update(true)
        lock.update(false)
        lock.update(true)

        assertEquals(2, handle.acquireCount)
        assertTrue(handle.isHeld)
        assertEquals(2, scheduler.delays.size)
    }

    @Test
    fun renewsBeforeOneHourBoundaryAndSchedulesNextRenewal() {
        val handle = FakeHandle()
        val scheduler = FakeScheduler()
        val lock = PlaybackWakeLock(handle, scheduler::schedule)

        lock.update(true)
        scheduler.fire()

        assertTrue(handle.isHeld)
        assertEquals(1, handle.acquireCount)
        assertEquals(1, handle.renewCount)
        assertTrue(scheduler.delays.first() < PlaybackWakeLock.DEFAULT_TIMEOUT_MILLIS)
        assertEquals(2, scheduler.delays.size)

        scheduler.fire()
        assertEquals(2, handle.renewCount)
        assertEquals(3, scheduler.delays.size)
    }

    @Test
    fun renewalReacquiresIfSystemAlreadyDroppedTheLock() {
        val handle = FakeHandle()
        val scheduler = FakeScheduler()
        val lock = PlaybackWakeLock(handle, scheduler::schedule)

        lock.update(true)
        handle.isHeld = false
        scheduler.fire()

        assertTrue(handle.isHeld)
        assertEquals(2, handle.acquireCount)
        assertEquals(0, handle.renewCount)
    }

    @Test
    fun releaseStopsRenewalAndIsIdempotent() {
        val handle = FakeHandle()
        val scheduler = FakeScheduler()
        val lock = PlaybackWakeLock(handle, scheduler::schedule)

        lock.update(true)
        lock.release()
        lock.release()

        assertFalse(handle.isHeld)
        assertEquals(1, handle.releaseCount)
        assertTrue(scheduler.renewals.single().cancelled)
    }

    @Test
    fun engineInitiatedPauseReleasesLock() {
        val handle = FakeHandle()
        val scheduler = FakeScheduler()
        val lock = PlaybackWakeLock(handle, scheduler::schedule)

        lock.update(true)
        lock.update(false)

        assertFalse(handle.isHeld)
        assertEquals(1, handle.releaseCount)
    }
}
