package com.mossapps.flick

import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.database.Cursor
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.util.Log
import android.util.LruCache
import java.io.File
import java.io.FileNotFoundException
import java.io.IOException
import java.security.MessageDigest
import java.util.UUID
import java.util.concurrent.atomic.AtomicInteger

/**
 * Shares published artwork with authorized hosts by Android URI grants.
 * The URI contains an opaque reference. The provider serves a downscaled JPEG.
 */
class CarArtProvider : ContentProvider() {

    override fun onCreate(): Boolean = true

    override fun getType(uri: Uri): String = MIME_TYPE

    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor? {
        if (mode != "r") throw FileNotFoundException("read-only")
        val ctx = context ?: throw FileNotFoundException("no context")

        val segments = uri.pathSegments
        if (segments.size != 2 || segments[0] != "art") throw FileNotFoundException("bad uri")
        val path = issuedCovers.pathFor(segments[1]) ?: throw FileNotFoundException("unpublished cover")
        val source = CarArtPaths.resolve(path, artworkRoots(ctx))
            ?.takeIf { it.path == path } ?: throw FileNotFoundException("cover is no longer available")
        if (!source.isFile || source.length() !in 1..MAX_SOURCE_BYTES) {
            throw FileNotFoundException("not a readable image")
        }

        val cacheDir = File(ctx.cacheDir, CACHE_DIR)
        val cached = File(cacheDir, cacheName(source) + ".jpg")
        if (!(cached.isFile && cached.length() > 0)) {
            // One decode at a time bounds memory when a host asks for many covers at once.
            synchronized(decodeLock) {
                if (!(cached.isFile && cached.length() > 0)) {
                    writeCover(source, cacheDir, cached)
                    if (writes.getAndIncrement() % TRIM_EVERY_WRITES == 0) {
                        trimCache(cacheDir)
                    }
                }
            }
        }
        return ParcelFileDescriptor.open(cached, ParcelFileDescriptor.MODE_READ_ONLY)
    }

    private fun writeCover(source: File, cacheDir: File, target: File) {
        if (!cacheDir.isDirectory && !cacheDir.mkdirs() && !cacheDir.isDirectory) {
            throw FileNotFoundException("no cache directory")
        }
        val temp = File(cacheDir, ".tmp-${UUID.randomUUID()}")
        try {
            val bitmap = decodeScaled(source, MAX_EDGE_PX) ?: throw FileNotFoundException("not an image")
            try {
                val ok = temp.outputStream().use { out ->
                    bitmap.compress(Bitmap.CompressFormat.JPEG, JPEG_QUALITY, out)
                }
                if (!ok) throw FileNotFoundException("encode failed")
            } finally {
                bitmap.recycle()
            }
            if (!temp.renameTo(target) && !target.isFile) {
                throw FileNotFoundException("cache write failed")
            }
        } catch (e: FileNotFoundException) {
            throw e
        } catch (e: IOException) {
            throw FileNotFoundException("cache write failed: ${e.message}")
        } catch (e: RuntimeException) {
            throw FileNotFoundException("decode failed: ${e.message}")
        } catch (e: OutOfMemoryError) {
            throw FileNotFoundException("decode failed: out of memory")
        } finally {
            temp.delete()
        }
    }

    private fun trimCache(cacheDir: File) {
        try {
            val files = cacheDir.listFiles() ?: return
            val doomed = CarArtCache.selectEvictions(
                files.map { it.name to it.lastModified() },
                limit = CACHE_LIMIT,
                keep = CACHE_KEEP,
            )
            doomed.forEach { File(cacheDir, it).delete() }
        } catch (e: Exception) {
            Log.w(TAG, "cache trim failed: ${e.message}")
        }
    }

    override fun query(
        uri: Uri,
        projection: Array<out String>?,
        selection: String?,
        selectionArgs: Array<out String>?,
        sortOrder: String?,
    ): Cursor? = null

    override fun insert(uri: Uri, values: ContentValues?): Uri? = null

    override fun update(
        uri: Uri,
        values: ContentValues?,
        selection: String?,
        selectionArgs: Array<out String>?,
    ): Int = 0

    override fun delete(uri: Uri, selection: String?, selectionArgs: Array<out String>?): Int = 0

    companion object {
        private const val TAG = "CarArtProvider"
        private const val MIME_TYPE = "image/jpeg"
        private const val CACHE_DIR = "car_art"
        private const val MAX_EDGE_PX = 512
        private const val HEADER_EDGE_PX = 128
        private const val JPEG_QUALITY = 88
        private const val MAX_SOURCE_BYTES = 64L * 1024 * 1024
        private const val CACHE_LIMIT = 600
        private const val CACHE_KEEP = 500
        private const val TRIM_EVERY_WRITES = 32

        private val decodeLock = Any()
        private val writes = AtomicInteger(0)
        private val issuedCovers = PublishedCarCovers(4096)
        private val headerCovers = LruCache<Pair<File, Long>, Bitmap>(8)

        /** Called only after the car service has authorized [host]. */
        fun uriFor(context: Context, path: String?, host: String?): Uri? {
            if (host.isNullOrBlank() || path.isNullOrBlank()) return null
            val cover = CarArtPaths.resolve(path, artworkRoots(context))
                ?.takeIf { it.isFile } ?: return null
            return synchronized(issuedCovers) {
                val token = issuedCovers.publish(cover.path) { expired ->
                    context.revokeUriPermission(artUri(context, expired), Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
                val uri = artUri(context, token)
                try {
                    context.grantUriPermission(host, uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    uri
                } catch (e: SecurityException) {
                    Log.w(TAG, "Could not grant cover access to $host", e)
                    null
                }
            }
        }

        /** A single small thumbnail for the header slot, which does not accept URI icons. */
        internal fun headerCover(context: Context, path: String): Bitmap? {
            val source = CarArtPaths.resolve(path, artworkRoots(context)) ?: return null
            if (!source.isFile || source.length() !in 1..MAX_SOURCE_BYTES) return null
            val key = source to source.lastModified()
            headerCovers.get(key)?.let { return it }
            return try {
                decodeScaled(source, HEADER_EDGE_PX)?.also { headerCovers.put(key, it) }
            } catch (e: RuntimeException) {
                Log.w(TAG, "Header cover decode failed", e)
                null
            } catch (e: OutOfMemoryError) {
                Log.w(TAG, "Header cover decode ran out of memory", e)
                null
            }
        }

        // Sample close to the requested edge, then scale exactly to keep small covers sharp.
        private fun decodeScaled(source: File, maxEdge: Int): Bitmap? {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(source.path, bounds)
            if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
            val longEdge = maxOf(bounds.outWidth, bounds.outHeight)

            var sample = 1
            while (longEdge / (sample * 2) >= maxEdge) sample *= 2
            val options = BitmapFactory.Options().apply {
                inSampleSize = sample
                inPreferredConfig = Bitmap.Config.ARGB_8888
            }
            val decoded = BitmapFactory.decodeFile(source.path, options) ?: return null

            val edge = maxOf(decoded.width, decoded.height)
            if (edge <= maxEdge) return decoded
            val scale = maxEdge.toFloat() / edge
            return try {
                Bitmap.createScaledBitmap(
                    decoded,
                    maxOf(1, (decoded.width * scale).toInt()),
                    maxOf(1, (decoded.height * scale).toInt()),
                    true,
                )
            } finally {
                decoded.recycle()
            }
        }

        private fun artUri(context: Context, token: String): Uri {
            return Uri.Builder()
                .scheme("content")
                .authority("${context.packageName}.carart")
                .appendPath("art")
                .appendPath(token)
                .build()
        }

        private fun artworkRoots(context: Context): List<File> {
            val documents = context.getDir("flutter", Context.MODE_PRIVATE)
            return listOf(
                File(context.filesDir, "artwork"),
                File(context.filesDir, "artist_art"),
                File(documents, "album_art_overrides"),
                File(documents, "playlist_covers"),
            )
        }

        // The key changes when the cover file does, so an edited cover is re-encoded.
        private fun cacheName(source: File): String {
            val digest = MessageDigest.getInstance("SHA-256")
                .digest("${source.path}${source.lastModified()}".toByteArray(Charsets.UTF_8))
            return digest.joinToString("") { "%02x".format(it) }
        }
    }
}

/** Small in-memory registry: a reference never describes a storage path. */
internal class PublishedCarCovers(private val capacity: Int) {
    private val paths = LinkedHashMap<String, String>(16, 0.75f, true)
    private val tokens = HashMap<String, String>()

    @Synchronized
    fun pathFor(token: String): String? = paths[token]

    @Synchronized
    fun publish(path: String, revoke: (String) -> Unit): String {
        tokens[path]?.let { token ->
            paths[token]
            return token
        }
        if (paths.size >= capacity) {
            val oldest = paths.entries.first()
            tokens.remove(oldest.value)
            paths.remove(oldest.key)
            revoke(oldest.key)
        }
        val token = UUID.randomUUID().toString()
        paths[token] = path
        tokens[path] = token
        return token
    }
}

/** The path rules for [CarArtProvider], free of Android so they run on the JVM. */
internal object CarArtPaths {
    /**
     * The canonical file for [path] when it lies strictly inside one of [roots],
     * else null. `..` and symlinks are resolved first and the comparison keeps a
     * trailing separator, so `/data/app2` is not inside `/data/app`. Callers open
     * the returned file, not the path they were given.
     */
    fun resolve(path: String?, roots: Collection<File>): File? {
        if (path.isNullOrEmpty() || path.contains('\u0000')) return null
        val file = File(path)
        if (!file.isAbsolute) return null
        val canonical = try {
            file.canonicalFile
        } catch (_: IOException) {
            return null
        }
        val canonicalPath = canonical.path
        val inside = roots.any { root ->
            val rootPath = try {
                root.canonicalPath
            } catch (_: IOException) {
                return@any false
            }
            val prefix = if (rootPath.endsWith(File.separator)) rootPath else rootPath + File.separator
            canonicalPath.startsWith(prefix)
        }
        return canonical.takeIf { inside }
    }

    fun isAllowed(path: String?, roots: Collection<File>): Boolean = resolve(path, roots) != null
}

internal object CarArtCache {
    /**
     * Names to delete when the cache holds more than [limit] files: the oldest
     * ones, down to [keep]. Below the limit nothing is evicted, so the common
     * case costs one count.
     */
    fun selectEvictions(entries: List<Pair<String, Long>>, limit: Int, keep: Int): List<String> {
        if (entries.size <= limit) return emptyList()
        return entries.sortedBy { it.second }.take(entries.size - keep).map { it.first }
    }
}
