package com.mossapps.flick

import android.content.Context
import android.database.ContentObserver
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Handler
import android.provider.Settings

/** Optional Android Media-volume override. Never calls the USB volume API. */
internal class AppRouterPhoneOutput(
    context: Context,
    private val handler: Handler,
    private val onSilencedChanged: (Boolean) -> Unit,
) {
    private val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val resolver = context.contentResolver
    private val volume = AppRouterVolumeOverride(
        readVolume = { audioManager.getStreamVolume(AudioManager.STREAM_MUSIC) },
        writeVolume = { audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, it, 0) },
        readRoute = {
            // Device-local volume must not be restored onto a changed output.
            // Conservatively abandon restoration on any output-topology change.
            audioManager.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
                .filter { it.type != AudioDeviceInfo.TYPE_REMOTE_SUBMIX }
                .map { "${it.id}:${it.type}" }.sorted().joinToString(",")
        },
        isMuted = { audioManager.isStreamMute(AudioManager.STREAM_MUSIC) },
        canChangeVolume = { !audioManager.isVolumeFixed },
    )
    private var observing = false
    private var deviceCallbackRegistered = false
    @Volatile private var closed = false
    private val observer = object : ContentObserver(handler) {
        override fun onChange(selfChange: Boolean) {
            if (closed) return
            volume.observeVolume(audioManager.getStreamVolume(AudioManager.STREAM_MUSIC))
            publishSilenced()
        }
    }
    private val deviceCallback = object : AudioDeviceCallback() {
        override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>) = routeChanged()
        override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>) = routeChanged()
    }

    fun start() {
        resolver.registerContentObserver(Settings.System.CONTENT_URI, true, observer)
        observing = true
        audioManager.registerAudioDeviceCallback(deviceCallback, handler)
        deviceCallbackRegistered = true
        volume.begin()
        publishSilenced()
    }

    private fun routeChanged() {
        if (closed) return
        volume.observeRoute()
        publishSilenced()
    }

    private fun publishSilenced() {
        if (!closed) {
            onSilencedChanged(
                audioManager.getStreamVolume(AudioManager.STREAM_MUSIC) == 0 ||
                    audioManager.isStreamMute(AudioManager.STREAM_MUSIC),
            )
        }
    }

    fun abandonRestoration() = volume.abandonRestoration()

    fun close() {
        closed = true
        if (observing) runCatching { resolver.unregisterContentObserver(observer) }
        observing = false
        if (deviceCallbackRegistered) runCatching { audioManager.unregisterAudioDeviceCallback(deviceCallback) }
        deviceCallbackRegistered = false
        try {
            volume.finish()
        } finally {
            onSilencedChanged(false)
        }
    }
}
