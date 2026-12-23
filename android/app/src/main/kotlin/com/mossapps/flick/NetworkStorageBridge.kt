package com.mossapps.flick

import android.content.Context
import android.os.StatFs
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** Exposes app-specific internal and removable storage roots to Dart. */
object NetworkStorageBridge {
    private const val CHANNEL = "com.mossapps.flick/network_storage"

    fun register(context: Context, engine: FlutterEngine) {
        val appContext = context.applicationContext
        MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "getStorageVolumes" -> result.success(
                            volumes(appContext).map { volume ->
                                mapOf(
                                    "id" to volume.id,
                                    "label" to volume.label,
                                    "path" to volume.path,
                                    "availableBytes" to volume.availableBytes,
                                    "internal" to volume.internal,
                                )
                            },
                        )
                        "availableBytes" -> {
                            val path = call.argument<String>("path")
                            if (path == null) {
                                result.success(null)
                                return@setMethodCallHandler
                            }
                            result.success(availableBytes(path))
                        }
                        else -> result.notImplemented()
                    }
                } catch (_: Exception) {
                    result.success(null)
                }
            }
    }

    private data class Volume(
        val id: String,
        val label: String,
        val path: String,
        val availableBytes: Long,
        val internal: Boolean,
    )

    private fun volumes(context: Context): List<Volume> {
        val result = mutableListOf<Volume>()
        val internalDir = File(context.filesDir, "network_downloads")
        internalDir.mkdirs()
        result += Volume(
            id = "internal",
            label = "",
            path = internalDir.absolutePath,
            availableBytes = availableBytes(internalDir.absolutePath),
            internal = true,
        )
        val externalDirs = context.getExternalFilesDirs(null)
        // Index 0 is emulated external storage on the same logical volume as
        // internal app storage. Remaining entries are removable cards.
        for (dir in externalDirs.drop(1)) {
            if (dir == null) continue
            val root = File(dir, "network_downloads")
            if (!root.exists() && !root.mkdirs()) continue
            val storageSegment = dir.absolutePath
                .split('/')
                .firstOrNull { it.contains('-') && it.length > 4 }
            val label = storageSegment ?: ""
            result += Volume(
                id = "external:${root.absolutePath}",
                label = label,
                path = root.absolutePath,
                availableBytes = availableBytes(root.absolutePath),
                internal = false,
            )
        }
        return result
    }

    private fun availableBytes(path: String): Long = try {
        val stat = StatFs(path)
        stat.availableBytes
    } catch (_: Exception) {
        0L
    }
}
