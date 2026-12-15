package com.mossapps.flick

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioFocusRequest
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioRouting
import android.media.AudioTrack
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import android.util.Log
import java.io.BufferedInputStream
import java.io.BufferedOutputStream
import java.io.DataInputStream
import java.io.EOFException
import java.net.NetworkInterface
import java.net.ProtocolException
import java.net.ServerSocket
import java.net.Socket
import java.net.SocketTimeoutException
import java.nio.charset.StandardCharsets
import java.security.SecureRandom
import java.util.Collections
import java.util.Locale
import kotlin.math.max

/**
 * Receives PCM from a TV-side relay over the local network and plays it through
 * a wired or USB output.
 *
 * This is deliberately fail-closed: the service only starts when a wired output
 * exists, stops when that output disappears, and stops if Android moves playback
 * to another output. Nothing is recorded and nothing leaves the LAN.
 */
class TvListeningService : Service() {
    companion object {
        const val ACTION_START = "com.mossapps.flick.action.TV_LISTENING_START"
        const val EXTRA_TOKEN = "token"

        private const val TAG = "FlickTvListening"
        private const val CHANNEL_ID = "flick_tv_listening"
        private const val NOTIFICATION_ID = 4104
        private const val SAMPLE_RATE = 48_000
        private const val CHANNEL_COUNT = 2
        private const val BYTES_PER_FRAME = TvListeningProtocol.BYTES_PER_FRAME
        private const val FRAME_BYTES = SAMPLE_RATE / 50 * BYTES_PER_FRAME
        private const val START_BUFFER_FRAMES = SAMPLE_RATE * 60 / 1_000
        private const val HANDSHAKE_TIMEOUT_MS = 10_000
        private const val STREAM_TIMEOUT_MS = 5_000
        private const val MAX_PAIRING_FAILURES = 20
        private const val ROUTE_CHECK_INTERVAL_MS = 250L
        private const val ROUTE_START_TIMEOUT_MS = 1_500L
        private const val AUDIO_POLL_MS = 5L
        private const val WAKE_LOCK_TAG = "Flick:TvListening"
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    // Share the runtime lock with status reads and start/stop requests.
    private val sessionLock = TvListeningRuntime
    @Volatile private var stopRequested = false
    private var server: ServerSocket? = null
    private var client: Socket? = null
    private var audioTrack: AudioTrack? = null
    private var audioManager: AudioManager? = null
    private var audioFocusRequest: AudioFocusRequest? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var preferredDevice: AudioDeviceInfo? = null
    private var ownsSession = false
    private var destroyed = false
    private var lastNotificationText: String? = null
    private var routeConfirmed = false
    private var pairingFailures = 0

    private val routingListener = AudioRouting.OnRoutingChangedListener { routing ->
        synchronized(sessionLock) {
            if (routing === audioTrack && routeConfirmed && !stopRequested) {
                checkRoute()
            }
        }
    }

    /**
     * Watches the actual route independently of the network. A stalled relay
     * must not delay the fail-closed check while Android may have rerouted the
     * AudioTrack to the speaker.
     */
    private val routeWatchdog = object : Runnable {
        override fun run() {
            synchronized(sessionLock) {
                if (!ownsSession || stopRequested) return
                if (routeConfirmed) checkRoute()
                if (!stopRequested) mainHandler.postDelayed(this, ROUTE_CHECK_INTERVAL_MS)
            }
        }
    }

    private val deviceCallback = object : AudioDeviceCallback() {
        override fun onAudioDevicesRemoved(
            removedDevices: Array<out AudioDeviceInfo>,
        ) {
            synchronized(sessionLock) {
                if (!ownsSession || stopRequested) return
                if (removedDevices.any { it.id == preferredDevice?.id } ||
                    TvListeningRuntime.findWiredOutput(this@TvListeningService) == null
                ) {
                    requestStop("Wired output disconnected.")
                }
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        audioManager?.registerAudioDeviceCallback(deviceCallback, mainHandler)
        val powerManager = getSystemService(Context.POWER_SERVICE) as? PowerManager
        wakeLock = powerManager
            ?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, WAKE_LOCK_TAG)
            ?.apply {
                setReferenceCounted(false)
                acquire()
            }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        synchronized(sessionLock) {
            if (ownsSession) return START_NOT_STICKY
            val token = intent?.getStringExtra(EXTRA_TOKEN)
            // Honor the foreground start even if Stop arrived before this callback.
            val starting = intent?.action == ACTION_START && token != null &&
                token == TvListeningRuntime.token && TvListeningRuntime.phase == "starting"
            val text = if (starting) "Waiting for TV relay" else "Stopping…"
            startForeground(NOTIFICATION_ID, buildNotification(text))
            lastNotificationText = text
            if (!starting) {
                if (token != null && token == TvListeningRuntime.token) TvListeningRuntime.reset()
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
                return START_NOT_STICKY
            }
            ownsSession = true
            TvListeningRuntime.service = this
            if (TvListeningRuntime.findWiredOutput(this) == null) {
                requestStop("Wired output disconnected.")
                finishStop()
                return START_NOT_STICKY
            }
            mainHandler.postDelayed(routeWatchdog, ROUTE_CHECK_INTERVAL_MS)
            Thread({ runReceiver(checkNotNull(token)) }, "FlickTvListening").start()
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        destroyed = true
        // Keep the reservation until the worker releases its track and focus.
        if (ownsSession) requestStop()
        audioManager?.unregisterAudioDeviceCallback(deviceCallback)
        releaseWakeLock()
        super.onDestroy()
    }

    private fun runReceiver(token: String) {
        try {
            ServerSocket(0).use { socket ->
                synchronized(sessionLock) {
                    if (stopRequested) return
                    server = socket
                    TvListeningRuntime.port = socket.localPort
                    TvListeningRuntime.phase = "waiting"
                }
                while (!stopRequested) {
                    socket.accept().use connection@{ accepted ->
                        if (!TvListeningProtocol.isLocalPeer(accepted.inetAddress)) return@connection
                        synchronized(sessionLock) {
                            if (stopRequested) return
                            client = accepted
                        }
                        try {
                            handleConnection(accepted, token)
                        } catch (error: ProtocolException) {
                            requestStop(error.message ?: "Invalid audio frame.")
                        } catch (_: SocketTimeoutException) {
                            // Keep the pairing code so the relay can reconnect.
                        } catch (error: Exception) {
                            if (!stopRequested) Log.w(TAG, "Relay connection ended", error)
                        } finally {
                            closeConnection()
                        }
                    }
                }
            }
        } catch (error: Exception) {
            requestStop("TV receiver error: ${error.message ?: "unknown"}")
        } finally {
            mainHandler.post { finishStop() }
        }
    }

    private fun handleConnection(socket: Socket, token: String) {
        runCatching { socket.tcpNoDelay = true }
        socket.soTimeout = HANDSHAKE_TIMEOUT_MS
        val input = DataInputStream(BufferedInputStream(socket.getInputStream()))
        val output = BufferedOutputStream(socket.getOutputStream())
        val handshake = TvListeningProtocol.readHandshake(input)
        if (handshake == null) return // A peer disconnected before sending a line.
        if (TvListeningProtocol.parseHandshake(handshake) != token) {
            pairingFailures += 1
            try {
                output.write("ERR pairing\n".toByteArray(StandardCharsets.US_ASCII))
                output.flush()
            } finally {
                if (pairingFailures >= MAX_PAIRING_FAILURES) requestStop("Too many pairing attempts.")
            }
            return
        }
        socket.soTimeout = STREAM_TIMEOUT_MS

        val track = synchronized(sessionLock) {
            if (stopRequested) return
            val device = TvListeningRuntime.findWiredOutput(this) ?: run {
                requestStop("Wired output disconnected.")
                return
            }
            val opened = buildAudioTrack(device) ?: run {
                requestStop("Could not open the wired audio output.")
                return
            }
            audioTrack = opened
            preferredDevice = device
            opened.addOnRoutingChangedListener(routingListener, mainHandler)
            opened
        }
        if (!requestAudioFocus()) {
            requestStop("Audio focus is unavailable.")
            return
        }
        val response =
            "OK FLICKTV ${TvListeningProtocol.VERSION} " +
                "$SAMPLE_RATE $CHANNEL_COUNT 16\n"
        output.write(response.toByteArray(StandardCharsets.US_ASCII))
        output.flush()

        synchronized(sessionLock) {
            if (stopRequested) return
            TvListeningRuntime.phase = "receiving"
            TvListeningRuntime.peer = socket.inetAddress.hostAddress
            TvListeningRuntime.frames = 0L
            TvListeningRuntime.underruns = 0
            TvListeningRuntime.bufferMs = 0
            TvListeningRuntime.connectedAtMs = SystemClock.elapsedRealtime()
            TvListeningRuntime.error = null
            updateNotification("Receiving TV audio")
        }

        val payload = ByteArray(TvListeningProtocol.MAX_PAYLOAD)
        val threshold = startThresholdFrames(track)
        var writtenFrames = 0L
        var lastStatsMs = SystemClock.elapsedRealtime()

        while (!stopRequested) {
            val length = try {
                TvListeningProtocol.readPayload(input, payload)
            } catch (_: EOFException) {
                // A truncated frame is not a clean end of stream.
                return
            } ?: break
            if (writtenFrames == 0L && !startTrack(track, threshold)) return
            if (!writeFully(track, payload, length)) return
            writtenFrames += length / BYTES_PER_FRAME
            val now = SystemClock.elapsedRealtime()
            synchronized(sessionLock) {
                if (stopRequested) return
                TvListeningRuntime.frames += 1
                if (now - lastStatsMs >= ROUTE_CHECK_INTERVAL_MS) {
                    lastStatsMs = now
                    TvListeningRuntime.underruns = track.underrunCount
                    TvListeningRuntime.bufferMs =
                        (queuedFrames(track, threshold + writtenFrames) * 1_000 / SAMPLE_RATE).toInt()
                }
            }
        }
        if (writtenFrames > 0 && !stopRequested) drainTrack(track, threshold, writtenFrames)
    }

    private fun buildAudioTrack(device: AudioDeviceInfo): AudioTrack? {
        if (!TvListeningProtocol.isWiredOutputType(device.type)) return null
        val minBuffer = AudioTrack.getMinBufferSize(
            SAMPLE_RATE,
            AudioFormat.CHANNEL_OUT_STEREO,
            AudioFormat.ENCODING_PCM_16BIT,
        )
        if (minBuffer <= 0) return null
        val bufferSize = max(minBuffer * 4, FRAME_BYTES * 8)
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_MOVIE)
            .build()
        val format = AudioFormat.Builder()
            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
            .setSampleRate(SAMPLE_RATE)
            .setChannelMask(AudioFormat.CHANNEL_OUT_STEREO)
            .build()
        val track = try {
            AudioTrack.Builder()
                .setAudioAttributes(attributes)
                .setAudioFormat(format)
                .setBufferSizeInBytes(bufferSize)
                .setTransferMode(AudioTrack.MODE_STREAM)
                .build()
        } catch (error: Exception) {
            Log.w(TAG, "Could not build AudioTrack", error)
            return null
        }
        try {
            if (track.state == AudioTrack.STATE_INITIALIZED &&
                track.setPreferredDevice(device) &&
                track.setVolume(0f) == AudioTrack.SUCCESS
            ) {
                if (Build.VERSION.SDK_INT >= 31) {
                    track.setStartThresholdInFrames(minOf(START_BUFFER_FRAMES, track.bufferSizeInFrames))
                }
                return track
            }
        } catch (error: Exception) {
            Log.w(TAG, "Could not configure AudioTrack", error)
        }
        track.release()
        return null
    }

    private fun startThresholdFrames(track: AudioTrack): Int =
        if (Build.VERSION.SDK_INT >= 31) track.startThresholdInFrames else track.bufferSizeInFrames

    private fun startTrack(track: AudioTrack, threshold: Int): Boolean {
        // Android only reports the actual route for an active track. Prime it
        // with silence so the mixer can start without any TV audio queued.
        val silence = ByteArray(threshold * BYTES_PER_FRAME)
        if (!writeFully(track, silence, silence.size)) return false
        synchronized(sessionLock) {
            if (stopRequested) return false
            try {
                track.play()
            } catch (error: IllegalStateException) {
                Log.w(TAG, "Could not start AudioTrack", error)
                requestStop("Could not start wired playback.")
                return false
            }
        }
        val deadline = SystemClock.elapsedRealtime() + ROUTE_START_TIMEOUT_MS
        while (SystemClock.elapsedRealtime() < deadline) {
            synchronized(sessionLock) {
                if (stopRequested) return false
                val routed = routedDevices(track)
                if (isSelectedRoute(routed)) {
                    if (track.setVolume(1f) != AudioTrack.SUCCESS) {
                        requestStop("Could not start wired playback.")
                        return false
                    }
                    routeConfirmed = true
                    TvListeningRuntime.routeName = TvListeningRuntime.deviceLabel(routed.first())
                    return true
                }
            }
            Thread.sleep(AUDIO_POLL_MS)
        }
        requestStop("Could not verify the wired audio route.")
        return false
    }

    private fun routedDevices(track: AudioTrack): List<AudioDeviceInfo> =
        runCatching {
            if (Build.VERSION.SDK_INT >= 36) track.routedDevices
            else listOfNotNull(track.routedDevice)
        }.getOrDefault(emptyList())

    private fun isSelectedRoute(devices: List<AudioDeviceInfo>): Boolean =
        devices.isNotEmpty() && devices.all { it.id == preferredDevice?.id }

    private fun checkRoute() {
        val track = audioTrack ?: return
        val devices = routedDevices(track)
        if (devices.isEmpty()) {
            requestStop("Audio route is unavailable.")
        } else if (!isSelectedRoute(devices)) {
            requestStop("Audio moved away from the wired output.")
        }
    }

    private fun queuedFrames(track: AudioTrack, writtenFrames: Long): Long =
        // The playback head is an unsigned 32-bit frame counter that wraps.
        (writtenFrames - Integer.toUnsignedLong(track.playbackHeadPosition)) and 0xffff_ffffL

    private fun drainTrack(track: AudioTrack, threshold: Int, writtenFrames: Long) {
        val paddingFrames = (threshold - writtenFrames).coerceAtLeast(0L).toInt()
        if (paddingFrames > 0) {
            // Short clips may never reach Android's start threshold without padding.
            val padding = ByteArray(paddingFrames * BYTES_PER_FRAME)
            if (!writeFully(track, padding, padding.size)) return
        }
        val deadline = SystemClock.elapsedRealtime() + STREAM_TIMEOUT_MS
        while (!stopRequested && SystemClock.elapsedRealtime() < deadline) {
            val queued = queuedFrames(track, threshold + writtenFrames)
            // The head may have already reached the silence after the clip.
            if (queued == 0L || queued > track.bufferSizeInFrames) return
            Thread.sleep(AUDIO_POLL_MS)
        }
    }

    private fun writeFully(
        track: AudioTrack,
        buffer: ByteArray,
        length: Int,
    ): Boolean {
        var written = 0
        var lastProgress = SystemClock.elapsedRealtime()
        while (written < length && !stopRequested) {
            val count = track.write(
                buffer,
                written,
                length - written,
                AudioTrack.WRITE_NON_BLOCKING,
            )
            if (count < 0) {
                requestStop("The audio output rejected PCM.")
                return false
            }
            if (count > 0) {
                written += count
                lastProgress = SystemClock.elapsedRealtime()
            } else if (SystemClock.elapsedRealtime() - lastProgress >= STREAM_TIMEOUT_MS) {
                requestStop("The audio output stopped consuming PCM.")
                return false
            } else {
                Thread.sleep(AUDIO_POLL_MS)
            }
        }
        return !stopRequested
    }

    private fun requestAudioFocus(): Boolean {
        val manager = audioManager ?: return false
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_MOVIE)
            .build()
        lateinit var request: AudioFocusRequest
        val listener = AudioManager.OnAudioFocusChangeListener { change ->
            synchronized(sessionLock) {
                if (audioFocusRequest === request &&
                    (change == AudioManager.AUDIOFOCUS_LOSS ||
                        change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT)
                ) {
                    requestStop("Audio focus lost.")
                }
            }
        }
        request = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
            .setAudioAttributes(attributes)
            .setAcceptsDelayedFocusGain(false)
            .setOnAudioFocusChangeListener(listener, mainHandler)
            .build()
        synchronized(sessionLock) {
            if (stopRequested) return false
            audioFocusRequest = request
        }
        return manager.requestAudioFocus(request) ==
            AudioManager.AUDIOFOCUS_REQUEST_GRANTED
    }

    private fun closeConnection() {
        synchronized(sessionLock) {
            val track = audioTrack
            audioTrack = null
            preferredDevice = null
            routeConfirmed = false
            if (track != null) {
                runCatching { track.removeOnRoutingChangedListener(routingListener) }
                runCatching { track.setVolume(0f) }
                runCatching { track.pause() }
                runCatching { track.flush() }
                runCatching { track.release() }
            }
            audioFocusRequest?.let { request ->
                audioFocusRequest = null
                runCatching { audioManager?.abandonAudioFocusRequest(request) }
            }
            client = null
            if (!stopRequested && TvListeningRuntime.phase == "receiving") {
                TvListeningRuntime.phase = "waiting"
                TvListeningRuntime.peer = null
                TvListeningRuntime.routeName = null
                TvListeningRuntime.connectedAtMs = 0L
                TvListeningRuntime.bufferMs = 0
                TvListeningRuntime.error = "Relay disconnected. Waiting…"
                updateNotification("Waiting for TV relay")
            }
        }
    }

    internal fun requestStop(error: String? = null) {
        synchronized(sessionLock) {
            if (stopRequested) return
            stopRequested = true
            mainHandler.removeCallbacks(routeWatchdog)
            TvListeningRuntime.phase = if (error == null) "stopping" else "error"
            TvListeningRuntime.error = error
            runCatching { audioTrack?.setVolume(0f) }
            runCatching { server?.close() }
            runCatching { client?.close() }
        }
    }

    private fun finishStop() {
        synchronized(sessionLock) {
            ownsSession = false
            TvListeningRuntime.service = null
            val error = TvListeningRuntime.error.takeIf { TvListeningRuntime.phase == "error" }
            TvListeningRuntime.reset(error)
            if (!destroyed) {
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
            }
            releaseWakeLock()
        }
    }

    private fun releaseWakeLock() {
        val lock = wakeLock
        wakeLock = null
        if (lock != null && lock.isHeld) {
            runCatching { lock.release() }
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager =
            getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                ?: return
        val channel = NotificationChannel(
            CHANNEL_ID,
            "TV Listening",
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description =
                "Receives TV audio over the local network and plays it through a wired output."
            setShowBadge(false)
        }
        manager.createNotificationChannel(channel)
    }

    private fun buildNotification(text: String): Notification {
        val pendingIntent = PendingIntent.getActivity(
            this,
            NOTIFICATION_ID,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return Notification.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_media_play)
            .setContentTitle("Flick TV Listening")
            .setContentText(text)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .build()
    }

    private fun updateNotification(text: String) {
        if (lastNotificationText == text) return
        lastNotificationText = text
        val manager =
            getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                ?: return
        manager.notify(NOTIFICATION_ID, buildNotification(text))
    }

}

/** Process-wide status shared with the Flutter engine. */
internal object TvListeningRuntime {
    // Access under this object's monitor; the activity also reads active on the main thread.
    var phase: String = "stopped"
    var active: Boolean = false
        private set
    var service: TvListeningService? = null
    var port: Int = 0
    var token: String? = null
    var peer: String? = null
    var routeName: String? = null
    var frames: Long = 0L
    var underruns: Int = 0
    var bufferMs: Int = 0
    var connectedAtMs: Long = 0L
    var error: String? = null

    fun status(context: Context): Map<String, Any?> = synchronized(this) {
        val now = SystemClock.elapsedRealtime()
        mapOf(
            "supported" to true,
            "phase" to phase,
            "active" to active,
            "port" to port,
            "token" to if (active) token else null,
            "addresses" to localAddresses(),
            "peer" to peer,
            "routeName" to routeName,
            "wiredOutputName" to wiredOutputName(context),
            "frames" to frames,
            "underruns" to underruns,
            "bufferMs" to bufferMs,
            "connectedSeconds" to if (active && connectedAtMs > 0L) {
                ((now - connectedAtMs) / 1_000L).toInt()
            } else {
                0
            },
            "error" to error,
        )
    }

    fun start(context: Context): Map<String, Any?> {
        synchronized(this) {
            if (active) return status(context)
            check(!AppRouterRuntime.ownsUsb) { "Stop App Router before starting TV Listening." }
            findWiredOutput(context)
                ?: throw IllegalStateException(
                    "Connect wired earphones or a USB DAC first.",
                )
            reset()
            active = true
            phase = "starting"
            token = String.format(
                Locale.US,
                "%08d",
                SecureRandom().nextInt(100_000_000),
            )
            val intent = Intent(context, TvListeningService::class.java)
                .setAction(TvListeningService.ACTION_START)
                .putExtra(TvListeningService.EXTRA_TOKEN, token)
            try {
                context.startForegroundService(intent)
            } catch (error: Exception) {
                reset("Could not start TV Listening.")
                throw error
            }
            return status(context)
        }
    }

    fun stop(context: Context): Map<String, Any?> {
        synchronized(this) {
            if (active) {
                val receiver = service
                if (receiver != null) receiver.requestStop()
                else phase = "stopping" // The foreground start is still queued.
            }
            return status(context)
        }
    }

    fun reset(failure: String? = null) {
        synchronized(this) {
            phase = if (failure == null) "stopped" else "error"
            active = false
            port = 0
            token = null
            peer = null
            routeName = null
            frames = 0L
            underruns = 0
            bufferMs = 0
            connectedAtMs = 0L
            error = failure
        }
    }

    fun findWiredOutput(context: Context): AudioDeviceInfo? {
        val manager =
            context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
                ?: return null
        return manager.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
            .asSequence()
            .filter { TvListeningProtocol.isWiredOutputType(it.type) }
            .sortedWith(
                compareBy<AudioDeviceInfo>(
                    { wiredPriority(it.type) },
                    { it.id },
                ),
            )
            .firstOrNull()
    }

    fun wiredOutputName(context: Context): String? =
        findWiredOutput(context)?.let(::deviceLabel)

    fun deviceLabel(device: AudioDeviceInfo): String {
        val name = device.productName?.toString()?.trim().orEmpty()
        if (name.isNotEmpty()) return name
        return when (device.type) {
            AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
            AudioDeviceInfo.TYPE_WIRED_HEADSET -> "Wired headphones"
            AudioDeviceInfo.TYPE_USB_DEVICE,
            AudioDeviceInfo.TYPE_USB_HEADSET -> "USB audio"
            AudioDeviceInfo.TYPE_LINE_ANALOG,
            AudioDeviceInfo.TYPE_AUX_LINE -> "Line output"
            else -> "Audio output"
        }
    }

    private fun wiredPriority(type: Int): Int = when (type) {
        AudioDeviceInfo.TYPE_USB_DEVICE,
        AudioDeviceInfo.TYPE_USB_HEADSET -> 0
        AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
        AudioDeviceInfo.TYPE_WIRED_HEADSET -> 1
        AudioDeviceInfo.TYPE_LINE_ANALOG,
        AudioDeviceInfo.TYPE_AUX_LINE -> 2
        else -> 3
    }

    private fun localAddresses(): List<String> {
        val interfaces = runCatching {
            Collections.list(NetworkInterface.getNetworkInterfaces())
        }.getOrNull() ?: return emptyList()
        return interfaces
            .sortedBy { interfacePriority(it.name) }
            .filter { runCatching { it.isUp && !it.isLoopback }.getOrDefault(false) }
            .flatMap { network ->
                // Prefer IPv4 on the same interface without putting cellular
                // IPv4 ahead of a usable Wi-Fi or Ethernet IPv6 address.
                Collections.list(network.inetAddresses).sortedBy { it.address.size }
            }
            .filter { TvListeningProtocol.isLocalPeer(it) && !it.isLoopbackAddress && !it.isLinkLocalAddress }
            .mapNotNull { it.hostAddress }
            .distinct()
    }

    private fun interfacePriority(name: String): Int {
        val lower = name.lowercase(Locale.US)
        return when {
            lower.startsWith("wlan") -> 0
            lower.startsWith("eth") -> 1
            lower.startsWith("ap") -> 2
            lower.startsWith("tun") || lower.startsWith("ppp") -> 4
            else -> 3
        }
    }
}
