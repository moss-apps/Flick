package com.mossapps.flick

import android.content.ContentResolver
import android.content.Context
import android.net.Uri
import android.provider.OpenableColumns
import android.system.Os
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.File
import java.security.MessageDigest

/** Provides the same cache for phone playback and playback started without an Activity. */
internal class PlaybackStaging(context: Context) {
    private val resolver = context.contentResolver
    private val stagingDir = File(context.cacheDir, "playback_staging")

    fun attach(messenger: BinaryMessenger) {
        MethodChannel(
            messenger,
            "com.mossapps.flick/playback_staging",
            StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue(),
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "cacheUriForPlayback" -> {
                    val uri = call.argument<String>("uri")
                    if (uri == null) {
                        result.error("INVALID_ARGUMENT", "URI is required", null)
                        return@setMethodCallHandler
                    }
                    result.success(
                        stage(
                            Uri.parse(uri),
                            call.argument<String>("extensionHint"),
                            call.argument<Number>("maxSizeBytes")?.toLong(),
                            call.argument<Number>("maxStagingBytes")?.toLong(),
                        ),
                    )
                }
                "prunePlaybackStaging" -> {
                    prune(call.argument<Number>("maxBytes")?.toLong())
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun stage(uri: Uri, extensionHint: String?, maxSizeBytes: Long?, maxStagingBytes: Long?): String? {
        if (uri.scheme != ContentResolver.SCHEME_CONTENT) return null
        val extension = resolveStagedExtension(resolver, uri, extensionHint)
        val staged = File(stagingDir, "${stagedUriHash(uri.toString())}.$extension")
        val temp = File(stagingDir, "${staged.name}.tmp")

        try {
            val expectedLength = try {
                resolver.openAssetFileDescriptor(uri, "r")?.use { it.length.takeIf { length -> length > 0 } }
            } catch (_: SecurityException) {
                return null
            } catch (_: Exception) {
                null
            }
            if (maxSizeBytes != null && (expectedLength ?: staged.length()) > maxSizeBytes) return null
            if (staged.length() > 0 && (expectedLength == null || staged.length() == expectedLength)) {
                prune(maxStagingBytes, staged)
                return staged.absolutePath
            }

            stagingDir.mkdirs()
            val source = resolver.openInputStream(uri) ?: return null
            val copied = source.use { input ->
                temp.outputStream().use { output ->
                    val buffer = ByteArray(DEFAULT_BUFFER_SIZE)
                    var total = 0L
                    while (true) {
                        val count = input.read(buffer)
                        if (count < 0) break
                        total += count
                        if (maxSizeBytes != null && total > maxSizeBytes) return null
                        output.write(buffer, 0, count)
                    }
                    total
                }
            }
            if (copied == 0L || (expectedLength != null && expectedLength != copied)) return null

            // The serial channel also runs pruning. Publish only the complete file.
            Os.rename(temp.absolutePath, staged.absolutePath)
            prune(maxStagingBytes, staged)
            return staged.absolutePath
        } catch (e: Exception) {
            Log.w("FlickPlayback", "Could not stage audio URI", e)
            return null
        } finally {
            temp.delete()
        }
    }

    private fun prune(maxBytes: Long?, protect: File? = null) {
        if (maxBytes == null || maxBytes <= 0L) return
        try {
            val files = stagingDir.listFiles { file -> file.isFile && !file.name.endsWith(".tmp") }
                ?: return
            var total = files.sumOf { it.length() }
            if (total <= maxBytes) return
            for (file in files.sortedBy { it.lastModified() }) {
                if (total <= maxBytes) break
                if (file == protect) continue
                val length = file.length()
                if (file.delete()) total -= length
            }
        } catch (e: Exception) {
            Log.w("FlickPlayback", "Could not prune playback staging", e)
        }
    }
}

// The display name preserves container extensions such as .dsf and .dff.
internal fun resolveStagedExtension(resolver: ContentResolver, uri: Uri, hint: String?): String {
    val providerExtension = try {
        resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { cursor ->
                val index = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (index >= 0 && cursor.moveToFirst()) {
                    cursor.getString(index)?.substringAfterLast('.', "")?.lowercase()
                } else {
                    null
                }
            }
    } catch (_: Exception) {
        null
    }
    if (providerExtension != null && providerExtension.length in 2..5 &&
        providerExtension.all { it.isLetterOrDigit() }
    ) {
        return providerExtension
    }
    val extension = hint?.trim()?.lowercase()?.removePrefix(".")
        ?.takeIf { it.isNotEmpty() && it.all { c -> c.isLetterOrDigit() } }
    return when (extension) {
        "aif", "aiff" -> "aiff"
        null, "m4a", "alac" -> "m4a"
        else -> extension
    }
}

internal fun stagedUriHash(uri: String): String =
    MessageDigest.getInstance("MD5").digest(uri.toByteArray()).joinToString("") { "%02x".format(it) }
