package com.mossapps.flick

import android.content.Context
import android.hardware.usb.UsbManager
import android.os.Build
import android.os.SystemClock
import org.json.JSONObject

/** Process-local state only. A saved toggle never restarts capture or reuses consent. */
internal object AppRouterRuntime {
    @Volatile var ownsUsb = false
    @Volatile var phase = "stopped"
    @Volatile var sourcePackage: String? = null
    @Volatile var sourceLabel: String? = null
    @Volatile var deviceName: String? = null
    @Volatile var error: String? = null
    @Volatile var nonSilentSamples = 0L
    @Volatile var capturedSamples = 0L
    @Volatile var stopRequested = false
    @Volatile var serviceStarted = false
    @Volatile var phoneOutputSilenced = false

    val diagnostics = AppRouterDiagnostics(elapsedTimeMs = SystemClock::elapsedRealtime)

    @Suppress("DEPRECATION")
    fun beginDiagnostics(context: Context) {
        val packages = context.packageManager
        val sourceVersion = runCatching {
            packages.getPackageInfo(checkNotNull(sourcePackage), 0).versionName
        }.getOrNull()
        val device = runCatching {
            (context.getSystemService(Context.USB_SERVICE) as UsbManager).deviceList[deviceName]
        }.getOrNull()
        diagnostics.begin(mapOf(
            "phoneManufacturer" to Build.MANUFACTURER,
            "phoneModel" to Build.MODEL,
            "androidVersion" to Build.VERSION.RELEASE,
            "androidApi" to Build.VERSION.SDK_INT,
            "flickVersion" to runCatching {
                packages.getPackageInfo(context.packageName, 0).versionName
            }.getOrNull(),
            "sourcePackage" to sourcePackage,
            "sourceLabel" to sourceLabel,
            "sourceVersion" to sourceVersion,
            "dacManufacturer" to runCatching { device?.manufacturerName }.getOrNull(),
            "dacProduct" to runCatching { device?.productName }.getOrNull(),
            "dacVendorId" to device?.vendorId,
            "dacProductId" to device?.productId,
            "silencePhoneOutputRequested" to context
                .getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                .getBoolean("flutter.app_router_silence_phone_output", false),
        ))
    }

    private fun nativeSnapshot(): JSONObject? =
        if (ownsUsb && phase != "awaitingConsent") {
            runCatching { JSONObject(AppRouterNative.nativeStatus()) }.getOrNull()
        } else null

    private fun observeDiagnostics(native: JSONObject?) {
        val values = native?.keys()?.asSequence()?.associateWith {
            native.opt(it).takeUnless { value -> value == JSONObject.NULL }
        } ?: emptyMap()
        diagnostics.observe(phase, capturedSamples, nonSilentSamples, phoneOutputSilenced, error, values)
    }

    /** Must run before nativeStop clears its ring and transport statistics. */
    fun captureFinalDiagnostics() {
        diagnostics.captureStopped()
        observeDiagnostics(nativeSnapshot())
    }

    fun finishDiagnostics(reason: String? = null) {
        if (reason != null) diagnostics.requestStop(reason)
        observeDiagnostics(null)
        diagnostics.finish(phase, error)
    }

    fun snapshot(): Map<String, Any?> {
        val native = nativeSnapshot()
        observeDiagnostics(native)
        return mapOf(
            "supported" to (Build.VERSION.SDK_INT >= 29),
            "phase" to phase,
            "ownsUsb" to ownsUsb,
            "active" to (phase == "capturing" && native?.optBoolean("active") == true),
            "sourcePackage" to sourcePackage,
            "sourceLabel" to sourceLabel,
            "deviceName" to deviceName,
            "captureSampleRate" to 48000,
            "captureBitDepth" to 16,
            "channels" to 2,
            "dacSampleRate" to native?.optInt("sampleRate", 0),
            "bufferFillMs" to native?.optLong("bufferFillMs", 0),
            "underruns" to native?.optLong("underruns", 0),
            "droppedSamples" to native?.optLong("droppedSamples", 0),
            "nonSilentSamples" to nonSilentSamples,
            "capturedSamples" to capturedSamples,
            "phoneOutputSilenced" to phoneOutputSilenced,
            "error" to error,
            "diagnostics" to diagnostics.snapshot(),
        )
    }
}
