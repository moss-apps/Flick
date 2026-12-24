package com.mossapps.flick

import android.content.Context
import android.media.AudioDeviceInfo
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.util.Log

class PriorityAnchorService(private val context: Context) {

    private var anchorTrack: AudioTrack? = null
    private var anchorThread: Thread? = null
    private var running = false

    companion object {
        private const val TAG = "PriorityAnchor"
        private const val ANCHOR_SAMPLE_RATE = 48000
        private const val ANCHOR_CHANNELS = AudioFormat.CHANNEL_OUT_STEREO
        private const val ANCHOR_FORMAT = AudioFormat.ENCODING_PCM_16BIT
    }

    fun start() {
        if (anchorTrack != null) {
            Log.d(TAG, "Anchor already active")
            return
        }

        val bufferSize = AudioTrack.getMinBufferSize(
            ANCHOR_SAMPLE_RATE, ANCHOR_CHANNELS, ANCHOR_FORMAT
        )
        if (bufferSize <= 0) {
            Log.e(TAG, "Invalid buffer size: $bufferSize")
            return
        }

        try {
            anchorTrack = AudioTrack.Builder()
                .setAudioAttributes(AudioOutputRouting.mediaAttributes)
                .setAudioFormat(
                    AudioFormat.Builder()
                        .setSampleRate(ANCHOR_SAMPLE_RATE)
                        .setEncoding(ANCHOR_FORMAT)
                        .setChannelMask(ANCHOR_CHANNELS)
                        .build()
                )
                .setBufferSizeInBytes(bufferSize)
                .setTransferMode(AudioTrack.MODE_STREAM)
                .build()
        } catch (e: Exception) {
            Log.e(TAG, "Failed to create AudioTrack: ${e.message}")
            anchorTrack = null
            return
        }

        val track = anchorTrack ?: return

        applyAnchorTarget(track, "start")

        running = true

        try {
            track.play()
        } catch (e: Exception) {
            Log.e(TAG, "Failed to play anchor track: ${e.message}")
            track.release()
            anchorTrack = null
            running = false
            return
        }

        val bufferDurationMs = bufferDurationMs(bufferSize)
        val silence = ByteArray(bufferSize)

        anchorThread = Thread({
            while (running) {
                val written = track.write(silence, 0, silence.size)
                if (written < 0) {
                    Log.e(TAG, "Anchor write failed: $written")
                    break
                }
                try {
                    Thread.sleep(bufferDurationMs - 5)
                } catch (_: InterruptedException) {
                    break
                }
            }
        }, "PriorityAnchor").apply {
            priority = Thread.NORM_PRIORITY
            start()
        }

        Log.d(TAG, "Priority anchor started")
    }

    /// Re-resolve the anchor pin after a route change (headphone plug/unplug,
    /// Bluetooth connect/disconnect) so the anchor keeps following the music
    /// route on the live track instead of remaining pinned to a stale device.
    fun updateRouteDevice() {
        val track = anchorTrack ?: return
        if (!running) return
        applyAnchorTarget(track, "route change")
    }

    fun stop() {
        if (anchorTrack == null) {
            return
        }
        running = false
        anchorThread?.interrupt()
        anchorThread = null
        try {
            anchorTrack?.stop()
            anchorTrack?.release()
        } catch (_: Exception) {
        }
        anchorTrack = null
        Log.d(TAG, "Priority anchor stopped")
    }

    private fun bufferDurationMs(bufferSizeBytes: Int): Long {
        val frames = bufferSizeBytes / 4
        return (frames * 1000L + ANCHOR_SAMPLE_RATE / 2) / ANCHOR_SAMPLE_RATE
    }

    @Suppress("DEPRECATION")
    private fun applyAnchorTarget(track: AudioTrack, reason: String) {
        val manager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val activeDevices = AudioOutputRouting.activeMediaOutputDevices(manager)
        val activeDevice = activeDevices.firstOrNull()
        val outputs = try {
            manager.getDevices(AudioManager.GET_DEVICES_OUTPUTS).toList()
        } catch (_: Exception) {
            emptyList()
        }
        val mode = AudioOutputRouting.resolvePriorityAnchorRouteMode(
            activeOutputType = activeDevice?.type,
            connectedOutputTypes = outputs.map { device -> device.type },
        )
        val targetDevice = when (mode) {
            PriorityAnchorRouteMode.PIN_WIRED ->
                activeDevice?.takeIf { device ->
                    AudioOutputRouting.isWiredAnchorType(device.type)
                } ?: outputs
                    .filter { device -> AudioOutputRouting.isWiredAnchorType(device.type) }
                    .minByOrNull { device -> AudioOutputRouting.routePriority(device.type) }
            PriorityAnchorRouteMode.PIN_SPEAKER ->
                activeDevice?.takeIf { device ->
                    AudioOutputRouting.isSpeakerType(device.type)
                } ?: outputs.firstOrNull { device ->
                    AudioOutputRouting.isSpeakerType(device.type)
                }
            PriorityAnchorRouteMode.SYSTEM_DEFAULT -> null
        }

        val accepted = try {
            track.setPreferredDevice(targetDevice)
        } catch (e: Exception) {
            Log.w(TAG, "Failed to update anchor route ($reason): ${e.message}")
            false
        }
        if (targetDevice != null) {
            Log.d(
                TAG,
                if (accepted) {
                    "Routed anchor to ${targetDevice.productName} ($reason)"
                } else {
                    "Failed to pin anchor to ${targetDevice.productName} ($reason)"
                },
            )
        } else {
            Log.d(TAG, "Anchor follows the system media route ($reason)")
        }
    }
}
