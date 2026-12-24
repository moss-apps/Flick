package com.mossapps.flick

import android.media.AudioAttributes
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build

internal enum class PriorityAnchorRouteMode {
    PIN_WIRED,
    SYSTEM_DEFAULT,
    PIN_SPEAKER,
}

/**
 * Shared audio-output classification and route selection.
 *
 * Android 17 adds new LE Audio device types. Treating an unknown type as a
 * lower-priority output lets the built-in speaker win over a connected
 * Bluetooth device, so every Bluetooth type Android can report must be
 * classified explicitly here.
 */
internal object AudioOutputRouting {
    // Lazy so pure route-classification helpers stay usable in JVM unit tests
    // where Android framework builders are not mocked.
    val mediaAttributes: AudioAttributes by lazy {
        AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
            .build()
    }

    private val wiredAnchorTypes = setOf(
        AudioDeviceInfo.TYPE_WIRED_HEADSET,
        AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
        AudioDeviceInfo.TYPE_LINE_ANALOG,
        AudioDeviceInfo.TYPE_LINE_DIGITAL,
        AudioDeviceInfo.TYPE_AUX_LINE,
    )

    private val bluetoothTypes = setOf(
        AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,
        AudioDeviceInfo.TYPE_BLUETOOTH_SCO,
        AudioDeviceInfo.TYPE_HEARING_AID,
        AudioDeviceInfo.TYPE_BLE_HEADSET,
        AudioDeviceInfo.TYPE_BLE_SPEAKER,
        AudioDeviceInfo.TYPE_BLE_BROADCAST,
        AudioDeviceInfo.TYPE_BLE_HEARING_AID,
        AudioDeviceInfo.TYPE_BLE_CENTRAL,
        AudioDeviceInfo.TYPE_BLE_CENTRAL_BROADCAST,
    )

    fun isBluetoothType(type: Int): Boolean = type in bluetoothTypes

    fun isWiredAnchorType(type: Int): Boolean = type in wiredAnchorTypes

    fun isSpeakerType(type: Int): Boolean {
        return type == AudioDeviceInfo.TYPE_BUILTIN_SPEAKER ||
            type == AudioDeviceInfo.TYPE_BUILTIN_SPEAKER_SAFE
    }

    fun routePriority(type: Int): Int {
        return when (type) {
            AudioDeviceInfo.TYPE_USB_DEVICE,
            AudioDeviceInfo.TYPE_USB_HEADSET,
            AudioDeviceInfo.TYPE_DOCK,
            AudioDeviceInfo.TYPE_DOCK_ANALOG -> 0
            AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
            AudioDeviceInfo.TYPE_WIRED_HEADSET,
            AudioDeviceInfo.TYPE_LINE_ANALOG,
            AudioDeviceInfo.TYPE_LINE_DIGITAL,
            AudioDeviceInfo.TYPE_HDMI,
            AudioDeviceInfo.TYPE_HDMI_ARC,
            AudioDeviceInfo.TYPE_HDMI_EARC,
            AudioDeviceInfo.TYPE_AUX_LINE,
            AudioDeviceInfo.TYPE_BUS -> 1
            in bluetoothTypes -> 2
            AudioDeviceInfo.TYPE_BUILTIN_EARPIECE,
            AudioDeviceInfo.TYPE_BUILTIN_SPEAKER,
            AudioDeviceInfo.TYPE_BUILTIN_SPEAKER_SAFE -> 3
            AudioDeviceInfo.TYPE_REMOTE_SUBMIX -> 4
            else -> 4
        }
    }

    fun routeType(type: Int): String {
        return when (type) {
            AudioDeviceInfo.TYPE_USB_DEVICE,
            AudioDeviceInfo.TYPE_USB_HEADSET -> "usb"
            AudioDeviceInfo.TYPE_DOCK,
            AudioDeviceInfo.TYPE_DOCK_ANALOG -> "dock"
            AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
            AudioDeviceInfo.TYPE_WIRED_HEADSET,
            AudioDeviceInfo.TYPE_LINE_ANALOG,
            AudioDeviceInfo.TYPE_LINE_DIGITAL,
            AudioDeviceInfo.TYPE_HDMI,
            AudioDeviceInfo.TYPE_HDMI_ARC,
            AudioDeviceInfo.TYPE_HDMI_EARC,
            AudioDeviceInfo.TYPE_AUX_LINE,
            AudioDeviceInfo.TYPE_BUS -> "wired"
            in bluetoothTypes -> "bluetooth"
            AudioDeviceInfo.TYPE_BUILTIN_EARPIECE,
            AudioDeviceInfo.TYPE_BUILTIN_SPEAKER,
            AudioDeviceInfo.TYPE_BUILTIN_SPEAKER_SAFE,
            AudioDeviceInfo.TYPE_REMOTE_SUBMIX -> "internal"
            else -> "unknown"
        }
    }

    /**
     * Returns the devices Android's audio policy would use for media playback,
     * in policy order. Available on Android 13+; callers must handle an empty
     * list on older releases.
     */
    fun activeMediaOutputDevices(audioManager: AudioManager): List<AudioDeviceInfo> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return emptyList()
        return try {
            audioManager.getAudioDevicesForAttributes(mediaAttributes)
                .filter { device -> device.type != AudioDeviceInfo.TYPE_REMOTE_SUBMIX }
        } catch (_: Exception) {
            emptyList()
        }
    }

    fun bestOutputDevice(audioManager: AudioManager?): AudioDeviceInfo? {
        if (audioManager == null) return null
        val active = activeMediaOutputDevices(audioManager)
        if (active.isNotEmpty()) return active.first()

        return try {
            audioManager.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
                .filter { device -> device.type != AudioDeviceInfo.TYPE_REMOTE_SUBMIX }
                .minByOrNull { device -> routePriority(device.type) }
        } catch (_: Exception) {
            null
        }
    }

    /**
     * The priority anchor must never pin a media track to the built-in speaker
     * while Bluetooth is connected: a pinned media track can become Android's
     * active media route and keep subsequent streams on the speaker. When
     * Bluetooth is present (and no wired output takes precedence), leave the
     * anchor unpinned so Android routes it through the same media route as the
     * music engine.
     */
    fun resolvePriorityAnchorRouteMode(
        activeOutputType: Int?,
        connectedOutputTypes: List<Int>,
    ): PriorityAnchorRouteMode {
        if (connectedOutputTypes.any(::isWiredAnchorType) ||
            activeOutputType?.let(::isWiredAnchorType) == true
        ) {
            return PriorityAnchorRouteMode.PIN_WIRED
        }
        if (connectedOutputTypes.any(::isBluetoothType) ||
            activeOutputType?.let(::isBluetoothType) == true
        ) {
            return PriorityAnchorRouteMode.SYSTEM_DEFAULT
        }
        val hasSpeaker = connectedOutputTypes.any(::isSpeakerType) ||
            activeOutputType?.let(::isSpeakerType) == true
        return if (hasSpeaker) {
            PriorityAnchorRouteMode.PIN_SPEAKER
        } else {
            PriorityAnchorRouteMode.SYSTEM_DEFAULT
        }
    }
}
