package com.mossapps.flick

import android.media.AudioDeviceInfo
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AudioOutputRoutingTest {
    private val allBluetoothTypes = listOf(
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

    @Test
    fun everyBluetoothTypeOutranksTheBuiltinSpeaker() {
        for (type in allBluetoothTypes) {
            assertTrue("type $type", AudioOutputRouting.isBluetoothType(type))
            assertEquals("type $type", "bluetooth", AudioOutputRouting.routeType(type))
            assertTrue(
                "type $type",
                AudioOutputRouting.routePriority(type) <
                    AudioOutputRouting.routePriority(AudioDeviceInfo.TYPE_BUILTIN_SPEAKER),
            )
        }
    }

    @Test
    fun android17LeAudioTypesAreRecognizedAsBluetooth() {
        val android17Types = listOf(
            AudioDeviceInfo.TYPE_BLE_HEARING_AID,
            AudioDeviceInfo.TYPE_BLE_CENTRAL,
            AudioDeviceInfo.TYPE_BLE_CENTRAL_BROADCAST,
        )
        for (type in android17Types) {
            assertTrue(AudioOutputRouting.isBluetoothType(type))
            assertEquals("bluetooth", AudioOutputRouting.routeType(type))
        }
        assertFalse(AudioOutputRouting.isBluetoothType(AudioDeviceInfo.TYPE_BUILTIN_SPEAKER))
        assertFalse(AudioOutputRouting.isBluetoothType(AudioDeviceInfo.TYPE_WIRED_HEADPHONES))
    }

    @Test
    fun priorityAnchorLeavesBluetoothRoutingToAndroid() {
        for (type in allBluetoothTypes) {
            assertEquals(
                PriorityAnchorRouteMode.SYSTEM_DEFAULT,
                AudioOutputRouting.resolvePriorityAnchorRouteMode(
                    activeOutputType = type,
                    connectedOutputTypes = listOf(type, AudioDeviceInfo.TYPE_BUILTIN_SPEAKER),
                ),
            )
            assertEquals(
                PriorityAnchorRouteMode.SYSTEM_DEFAULT,
                AudioOutputRouting.resolvePriorityAnchorRouteMode(
                    activeOutputType = AudioDeviceInfo.TYPE_BUILTIN_SPEAKER,
                    connectedOutputTypes = listOf(type, AudioDeviceInfo.TYPE_BUILTIN_SPEAKER),
                ),
            )
        }
    }

    @Test
    fun priorityAnchorKeepsWiredPinningAheadOfBluetooth() {
        assertEquals(
            PriorityAnchorRouteMode.PIN_WIRED,
            AudioOutputRouting.resolvePriorityAnchorRouteMode(
                activeOutputType = AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,
                connectedOutputTypes = listOf(
                    AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,
                    AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
                    AudioDeviceInfo.TYPE_BUILTIN_SPEAKER,
                ),
            ),
        )
    }

    @Test
    fun priorityAnchorStillPinsSpeakerWhenNoExternalOutputExists() {
        assertEquals(
            PriorityAnchorRouteMode.PIN_SPEAKER,
            AudioOutputRouting.resolvePriorityAnchorRouteMode(
                activeOutputType = AudioDeviceInfo.TYPE_BUILTIN_SPEAKER,
                connectedOutputTypes = listOf(AudioDeviceInfo.TYPE_BUILTIN_SPEAKER),
            ),
        )
    }

    @Test
    fun priorityAnchorDoesNotPinTheEarpiece() {
        assertEquals(
            PriorityAnchorRouteMode.SYSTEM_DEFAULT,
            AudioOutputRouting.resolvePriorityAnchorRouteMode(
                activeOutputType = AudioDeviceInfo.TYPE_BUILTIN_EARPIECE,
                connectedOutputTypes = listOf(AudioDeviceInfo.TYPE_BUILTIN_EARPIECE),
            ),
        )
    }
}
