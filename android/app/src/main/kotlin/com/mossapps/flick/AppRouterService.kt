package com.mossapps.flick

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.hardware.usb.UsbDevice
import android.hardware.usb.UsbManager
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioPlaybackCaptureConfiguration
import android.media.AudioRecord
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.Process
import androidx.annotation.RequiresApi
import androidx.core.app.NotificationCompat
import org.json.JSONObject
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Explicit, audio-only projection. No screen frames, microphone source, saved
 * recordings, network traffic, playback focus or MediaSession are involved.
 */
@RequiresApi(29)
class AppRouterService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private val stopping = AtomicBoolean(false)
    private var projection: MediaProjection? = null
    @Volatile private var recorder: AudioRecord? = null
    private var worker: Thread? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var detachRegistered = false
    private var ownsRuntimeSession = false
    @Volatile private var phoneOutput: AppRouterPhoneOutput? = null
    private val projectionCallback = object : MediaProjection.Callback() {
        override fun onStop() {
            requestStop("Android ended audio-capture consent. Start again to grant new consent.", "capture_revoked")
        }
    }
    private val detachReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            @Suppress("DEPRECATION")
            val device = intent.getParcelableExtra<UsbDevice>(UsbManager.EXTRA_DEVICE)
            if (device?.deviceName == AppRouterRuntime.deviceName) {
                phoneOutput?.abandonRestoration()
                requestStop("USB DAC disconnected.", "usb_disconnected")
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            // A stale notification action must never clear a later local USB
            // session (or an app-router start still owned by the Activity).
            if (ownsRuntimeSession) requestStop(null)
            else if (!AppRouterRuntime.serviceStarted) stopSelf(startId)
            return START_NOT_STICKY
        }
        if (intent == null || intent.action != ACTION_START || worker != null) {
            if (worker == null) stopSelf()
            return START_NOT_STICKY
        }
        if (!AppRouterRuntime.ownsUsb || !AppRouterRuntime.serviceStarted) {
            stopSelf(startId)
            return START_NOT_STICKY
        }
        ownsRuntimeSession = true
        stopping.set(false)
        try {
            // Must precede getMediaProjection on current Android targets.
            startCaptureForeground()
            check(AppRouterRuntime.ownsUsb && !AppRouterRuntime.stopRequested) { "App Router start was cancelled." }
            check(checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
                "Audio-capture permission was not granted."
            }
            check(getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
                .getBoolean("flutter.app_router_enabled", false)) { "App Router is disabled." }
            @Suppress("DEPRECATION")
            val consent = intent.getParcelableExtra<Intent>(EXTRA_CONSENT)
                ?: error("Audio-capture consent is missing.")
            val uid = intent.getIntExtra(EXTRA_UID, -1)
            check(uid >= 0 && uid != applicationInfo.uid) { "Choose a different music app." }
            val manager = getSystemService(MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
            projection = manager.getMediaProjection(intent.getIntExtra(EXTRA_RESULT, 0), consent)
                ?: error("Android did not grant audio capture.")
            projection!!.registerCallback(projectionCallback, handler)
            val config = AudioPlaybackCaptureConfiguration.Builder(projection!!)
                .addMatchingUid(uid)
                .addMatchingUsage(AudioAttributes.USAGE_MEDIA)
                .build()
            val minimum = AudioRecord.getMinBufferSize(
                48000, AudioFormat.CHANNEL_IN_STEREO, AudioFormat.ENCODING_PCM_16BIT,
            )
            check(minimum > 0) { "48 kHz stereo capture is unavailable on this device." }
            recorder = AudioRecord.Builder()
                .setAudioFormat(AudioFormat.Builder()
                    .setSampleRate(48000)
                    .setChannelMask(AudioFormat.CHANNEL_IN_STEREO)
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .build())
                .setAudioPlaybackCaptureConfig(config)
                .setBufferSizeInBytes(maxOf(minimum * 4, 3840))
                .build()
            check(recorder!!.state == AudioRecord.STATE_INITIALIZED) { "Android could not initialize playback capture." }
            val filter = IntentFilter(UsbManager.ACTION_USB_DEVICE_DETACHED)
            if (Build.VERSION.SDK_INT >= 33) {
                registerReceiver(detachReceiver, filter, RECEIVER_NOT_EXPORTED)
            } else {
                registerReceiver(detachReceiver, filter)
            }
            detachRegistered = true
            wakeLock = (getSystemService(POWER_SERVICE) as PowerManager)
                .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "Flick:AppRouter")
                .apply { acquire() }
            worker = Thread({ capture() }, "flick-app-router").apply { start() }
        } catch (error: Exception) {
            requestStop(error.message ?: "Could not start App Router.", "startup_failed")
        }
        return START_NOT_STICKY
    }

    private fun capture() {
        try {
            Process.setThreadPriority(Process.THREAD_PRIORITY_AUDIO)
            if (!stopping.get()) {
                AppRouterNative.nativeStart()?.let { error(it) }
            }
            if (!stopping.get()) {
                // Apply only after native USB is ready, never while permission
                // or capture consent is pending. DAC volume remains separate.
                if (getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
                    .getBoolean("flutter.app_router_silence_phone_output", false)) {
                    phoneOutput = AppRouterPhoneOutput(this, handler) {
                        AppRouterRuntime.phoneOutputSilenced = it
                    }
                    phoneOutput!!.start()
                }
                val record = checkNotNull(recorder)
                check(record.sampleRate == 48000 && record.channelCount == 2 &&
                    record.audioFormat == AudioFormat.ENCODING_PCM_16BIT) {
                    "Android changed the requested capture format; routing refused."
                }
                record.startRecording()
                check(record.recordingState == AudioRecord.RECORDSTATE_RECORDING) { "Playback capture did not start." }
                AppRouterRuntime.diagnostics.captureStarted()
                AppRouterRuntime.phase = "capturing"
                val samples = ShortArray(960) // 10 ms, interleaved stereo.
                while (!stopping.get()) {
                    val count = record.read(samples, 0, samples.size, AudioRecord.READ_BLOCKING)
                    if (stopping.get()) break
                    check(count > 0 && count % 2 == 0) { "Android playback capture stopped ($count)." }
                    var nonSilent = 0L
                    for (index in 0 until count) {
                        if (samples[index] != 0.toShort()) nonSilent++
                    }
                    AppRouterRuntime.nonSilentSamples += nonSilent
                    AppRouterRuntime.capturedSamples += count
                    if (AppRouterNative.nativePushPcm(samples, count) != count) {
                        val status = JSONObject(AppRouterNative.nativeStatus())
                        error(status.optString("error").takeUnless { it == "null" || it.isEmpty() }
                            ?: "USB stream stopped or the capture buffer overflowed.")
                    }
                }
            }
        } catch (error: Exception) {
            if (!stopping.get()) {
                AppRouterRuntime.diagnostics.requestStop(
                    if (AppRouterRuntime.phase == "capturing") "stream_error" else "startup_failed",
                )
                AppRouterRuntime.error = error.message ?: "Audio routing failed."
            }
        } finally {
            stopping.set(true)
            AppRouterRuntime.phase = "stopping"
            releaseCaptureAndUsb()
        }
    }

    private fun requestStop(message: String?, reason: String = "user_stop") {
        if (!ownsRuntimeSession) return
        AppRouterRuntime.diagnostics.requestStop(reason)
        if (message != null) AppRouterRuntime.error = message
        AppRouterRuntime.stopRequested = true
        if (stopping.getAndSet(true)) return
        AppRouterRuntime.phase = "stopping"
        runCatching { recorder?.stop() } // Unblock a blocking read.
        if (worker == null) {
            worker = Thread({ releaseCaptureAndUsb() }, "flick-app-router-stop").apply { start() }
        }
    }

    private fun releaseCaptureAndUsb() {
        val record = recorder
        recorder = null
        runCatching { record?.stop() }
        runCatching { record?.release() }
        AppRouterRuntime.captureFinalDiagnostics()
        // Never release Kotlin's USB claim before native URBs have drained.
        while (!AppRouterNative.nativeStop()) Thread.sleep(25)
        runCatching {
            // A native-claimed DAC may not appear among Android audio outputs.
            // Check USB presence too, even if its detach callback arrived late.
            val usbManager = getSystemService(USB_SERVICE) as UsbManager
            if (!usbManager.deviceList.containsKey(AppRouterRuntime.deviceName)) {
                phoneOutput?.abandonRestoration()
            }
        }.onFailure {
            // If device identity cannot be checked, leaving Media at zero is
            // safer than restoring a stale level onto an unknown output.
            phoneOutput?.abandonRestoration()
        }
        runCatching { phoneOutput?.close() }.onFailure {
            if (AppRouterRuntime.error == null) {
                AppRouterRuntime.error = "Could not restore Android Media volume. Adjust it in Android Settings."
            }
        }
        phoneOutput = null
        handler.post { finishStop() }
    }

    private fun finishStop() {
        runCatching { projection?.unregisterCallback(projectionCallback) }
        runCatching { projection?.stop() }
        projection = null
        if (detachRegistered) runCatching { unregisterReceiver(detachReceiver) }
        detachRegistered = false
        wakeLock?.let { if (it.isHeld) it.release() }
        wakeLock = null
        MainActivity.releaseAppRouterDirectUsb()
        ownsRuntimeSession = false
        worker = null
        AppRouterRuntime.ownsUsb = false
        AppRouterRuntime.serviceStarted = false
        AppRouterRuntime.phoneOutputSilenced = false
        AppRouterRuntime.phase = if (AppRouterRuntime.error == null) "stopped" else "error"
        AppRouterRuntime.finishDiagnostics()
        stopForeground(STOP_FOREGROUND_REMOVE)
        // Stop requests have newer startIds than ACTION_START. Cleanup runs on
        // the main thread, and no new session can start before ownership clears.
        stopSelf()
    }

    private fun startCaptureForeground() {
        val manager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        manager.createNotificationChannel(NotificationChannel(
            CHANNEL, "App Router", NotificationManager.IMPORTANCE_LOW,
        ))
        val stop = PendingIntent.getService(this, 0,
            Intent(this, AppRouterService::class.java).setAction(ACTION_STOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val open = PendingIntent.getActivity(this, 0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        startForeground(4103, NotificationCompat.Builder(this, CHANNEL)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle("App Router · ${AppRouterRuntime.sourceLabel}")
            .setContentText("Android playback capture → USB · Source fidelity unverified")
            .setContentIntent(open)
            .setOngoing(true)
            .addAction(0, "Stop routing", stop)
            .build())
    }

    override fun onDestroy() {
        if (ownsRuntimeSession) requestStop(null, "service_destroyed")
        super.onDestroy()
    }

    companion object {
        const val ACTION_START = "com.mossapps.flick.APP_ROUTER_START"
        const val ACTION_STOP = "com.mossapps.flick.APP_ROUTER_STOP"
        const val EXTRA_CONSENT = "consent"
        const val EXTRA_RESULT = "resultCode"
        const val EXTRA_UID = "sourceUid"
        private const val CHANNEL = "flick_app_router"
    }
}
