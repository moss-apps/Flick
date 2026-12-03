package com.mossapps.flick

import org.junit.Assert.*
import org.junit.Test

class AppRouterDiagnosticsTest {
    private var wallTime = 1_000_000L
    private var elapsed = 100L
    private val diagnostics = AppRouterDiagnostics({ wallTime }, { elapsed })
    private val native = mapOf(
        "sampleRate" to 48000, "bitDepth" to 16, "channels" to 2,
        "bufferFillMs" to 95L, "bufferCapacityMs" to 200L,
        "underruns" to 3L, "droppedSamples" to 12L,
        "transportUnverified" to true,
    )

    @Suppress("UNCHECKED_CAST")
    private fun current() = diagnostics.snapshot()["currentSession"] as Map<String, Any?>

    @Suppress("UNCHECKED_CAST")
    private fun last() = diagnostics.snapshot()["lastSession"] as Map<String, Any?>

    private fun begin() = diagnostics.begin(mapOf(
        "sourceLabel" to "Music", "sourcePackage" to "org.example.music",
        "sourceVersion" to "1.2", "dacProduct" to "USB DAC",
        "serialNumber" to "never-export", "consent" to "never-export", "pcm" to listOf(1, 2),
    ))

    private fun observe(
        native: Map<String, Any?> = this.native,
        captured: Long = 960,
        silenced: Boolean = false,
        error: String? = null,
    ) = diagnostics.observe("capturing", captured, 100L, silenced, error, native)

    @Test
    fun emptyProcessHasNoSessionsAndDoesNotManufactureTelemetry() {
        assertNull(diagnostics.snapshot()["currentSession"])
        assertNull(diagnostics.snapshot()["lastSession"])
    }

    @Test
    fun startupMetadataIsAllowlistedAndMissingStatsAreUnknown() {
        begin()
        val report = current()
        assertEquals("Music", report["sourceLabel"])
        assertEquals(48000, report["captureSampleRate"])
        assertEquals(false, report["nativeStatsAvailable"])
        assertFalse(report.containsKey("underruns"))
        assertFalse(report.containsKey("serialNumber"))
        assertFalse(report.containsKey("consent"))
        assertFalse(report.containsKey("pcm"))
    }

    @Test
    fun liveSnapshotIncludesSourceFormatHealthAndObservedRange() {
        begin()
        observe()
        observe(native + ("bufferFillMs" to 110L))
        assertEquals(48000, current()["dacSampleRate"])
        assertEquals(3L, current()["underruns"])
        assertEquals(12L, current()["droppedSamples"])
        assertEquals(95L, current()["observedBufferMinMs"])
        assertEquals(110L, current()["observedBufferMaxMs"])
    }

    @Test
    fun finalSnapshotRetainsStatsAfterNativeTeardownAndMissingQueries() {
        begin()
        diagnostics.captureStarted()
        observe()
        elapsed += 30_000
        diagnostics.captureStopped()
        diagnostics.requestStop("usb_disconnected")
        observe(emptyMap())
        elapsed += 50
        diagnostics.finish("error", "USB DAC disconnected.")
        assertNull(diagnostics.snapshot()["currentSession"])
        assertEquals(3L, last()["underruns"])
        assertEquals(12L, last()["droppedSamples"])
        assertEquals("usb_disconnected", last()["stopReason"])
        assertEquals("USB DAC disconnected.", last()["error"])
        assertEquals(30_000L, last()["captureDurationMs"])
        assertEquals(30_050L, last()["elapsedMs"])
    }

    @Test
    fun finishedSessionIsFrozenAndStopIsIdempotent() {
        begin()
        observe()
        diagnostics.requestStop("user_stop")
        diagnostics.finish("stopped", null)
        val report = last()
        elapsed += 10_000
        wallTime += 10_000
        observe(native + ("underruns" to 999L))
        diagnostics.finish("error", "late callback")
        assertEquals(report, last())
    }

    @Test
    fun newSessionResetsCountersButKeepsOnlyOneCompletedSession() {
        begin()
        observe()
        diagnostics.finish("stopped", null)
        begin()
        assertEquals(3L, last()["underruns"])
        assertFalse(current().containsKey("underruns"))
        assertEquals(0L, current()["capturedSamples"])
        diagnostics.requestStop("consent_denied")
        diagnostics.finish("stopped", null)
        assertEquals("consent_denied", last()["stopReason"])
        assertFalse(last().containsKey("underruns"))
    }

    @Test
    fun firstStopCauseSurvivesCleanupErrors() {
        begin()
        diagnostics.requestStop("disabled")
        diagnostics.requestStop("service_destroyed")
        diagnostics.finish("error", "Volume restoration failed")
        assertEquals("disabled", last()["stopReason"])
        assertEquals("Volume restoration failed", last()["error"])
    }

    @Test
    fun durationUsesMonotonicTimeNotWallClockChanges() {
        begin()
        elapsed += 10
        diagnostics.captureStarted()
        elapsed += 50
        wallTime -= 60_000
        diagnostics.finish("stopped", null)
        assertEquals(60L, last()["elapsedMs"])
        assertEquals(50L, last()["captureDurationMs"])
    }

    @Test
    fun capturedCountersAndSilencingHistorySurviveFinalStateReset() {
        begin()
        observe(captured = 1920, silenced = true)
        observe(captured = 960, silenced = false)
        assertEquals(1920L, current()["capturedSamples"])
        assertEquals(false, current()["phoneOutputSilenced"])
        assertEquals(true, current()["phoneOutputSilencedDuringSession"])
    }

    @Test
    fun snapshotsAreIndependentOfLaterLiveUpdates() {
        begin()
        observe()
        val before = current()
        observe(native + ("bufferFillMs" to 130L))
        assertEquals(95L, before["bufferFillMs"])
        assertEquals(130L, current()["bufferFillMs"])
    }
}
