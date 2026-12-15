package com.mossapps.flick

import android.media.AudioDeviceInfo
import java.io.DataInputStream
import java.io.InputStream
import java.net.InetAddress
import java.net.ProtocolException
import java.nio.charset.StandardCharsets

/**
 * Wire format and routing predicates for the TV Listening receiver.
 *
 * The relay connects over TCP, sends one ASCII handshake line, then sends
 * length-prefixed interleaved PCM16LE frames. Audio never leaves the local
 * network and nothing is recorded.
 */
internal object TvListeningProtocol {
    const val VERSION = 1
    const val TOKEN_LENGTH = 8
    const val BYTES_PER_FRAME = 4
    const val MAX_PAYLOAD = 65_536

    fun readHandshake(input: InputStream): String? {
        val line = ByteArray(256)
        for (index in line.indices) {
            val value = input.read()
            if (value < 0) return null
            if (value == '\n'.code) return String(line, 0, index, StandardCharsets.US_ASCII)
            line[index] = value.toByte()
        }
        return "" // An overlong line is a failed pairing.
    }

    /** Returns the token from `FLICKTV <version> <token>`, or null if invalid. */
    fun parseHandshake(line: String): String? {
        val parts = line.trim().split(Regex("\\s+"))
        if (parts.size != 3 || parts[0] != "FLICKTV" || parts[1] != VERSION.toString()) {
            return null
        }
        val token = parts[2]
        if (token.length != TOKEN_LENGTH || token.any { it !in '0'..'9' }) return null
        return token
    }

    /** Null means clean EOF at a frame boundary; a truncated frame throws EOFException. */
    fun readPayload(input: DataInputStream, payload: ByteArray): Int? {
        val first = input.read()
        if (first < 0) return null
        val length = (first shl 24) or (input.readUnsignedByte() shl 16) or
            (input.readUnsignedByte() shl 8) or input.readUnsignedByte()
        if (length !in 1..MAX_PAYLOAD || length % BYTES_PER_FRAME != 0) {
            throw ProtocolException("Invalid audio frame.")
        }
        input.readFully(payload, 0, length)
        return length
    }

    /** Only same-LAN peers may connect; the pairing token is a second gate. */
    fun isLocalPeer(address: InetAddress): Boolean {
        if (address.isLoopbackAddress || address.isSiteLocalAddress || address.isLinkLocalAddress) {
            return true
        }
        val bytes = address.address
        if (bytes.size == 4) return isPrivateIpv4(bytes, 0)
        if (bytes.size != 16) return false
        // A dual-stack ServerSocket may report IPv4 peers as IPv4-mapped IPv6.
        if (isIpv4Mapped(bytes)) return isPrivateIpv4(bytes, 12)
        // fc00::/7 (IPv6 unique local addresses) are not covered by isSiteLocalAddress.
        return (bytes[0].toInt() and 0xFE) == 0xFC
    }

    private fun isIpv4Mapped(bytes: ByteArray): Boolean {
        for (index in 0 until 10) {
            if (bytes[index] != 0.toByte()) return false
        }
        return bytes[10] == 0xFF.toByte() && bytes[11] == 0xFF.toByte()
    }

    private fun isPrivateIpv4(bytes: ByteArray, offset: Int): Boolean {
        val first = bytes[offset].toInt() and 0xFF
        val second = bytes[offset + 1].toInt() and 0xFF
        return first == 10 ||
            first == 127 ||
            (first == 172 && second in 16..31) ||
            (first == 192 && second == 168) ||
            (first == 169 && second == 254) ||
            (first == 100 && second in 64..127)
    }

    fun isWiredOutputType(type: Int): Boolean = when (type) {
        AudioDeviceInfo.TYPE_USB_DEVICE,
        AudioDeviceInfo.TYPE_USB_HEADSET,
        AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
        AudioDeviceInfo.TYPE_WIRED_HEADSET,
        AudioDeviceInfo.TYPE_LINE_ANALOG,
        AudioDeviceInfo.TYPE_AUX_LINE -> true
        else -> false
    }
}
