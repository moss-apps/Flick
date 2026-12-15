package com.mossapps.flick

import android.media.AudioDeviceInfo
import java.io.ByteArrayInputStream
import java.io.DataInputStream
import java.io.EOFException
import java.net.InetAddress
import java.net.ProtocolException
import java.nio.ByteBuffer
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class TvListeningProtocolTest {
    @Test
    fun parsesOnlyTheDocumentedHandshake() {
        assertEquals("12345678", TvListeningProtocol.parseHandshake("FLICKTV 1 12345678"))
        assertEquals("00000001", TvListeningProtocol.parseHandshake("  FLICKTV   1   00000001  "))

        assertNull(TvListeningProtocol.parseHandshake("FLICKTV 1 1234567"))
        assertNull(TvListeningProtocol.parseHandshake("FLICKTV 1 123456789"))
        assertNull(TvListeningProtocol.parseHandshake("FLICKTV 2 12345678"))
        assertNull(TvListeningProtocol.parseHandshake("FLICKTV 1 1234567a"))
        assertNull(TvListeningProtocol.parseHandshake("FLICKTV 1 １２３４５６７８"))
        assertNull(TvListeningProtocol.parseHandshake("HELLO 1 12345678"))
        assertNull(TvListeningProtocol.parseHandshake("FLICKTV 1 12345678 extra"))
    }

    @Test
    fun acceptsMaxSizePayloadAndDistinguishesCleanEofFromTruncation() {
        val length = TvListeningProtocol.MAX_PAYLOAD
        val frame = ByteBuffer.allocate(4 + length).putInt(length).array()
        val payload = ByteArray(length)
        val complete = DataInputStream(ByteArrayInputStream(frame))
        assertEquals(length, TvListeningProtocol.readPayload(complete, payload))
        assertNull(TvListeningProtocol.readPayload(complete, payload))

        for (size in listOf(1, frame.size - 1)) {
            val truncated = DataInputStream(ByteArrayInputStream(frame, 0, size))
            assertThrows(EOFException::class.java) {
                TvListeningProtocol.readPayload(truncated, payload)
            }
        }
    }

    @Test
    fun rejectsInvalidLengthBeforeReadingPayload() {
        for (length in listOf(0, 3, TvListeningProtocol.MAX_PAYLOAD + 4, -1)) {
            val frame = ByteBuffer.allocate(4).putInt(length).array()
            assertThrows(ProtocolException::class.java) {
                TvListeningProtocol.readPayload(
                    DataInputStream(ByteArrayInputStream(frame)),
                    ByteArray(TvListeningProtocol.MAX_PAYLOAD),
                )
            }
        }
    }

    @Test
    fun acceptsPrivateAndLoopbackPeers() {
        for (address in listOf("127.0.0.1", "192.168.1.20", "10.0.0.5", "172.16.0.9", "169.254.1.2", "100.64.0.1", "::1", "fe80::1", "fd00::1")) {
            assertTrue("expected $address to be local", TvListeningProtocol.isLocalPeer(InetAddress.getByName(address)))
        }
    }

    @Test
    fun rejectsPublicPeers() {
        for (address in listOf("8.8.8.8", "1.1.1.1", "2001:4860:4860::8888")) {
            assertFalse("expected $address to be public", TvListeningProtocol.isLocalPeer(InetAddress.getByName(address)))
        }
    }

    @Test
    fun acceptsIpv4MappedPrivatePeersFromDualStackSockets() {
        assertTrue(TvListeningProtocol.isLocalPeer(mappedIpv4(192, 168, 1, 20)))
        assertTrue(TvListeningProtocol.isLocalPeer(mappedIpv4(10, 0, 0, 5)))
        assertTrue(TvListeningProtocol.isLocalPeer(mappedIpv4(100, 64, 0, 1)))
        assertFalse(TvListeningProtocol.isLocalPeer(mappedIpv4(8, 8, 8, 8)))
    }

    private fun mappedIpv4(vararg octets: Int): InetAddress {
        val bytes = ByteArray(16)
        bytes[10] = 0xFF.toByte()
        bytes[11] = 0xFF.toByte()
        octets.forEachIndexed { index, value ->
            bytes[12 + index] = value.toByte()
        }
        return InetAddress.getByAddress(bytes)
    }

    @Test
    fun onlyWiredAndUsbOutputsAreAccepted() {
        for (type in listOf(
            AudioDeviceInfo.TYPE_USB_DEVICE,
            AudioDeviceInfo.TYPE_USB_HEADSET,
            AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
            AudioDeviceInfo.TYPE_WIRED_HEADSET,
            AudioDeviceInfo.TYPE_LINE_ANALOG,
            AudioDeviceInfo.TYPE_AUX_LINE,
        )) {
            assertTrue("expected output type $type to be wired", TvListeningProtocol.isWiredOutputType(type))
        }

        for (type in listOf(
            AudioDeviceInfo.TYPE_BUILTIN_SPEAKER,
            AudioDeviceInfo.TYPE_BUILTIN_EARPIECE,
            AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,
            AudioDeviceInfo.TYPE_BLUETOOTH_SCO,
            AudioDeviceInfo.TYPE_HDMI,
        )) {
            assertFalse("expected output type $type to be rejected", TvListeningProtocol.isWiredOutputType(type))
        }
    }
}
