package com.mossapps.flick

/** Bounded, process-local snapshots. Never stores PCM, consent tokens or track data. */
internal class AppRouterDiagnostics(
    private val wallTimeMs: () -> Long = System::currentTimeMillis,
    private val elapsedTimeMs: () -> Long = { System.nanoTime() / 1_000_000 },
) {
    private class Session(
        val fields: MutableMap<String, Any?>,
        val startedElapsedMs: Long,
        var captureStartedElapsedMs: Long? = null,
        var captureStoppedElapsedMs: Long? = null,
    )

    private var current: Session? = null
    private var last: Map<String, Any?>? = null

    @Synchronized
    fun begin(metadata: Map<String, Any?>) {
        // Diagnostics must not prevent a new session if an interrupted start
        // missed its final callback. Ownership is enforced separately.
        if (current != null) {
            requestStop("interrupted")
            finish("error", null)
        }
        val fields = metadata.filterKeys { it in METADATA_KEYS }.toMutableMap()
        fields.putAll(mapOf(
            "startedAtUtcMs" to wallTimeMs(),
            "phase" to "awaitingConsent",
            "captureSampleRate" to 48000,
            "captureBitDepth" to 16,
            "captureChannels" to 2,
            "capturedSamples" to 0L,
            "nonSilentSamples" to 0L,
            "phoneOutputSilenced" to false,
            "phoneOutputSilencedDuringSession" to false,
            "nativeStatsAvailable" to false,
            "stopReason" to null,
            "error" to null,
        ))
        current = Session(fields, elapsedTimeMs())
    }

    @Synchronized
    fun captureStarted() {
        current?.let {
            if (it.captureStartedElapsedMs == null) it.captureStartedElapsedMs = elapsedTimeMs()
        }
    }

    @Synchronized
    fun captureStopped() {
        current?.let {
            if (it.captureStartedElapsedMs != null && it.captureStoppedElapsedMs == null) {
                it.captureStoppedElapsedMs = elapsedTimeMs()
            }
        }
    }

    @Synchronized
    fun observe(
        phase: String,
        capturedSamples: Long,
        nonSilentSamples: Long,
        phoneOutputSilenced: Boolean,
        error: String?,
        native: Map<String, Any?> = emptyMap(),
    ) {
        val fields = current?.fields ?: return
        fields["phase"] = phase
        fields["capturedSamples"] = maxOf(fields["capturedSamples"] as Long, capturedSamples)
        fields["nonSilentSamples"] = maxOf(fields["nonSilentSamples"] as Long, nonSilentSamples)
        fields["phoneOutputSilenced"] = phoneOutputSilenced
        if (phoneOutputSilenced) fields["phoneOutputSilencedDuringSession"] = true
        if (error != null) fields["error"] = error
        // An absent native snapshot is unknown, not a zero-valued healthy stream.
        if ((native["sampleRate"] as? Number)?.toInt()?.let { it > 0 } == true) {
            fields["nativeStatsAvailable"] = true
            NATIVE_FIELDS.forEach { (source, target) ->
                val value = native[source]
                if (value is Number || value is Boolean) fields[target] = value
            }
            val fill = (native["bufferFillMs"] as? Number)?.toLong()
            if (fill != null && fill >= 0) {
                fields["observedBufferMinMs"] = minOf(
                    (fields["observedBufferMinMs"] as? Number)?.toLong() ?: fill, fill,
                )
                fields["observedBufferMaxMs"] = maxOf(
                    (fields["observedBufferMaxMs"] as? Number)?.toLong() ?: fill, fill,
                )
            }
        }
        fields["observedAtUtcMs"] = wallTimeMs()
    }

    @Synchronized
    fun requestStop(reason: String) {
        val fields = current?.fields ?: return
        // Preserve the first cause, including a user stop followed by teardown errors.
        if (fields["stopReason"] == null) fields["stopReason"] = reason
    }

    @Synchronized
    fun finish(phase: String, error: String?) {
        val session = current ?: return
        captureStopped()
        session.fields["phase"] = phase
        if (error != null) session.fields["error"] = error
        if (session.fields["stopReason"] == null) session.fields["stopReason"] = "unknown"
        last = report(session) + ("endedAtUtcMs" to wallTimeMs())
        current = null
    }

    @Synchronized
    fun snapshot(): Map<String, Any?> = mapOf(
        "currentSession" to current?.let(::report),
        "lastSession" to last?.toMap(),
    )

    private fun report(session: Session): Map<String, Any?> {
        val now = elapsedTimeMs()
        return session.fields.toMap() + mapOf(
            "elapsedMs" to (now - session.startedElapsedMs).coerceAtLeast(0),
            "captureDurationMs" to session.captureStartedElapsedMs?.let {
                ((session.captureStoppedElapsedMs ?: now) - it).coerceAtLeast(0)
            },
        )
    }

    companion object {
        private val METADATA_KEYS = setOf(
            "phoneManufacturer", "phoneModel", "androidVersion", "androidApi",
            "flickVersion", "sourcePackage", "sourceLabel", "sourceVersion",
            "dacManufacturer", "dacProduct", "dacVendorId", "dacProductId",
            "silencePhoneOutputRequested",
        )
        private val NATIVE_FIELDS = mapOf(
            "sampleRate" to "dacSampleRate",
            "bitDepth" to "usbPcmBitDepth",
            "channels" to "usbChannels",
            "bufferFillMs" to "bufferFillMs",
            "bufferCapacityMs" to "bufferCapacityMs",
            "underruns" to "underruns",
            "droppedSamples" to "droppedSamples",
            "transportUnverified" to "transportUnverified",
        )
    }
}
