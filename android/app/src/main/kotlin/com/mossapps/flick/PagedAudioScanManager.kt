package com.mossapps.flick

import android.content.ContentUris
import android.content.Context
import android.database.Cursor
import android.media.MediaScannerConnection
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.util.Log
import java.io.File
import java.util.ArrayDeque
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap

/**
 * Paged, session-based discovery for MediaStore and SAF folders.
 *
 * Sessions hold only cursor/index state between pages so callers can consume
 * large folders without a single full-folder payload over the Flutter channel.
 * Each page returns at most `limit` rows; persistent SAF cursors are closed on
 * completion, exhaustion, error, or explicit session close.
 */
internal class PagedAudioScanManager(private val context: Context) {
    companion object {
        private const val TAG = "PagedAudioScanManager"
        private const val DEFAULT_LIMIT = 500
        private const val MAX_LIMIT = 2000
        private const val DIRECTORY_PAGE_LIMIT = 128
        private const val NOMEDIA_SINGLE_QUERY_ROW_LIMIT = 1024
        private val AUDIO_EXTENSIONS = setOf(
            "mp3", "flac", "wav", "aac", "m4a", "ogg", "oga", "ogx",
            "opus", "wma", "alac", "aif", "aiff", "cue", "wv", "dsf", "dff",
        )
    }

    private val mediaStoreSessions = ConcurrentHashMap<String, MediaStoreAudioScanSession>()
    private val safSessions = ConcurrentHashMap<String, SafAudioScanSession>()
    private val resolver get() = context.contentResolver

    private enum class MediaPhase { AUDIO, DSD_FILES, RECONCILE, DONE }

    private class MediaStoreAudioScanSession(
        val folderPaths: List<String>,
        val volumeName: String?,
        val folderScope: MediaStoreFolderScope,
    ) {
        var phase = MediaPhase.AUDIO
        var lastId: Long? = null
        var extendedAudioProjection = true
        val seenPaths = HashSet<String>()
        val reconcileQueue = ArrayDeque<Map<String, Any?>>()
        var reconcileWalker: DsdReconciliation.Walker? = null
        var reconcileWalkerDone = false
        var complete = true
        var rootAccessible = true
        var done = false
    }

    private sealed interface SafWork
    private data class SafDirWork(
        val docId: String,
        val relativePath: String,
        val isRoot: Boolean,
        val lastModifiedMs: Long? = null,
    ) : SafWork

    private data class SafFileWork(val entry: PagedTreeEntry) : SafWork

    private data class PagedTreeEntry(
        val documentId: String,
        val name: String,
        val mimeType: String,
        val size: Long,
        val lastModified: Long,
        val relativePath: String,
    )

    private data class SafParsedChild(
        val documentId: String?,
        val name: String?,
        val mimeType: String?,
        val size: Long?,
        val lastModified: Long?,
    )

    private enum class SafBufferStatus { BUFFERED, SKIP, FALLBACK, FAILED }
    private data class SafBufferResult(
        val status: SafBufferStatus,
        val rows: List<SafParsedChild> = emptyList(),
    )

    private class SafActiveDirectory(
        val docId: String,
        val relativePath: String,
        val isRoot: Boolean,
        val lastModifiedMs: Long?,
        val cursor: Cursor?,
        val buffered: List<SafParsedChild>?,
        val nameIndex: Int,
        val idIndex: Int,
        val mimeIndex: Int,
        val sizeIndex: Int,
        val modifiedIndex: Int,
        val initialComplete: Boolean,
    ) {
        var sawAnyEntry = false
        var entryCount = 0
        var invalidEntries = 0
        var bufferIndex = 0
        var exhausted = false
    }

    private class SafAudioScanSession(
        uriString: String,
        val respectNomedia: Boolean,
        val filterAudio: Boolean,
    ) {
        val treeUri: Uri?
        val rootDocId: String?
        val pending = ArrayDeque<SafWork>()
        val visited = HashSet<String>()
        val directoryEvents = ArrayDeque<Map<String, Any?>>()
        var activeDirectory: SafActiveDirectory? = null
        var dirCount = 0
        var rootAccessible = true
        var complete = true
        var done = false
        var rootMetadataQueried = false
        var rootLastModifiedMs: Long? = null
        var rootIsDirectory: Boolean? = null

        init {
            var parsedUri: Uri? = null
            var parsedDocId: String? = null
            try {
                val uri = Uri.parse(uriString)
                parsedDocId = DocumentsContract.getTreeDocumentId(uri)
                parsedUri = uri
            } catch (e: Exception) {
                Log.w(TAG, "Invalid SAF tree uri: $uriString", e)
                rootAccessible = false
                complete = false
                done = true
            }
            treeUri = parsedUri
            rootDocId = parsedDocId
            if (parsedUri != null && parsedDocId != null) {
                pending.addFirst(SafDirWork(parsedDocId, "", true))
            }
        }

        fun close() {
            try {
                activeDirectory?.cursor?.close()
            } catch (_: Exception) {
            }
            activeDirectory = null
        }
    }

    fun startMediaStoreAudioScan(folderPaths: List<String>, volumeName: String?): String {
        val id = UUID.randomUUID().toString()
        mediaStoreSessions[id] = MediaStoreAudioScanSession(
            folderPaths,
            volumeName,
            MediaStoreFolderScope(folderPaths),
        )
        return id
    }

    fun nextMediaStoreAudioPage(sessionId: String, limit: Int): Map<String, Any?> {
        val session = mediaStoreSessions[sessionId]
            ?: throw IllegalStateException("Unknown MediaStore scan session")
        val pageLimit = limit.coerceIn(1, MAX_LIMIT)
        val files = mutableListOf<Map<String, Any?>>()

        try {
            while (files.size < pageLimit && !session.done) {
                when (session.phase) {
                    MediaPhase.AUDIO -> advanceMediaStoreAudioPhase(session, pageLimit, files)
                    MediaPhase.DSD_FILES -> advanceMediaStoreDsdPhase(session, pageLimit, files)
                    MediaPhase.RECONCILE -> advanceMediaStoreReconcilePhase(session, pageLimit, files)
                    MediaPhase.DONE -> session.done = true
                }
            }
        } catch (e: Exception) {
            mediaStoreSessions.remove(sessionId)
            throw e
        }

        if (session.done) {
            mediaStoreSessions.remove(sessionId)
        }
        return mapOf(
            "files" to files,
            "done" to session.done,
            "complete" to session.complete,
            "rootAccessible" to session.rootAccessible,
        )
    }

    fun closeMediaStoreAudioScan(sessionId: String): Boolean {
        return mediaStoreSessions.remove(sessionId) != null
    }

    private fun advanceMediaStoreAudioPhase(
        session: MediaStoreAudioScanSession,
        limit: Int,
        files: MutableList<Map<String, Any?>>,
    ) {
        val collection = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.Q) {
            MediaStore.Audio.Media.getContentUri(
                session.volumeName ?: MediaStore.VOLUME_EXTERNAL,
            )
        } else {
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        }
        val baseProjection = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.DATA,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.ALBUM_ID,
            MediaStore.Audio.Media.ALBUM_ARTIST,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.TRACK,
            MediaStore.Audio.Media.YEAR,
            MediaStore.Audio.Media.MIME_TYPE,
            MediaStore.Audio.Media.SIZE,
            MediaStore.Audio.Media.DATE_MODIFIED,
            MediaStore.Audio.Media.DATE_ADDED,
            MediaStore.Audio.Media.COMPOSER,
        )
        val folderSelection = session.folderScope.selection(MediaStore.Audio.Media.DATA) ?: "1=1"
        val selection: String
        val selectionArgs: Array<String>
        val previousId = session.lastId
        if (previousId == null) {
            selection = folderSelection
            selectionArgs = session.folderScope.args.toTypedArray()
        } else {
            selection = "($folderSelection) AND ${MediaStore.Audio.Media._ID} > ?"
            selectionArgs = (session.folderScope.args + previousId.toString()).toTypedArray()
        }

        var physicalRows = 0
        var exhausted = false
        queryMediaStoreAudioCursor(
            session,
            collection,
            baseProjection,
            selection,
            selectionArgs,
            "${MediaStore.Audio.Media._ID} ASC",
        ).use { cursor ->
            val idIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val sampleRateIdx = cursor.getColumnIndex("samplerate")
            val bitDepthIdx = cursor.getColumnIndex("bits_per_sample")
            val dataIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)
            val titleIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val artistIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val albumIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
            val albumArtistIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM_ARTIST)
            val durationIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
            val trackIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TRACK)
            val yearIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.YEAR)
            val mimeIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.MIME_TYPE)
            val sizeIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.SIZE)
            val modifiedIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_MODIFIED)
            val addedIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_ADDED)

            while (physicalRows < limit && cursor.moveToNext()) {
                val id = cursor.getLong(idIdx)
                session.lastId = id
                physicalRows++
                val data = cursor.getString(dataIdx) ?: continue
                if (!session.folderScope.contains(data)) continue
                if (!session.seenPaths.add(data)) continue
                val extension = data.substringAfterLast('.', "").lowercase()
                val duration = cursor.getLong(durationIdx)
                val size = cursor.getLong(sizeIdx)
                val rawTrack = cursor.getInt(trackIdx)
                val trackNumber = rawTrack % 1000
                val discNumber = rawTrack / 1000
                val year = cursor.getInt(yearIdx)
                val bitrate = if (duration > 0 && size > 0) {
                    (size * 8000.0 / duration).toLong().toString()
                } else {
                    null
                }
                val sampleRate = if (sampleRateIdx >= 0) {
                    cursor.getInt(sampleRateIdx).takeIf { it > 0 }
                } else {
                    null
                }
                val bitDepth = if (bitDepthIdx >= 0) {
                    cursor.getInt(bitDepthIdx).takeIf { it > 0 }
                } else {
                    null
                }
                files.add(
                    mapOf(
                        "uri" to ContentUris.withAppendedId(collection, id).toString(),
                        "filePath" to data,
                        "name" to data.substringAfterLast('/'),
                        "title" to (cursor.getString(titleIdx) ?: ""),
                        "artist" to (cursor.getString(artistIdx) ?: ""),
                        "album" to (cursor.getString(albumIdx) ?: ""),
                        "albumArtist" to cursor.getString(albumArtistIdx),
                        "duration" to duration,
                        "trackNumber" to if (trackNumber > 0) trackNumber else null,
                        "discNumber" to if (discNumber > 0) discNumber else null,
                        "year" to if (year > 0) year else null,
                        "mimeType" to cursor.getString(mimeIdx),
                        "extension" to extension,
                        "size" to size,
                        "lastModified" to cursor.getLong(modifiedIdx) * 1000L,
                        "dateAdded" to cursor.getLong(addedIdx) * 1000L,
                        "bitrate" to bitrate,
                        "sampleRate" to sampleRate,
                        "bitDepth" to bitDepth,
                    ),
                )
            }
            if (physicalRows < limit) exhausted = true
        }
        if (exhausted) {
            // An empty folder scope is the device-wide automatic discovery
            // mode. It only reads the MediaStore.Audio index: no Files query or
            // filesystem reconciliation walk is attempted, so it needs only
            // the audio library permission and stays compliant with Play's
            // scoped-media rules.
            if (session.folderPaths.isEmpty()) {
                session.phase = MediaPhase.DONE
                session.done = true
            } else {
                session.phase = MediaPhase.DSD_FILES
                session.lastId = null
            }
        }
    }

    private fun advanceMediaStoreDsdPhase(
        session: MediaStoreAudioScanSession,
        limit: Int,
        files: MutableList<Map<String, Any?>>,
    ) {
        val collection = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.Q) {
            MediaStore.Files.getContentUri(session.volumeName ?: MediaStore.VOLUME_EXTERNAL)
        } else {
            MediaStore.Files.getContentUri("external")
        }
        val projection = arrayOf(
            MediaStore.Files.FileColumns._ID,
            MediaStore.Files.FileColumns.DATA,
            MediaStore.Files.FileColumns.MIME_TYPE,
            MediaStore.Files.FileColumns.SIZE,
            MediaStore.Files.FileColumns.DATE_MODIFIED,
            MediaStore.Files.FileColumns.DATE_ADDED,
        )
        val dsdPatterns = listOf("%.dsf", "%.dff", "%.wv")
        val dsdExtSelection = dsdPatterns.joinToString(
            separator = " OR ",
            prefix = "(",
            postfix = ")",
        ) { "${MediaStore.Files.FileColumns.DATA} LIKE ?" }
        val folderSelection = session.folderScope.selection(MediaStore.Files.FileColumns.DATA)
        val baseSelection = if (folderSelection != null) {
            "($folderSelection) AND $dsdExtSelection"
        } else {
            dsdExtSelection
        }
        val previousId = session.lastId
        val selection: String
        val selectionArgs: Array<String>
        if (previousId == null) {
            selection = baseSelection
            selectionArgs = (session.folderScope.args + dsdPatterns).toTypedArray()
        } else {
            selection = "($baseSelection) AND ${MediaStore.Files.FileColumns._ID} > ?"
            selectionArgs = (
                session.folderScope.args + dsdPatterns + previousId.toString()
            ).toTypedArray()
        }

        var physicalRows = 0
        var exhausted = false
        queryCursor(
            collection,
            projection,
            selection,
            selectionArgs,
            "${MediaStore.Files.FileColumns._ID} ASC",
        ).use { cursor ->
            val idIdx = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns._ID)
            val dataIdx = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DATA)
            val mimeIdx = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.MIME_TYPE)
            val sizeIdx = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.SIZE)
            val modifiedIdx = cursor.getColumnIndexOrThrow(
                MediaStore.Files.FileColumns.DATE_MODIFIED,
            )
            val addedIdx = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DATE_ADDED)

            while (physicalRows < limit && cursor.moveToNext()) {
                val id = cursor.getLong(idIdx)
                session.lastId = id
                physicalRows++
                val data = cursor.getString(dataIdx) ?: continue
                if (!session.folderScope.contains(data)) continue
                if (!session.seenPaths.add(data)) continue
                files.add(
                    mapOf(
                        "uri" to ContentUris.withAppendedId(collection, id).toString(),
                        "filePath" to data,
                        "name" to data.substringAfterLast('/'),
                        "title" to "",
                        "artist" to "",
                        "album" to "",
                        "albumArtist" to null,
                        "duration" to 0L,
                        "trackNumber" to null,
                        "discNumber" to null,
                        "year" to null,
                        "mimeType" to if (cursor.isNull(mimeIdx)) null else cursor.getString(mimeIdx),
                        "extension" to data.substringAfterLast('.', "").lowercase(),
                        "size" to cursor.getLong(sizeIdx),
                        "lastModified" to cursor.getLong(modifiedIdx) * 1000L,
                        "dateAdded" to cursor.getLong(addedIdx) * 1000L,
                        "bitrate" to null,
                    ),
                )
            }
            if (physicalRows < limit) exhausted = true
        }
        if (exhausted) {
            session.phase = MediaPhase.RECONCILE
        }
    }

    private fun advanceMediaStoreReconcilePhase(
        session: MediaStoreAudioScanSession,
        limit: Int,
        files: MutableList<Map<String, Any?>>,
    ) {
        if (session.reconcileQueue.isEmpty() && !session.reconcileWalkerDone) {
            try {
                val walker = session.reconcileWalker ?: DsdReconciliation.Walker(
                    session.folderPaths,
                    session.seenPaths,
                    batchSize = limit,
                ).also { session.reconcileWalker = it }
                val batch = walker.nextBatch()
                session.complete = session.complete && batch.complete
                session.rootAccessible = session.rootAccessible && batch.rootAccessible
                val healedPaths = ArrayList<String>(batch.files.size)
                for (file in batch.files) {
                    val path = file.absolutePath
                    if (!session.seenPaths.add(path)) continue
                    healedPaths.add(path)
                    session.reconcileQueue.addLast(
                        mapOf(
                            "uri" to "file://$path",
                            "filePath" to path,
                            "name" to file.name,
                            "title" to "",
                            "artist" to "",
                            "album" to "",
                            "albumArtist" to null,
                            "duration" to 0L,
                            "trackNumber" to null,
                            "discNumber" to null,
                            "year" to null,
                            "mimeType" to null,
                            "extension" to file.extension.lowercase(),
                            "size" to file.length(),
                            "lastModified" to file.lastModified(),
                            "dateAdded" to file.lastModified(),
                            "bitrate" to null,
                        ),
                    )
                }
                if (healedPaths.isNotEmpty()) {
                    healMediaStoreIndex(healedPaths)
                }
                if (batch.done) {
                    session.reconcileWalkerDone = true
                }
            } catch (e: Exception) {
                Log.w(TAG, "DSD reconciliation failed", e)
                session.complete = false
                session.reconcileWalkerDone = true
            }
        }

        while (files.size < limit && session.reconcileQueue.isNotEmpty()) {
            files.add(session.reconcileQueue.removeFirst())
        }
        if (session.reconcileQueue.isEmpty() && session.reconcileWalkerDone) {
            session.phase = MediaPhase.DONE
            session.done = true
        }
    }

    fun startSafAudioScan(uriString: String, filterNonMusicFilesAndFolders: Boolean): String {
        val id = UUID.randomUUID().toString()
        safSessions[id] = SafAudioScanSession(
            uriString = uriString,
            respectNomedia = filterNonMusicFilesAndFolders,
            filterAudio = filterNonMusicFilesAndFolders,
        )
        return id
    }

    fun nextSafAudioPage(sessionId: String, limit: Int): Map<String, Any?> {
        val session = safSessions[sessionId]
            ?: throw IllegalStateException("Unknown SAF scan session")
        val pageLimit = limit.coerceIn(1, MAX_LIMIT)
        val files = mutableListOf<Map<String, Any?>>()
        val directories = mutableListOf<Map<String, Any?>>()

        try {
            var operations = 0
            val maxOperations = pageLimit * 8 + 64
            while (
                files.size < pageLimit &&
                directories.size < DIRECTORY_PAGE_LIMIT &&
                !session.done &&
                operations < maxOperations
            ) {
                drainSafDirectoryEvents(session, directories)
                if (directories.size >= DIRECTORY_PAGE_LIMIT) break
                val active = session.activeDirectory
                if (active != null) {
                    processSafActiveDirectory(session, active, pageLimit, files)
                    operations++
                    if (active.exhausted) {
                        finishSafDirectory(session, active)
                    }
                    continue
                }

                operations++
                when (val work = session.pending.pollFirst()) {
                    null -> {
                        session.done = true
                        break
                    }
                    is SafDirWork -> beginSafDirectory(session, work)
                    is SafFileWork -> {
                        emitSafFile(session, work.entry, files)
                    }
                }
            }
            drainSafDirectoryEvents(session, directories)
            if (session.pending.isEmpty() && session.activeDirectory == null) {
                session.done = true
            }
            if (session.done) {
                session.close()
                safSessions.remove(sessionId)
            }
            return mapOf(
                "files" to files,
                "directories" to directories,
                "done" to session.done,
                "rootAccessible" to session.rootAccessible,
                "complete" to session.complete,
            )
        } catch (e: Exception) {
            session.close()
            safSessions.remove(sessionId)
            throw e
        }
    }

    private fun drainSafDirectoryEvents(
        session: SafAudioScanSession,
        directories: MutableList<Map<String, Any?>>,
    ) {
        while (directories.size < DIRECTORY_PAGE_LIMIT && session.directoryEvents.isNotEmpty()) {
            directories.add(session.directoryEvents.removeFirst())
        }
    }

    fun closeSafAudioScan(sessionId: String): Boolean {
        val session = safSessions.remove(sessionId)
        session?.close()
        return session != null
    }

    private fun beginSafDirectory(session: SafAudioScanSession, work: SafDirWork) {
        if (!session.visited.add(work.docId)) return
        session.dirCount++
        val treeUri = session.treeUri
        if (treeUri == null) {
            if (work.isRoot) session.rootAccessible = false
            session.complete = false
            return
        }
        if (work.isRoot && !session.rootMetadataQueried) {
            queryRootMetadata(session)
        }
        val childrenUri = try {
            DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, work.docId)
        } catch (e: Exception) {
            Log.w(TAG, "Failed to build child URI for ${work.docId}", e)
            if (work.isRoot) session.rootAccessible = false
            session.complete = false
            return
        }
        val projection = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
            DocumentsContract.Document.COLUMN_SIZE,
            DocumentsContract.Document.COLUMN_LAST_MODIFIED,
        )
        val directoryModified = if (work.isRoot) {
            work.lastModifiedMs ?: session.rootLastModifiedMs
        } else {
            work.lastModifiedMs
        }

        if (session.respectNomedia) {
            val buffered = querySafChildrenBuffered(session, childrenUri, projection)
            when (buffered.status) {
                SafBufferStatus.SKIP -> return
                SafBufferStatus.FAILED -> {
                    if (work.isRoot) session.rootAccessible = false
                    session.complete = false
                    return
                }
                SafBufferStatus.BUFFERED -> {
                    session.activeDirectory = SafActiveDirectory(
                        docId = work.docId,
                        relativePath = work.relativePath,
                        isRoot = work.isRoot,
                        lastModifiedMs = directoryModified,
                        cursor = null,
                        buffered = buffered.rows,
                        nameIndex = -1,
                        idIndex = -1,
                        mimeIndex = -1,
                        sizeIndex = -1,
                        modifiedIndex = -1,
                        initialComplete = true,
                    )
                    return
                }
                SafBufferStatus.FALLBACK -> {
                    if (directoryContainsNomedia(session, childrenUri)) return
                }
            }
        }

        val active = openSafDirectoryCursor(
            session,
            work,
            childrenUri,
            projection,
            directoryModified,
        )
        if (active != null) {
            session.activeDirectory = active
        } else {
            if (work.isRoot) session.rootAccessible = false
            session.complete = false
        }
    }

    private fun queryRootMetadata(session: SafAudioScanSession) {
        session.rootMetadataQueried = true
        val treeUri = session.treeUri ?: return
        val rootDocId = session.rootDocId ?: return
        try {
            val rootUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, rootDocId)
            val cursor = resolver.query(
                rootUri,
                arrayOf(
                    DocumentsContract.Document.COLUMN_MIME_TYPE,
                    DocumentsContract.Document.COLUMN_LAST_MODIFIED,
                ),
                null,
                null,
                null,
            )
            if (cursor != null) {
                cursor.use { rootCursor ->
                    if (!isCursorIncomplete(rootCursor) && rootCursor.moveToFirst()) {
                        val mimeIdx = rootCursor.getColumnIndex(
                            DocumentsContract.Document.COLUMN_MIME_TYPE,
                        )
                        val modifiedIdx = rootCursor.getColumnIndex(
                            DocumentsContract.Document.COLUMN_LAST_MODIFIED,
                        )
                        if (mimeIdx >= 0 && !rootCursor.isNull(mimeIdx)) {
                            session.rootIsDirectory =
                                rootCursor.getString(mimeIdx) ==
                                DocumentsContract.Document.MIME_TYPE_DIR
                        }
                        if (modifiedIdx >= 0 && !rootCursor.isNull(modifiedIdx)) {
                            session.rootLastModifiedMs = rootCursor.getLong(modifiedIdx)
                        }
                    }
                }
            }
        } catch (e: Exception) {
            // Optional metadata. The children query still determines root
            // accessibility and completeness.
            Log.w(TAG, "Root metadata query failed", e)
        }
    }

    private fun querySafChildrenBuffered(
        session: SafAudioScanSession,
        childrenUri: Uri,
        projection: Array<String>,
    ): SafBufferResult {
        val cursor = (try {
            resolver.query(childrenUri, projection, null, null, null)
        } catch (e: Exception) {
            Log.w(TAG, "Failed to query SAF children of $childrenUri", e)
            return SafBufferResult(SafBufferStatus.FAILED)
        }) ?: return SafBufferResult(SafBufferStatus.FAILED)
        return cursor.use { c ->
            if (isCursorIncomplete(c)) {
                session.complete = false
            }
            val nameIdx = c.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
            val idIdx = c.getColumnIndex(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
            val mimeIdx = c.getColumnIndex(DocumentsContract.Document.COLUMN_MIME_TYPE)
            val sizeIdx = c.getColumnIndex(DocumentsContract.Document.COLUMN_SIZE)
            val modifiedIdx = c.getColumnIndex(DocumentsContract.Document.COLUMN_LAST_MODIFIED)
            val rows = ArrayList<SafParsedChild>(minOf(NOMEDIA_SINGLE_QUERY_ROW_LIMIT, 64))
            var exhausted = false
            while (rows.size < NOMEDIA_SINGLE_QUERY_ROW_LIMIT) {
                if (!c.moveToNext()) {
                    exhausted = true
                    break
                }
                val child = parseSafChild(c, nameIdx, idIdx, mimeIdx, sizeIdx, modifiedIdx)
                if (child.name == ".nomedia") {
                    return@use SafBufferResult(SafBufferStatus.SKIP)
                }
                rows.add(child)
            }
            if (exhausted) {
                SafBufferResult(SafBufferStatus.BUFFERED, rows)
            } else {
                // The directory is larger than the single-query budget. Fall
                // back to the conservative two-pass check rather than emitting
                // rows before proving no .nomedia marker exists.
                SafBufferResult(SafBufferStatus.FALLBACK)
            }
        }
    }

    private fun directoryContainsNomedia(
        session: SafAudioScanSession,
        childrenUri: Uri,
    ): Boolean {
        try {
            val checkCursor = resolver.query(
                childrenUri,
                arrayOf(DocumentsContract.Document.COLUMN_DISPLAY_NAME),
                null,
                null,
                null,
            )
            if (checkCursor != null) {
                checkCursor.use { cursor ->
                    if (isCursorIncomplete(cursor)) {
                        session.complete = false
                    }
                    val nameIdx = cursor.getColumnIndex(
                        DocumentsContract.Document.COLUMN_DISPLAY_NAME,
                    )
                    if (nameIdx >= 0) {
                        while (cursor.moveToNext()) {
                            val name = if (cursor.isNull(nameIdx)) {
                                null
                            } else {
                                cursor.getString(nameIdx)
                            }
                            if (name.isNullOrEmpty()) {
                                session.complete = false
                                continue
                            }
                            if (name == ".nomedia") return true
                        }
                    }
                }
            }
        } catch (e: Exception) {
            Log.w(TAG, "Failed to inspect $childrenUri for .nomedia", e)
            session.complete = false
        }
        return false
    }

    private fun openSafDirectoryCursor(
        session: SafAudioScanSession,
        work: SafDirWork,
        childrenUri: Uri,
        projection: Array<String>,
        directoryModified: Long?,
    ): SafActiveDirectory? {
        val cursor = (try {
            resolver.query(childrenUri, projection, null, null, null)
        } catch (e: Exception) {
            Log.w(TAG, "Failed to query children of ${work.docId}", e)
            return null
        }) ?: run {
            Log.w(TAG, "No cursor for SAF children of ${work.docId}")
            return null
        }
        val incomplete = isCursorIncomplete(cursor)
        if (incomplete) {
            session.complete = false
        }
        return try {
            val nameIdx = cursor.getColumnIndexOrThrow(
                DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            )
            val idIdx = cursor.getColumnIndexOrThrow(
                DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            )
            val mimeIdx = cursor.getColumnIndexOrThrow(
                DocumentsContract.Document.COLUMN_MIME_TYPE,
            )
            val sizeIdx = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_SIZE)
            val modifiedIdx = cursor.getColumnIndex(
                DocumentsContract.Document.COLUMN_LAST_MODIFIED,
            )
            SafActiveDirectory(
                docId = work.docId,
                relativePath = work.relativePath,
                isRoot = work.isRoot,
                lastModifiedMs = directoryModified,
                cursor = cursor,
                buffered = null,
                nameIndex = nameIdx,
                idIndex = idIdx,
                mimeIndex = mimeIdx,
                sizeIndex = sizeIdx,
                modifiedIndex = modifiedIdx,
                initialComplete = !incomplete,
            )
        } catch (e: Exception) {
            Log.w(TAG, "Malformed SAF children cursor for ${work.docId}", e)
            try {
                cursor.close()
            } catch (_: Exception) {
            }
            session.complete = false
            null
        }
    }

    private fun parseSafChild(
        cursor: Cursor,
        nameIdx: Int,
        idIdx: Int,
        mimeIdx: Int,
        sizeIdx: Int,
        modifiedIdx: Int,
    ): SafParsedChild {
        return SafParsedChild(
            name = if (nameIdx >= 0 && !cursor.isNull(nameIdx)) {
                cursor.getString(nameIdx)
            } else {
                null
            },
            documentId = if (idIdx >= 0 && !cursor.isNull(idIdx)) {
                cursor.getString(idIdx)
            } else {
                null
            },
            mimeType = if (mimeIdx >= 0 && !cursor.isNull(mimeIdx)) {
                cursor.getString(mimeIdx)
            } else {
                null
            },
            size = if (sizeIdx >= 0 && !cursor.isNull(sizeIdx)) {
                cursor.getLong(sizeIdx)
            } else {
                null
            },
            lastModified = if (modifiedIdx >= 0 && !cursor.isNull(modifiedIdx)) {
                cursor.getLong(modifiedIdx)
            } else {
                null
            },
        )
    }

    private fun nextSafChild(active: SafActiveDirectory): SafParsedChild? {
        val buffered = active.buffered
        if (buffered != null) {
            if (active.bufferIndex >= buffered.size) {
                active.exhausted = true
                return null
            }
            return buffered[active.bufferIndex++]
        }
        val cursor = active.cursor ?: run {
            active.exhausted = true
            return null
        }
        if (!cursor.moveToNext()) {
            active.exhausted = true
            return null
        }
        return parseSafChild(
            cursor,
            active.nameIndex,
            active.idIndex,
            active.mimeIndex,
            active.sizeIndex,
            active.modifiedIndex,
        )
    }

    private fun processSafActiveDirectory(
        session: SafAudioScanSession,
        active: SafActiveDirectory,
        pageLimit: Int,
        files: MutableList<Map<String, Any?>>,
    ) {
        var processed = 0
        val maxRowsPerPage = pageLimit * 4 + 64
        while (processed < maxRowsPerPage && files.size < pageLimit) {
            val child = nextSafChild(active) ?: break
            processed++
            val name = child.name
            val documentId = child.documentId
            val mimeType = child.mimeType
            if (name.isNullOrEmpty() || documentId.isNullOrEmpty() || mimeType.isNullOrEmpty()) {
                active.invalidEntries++
                session.complete = false
                continue
            }
            active.sawAnyEntry = true
            active.entryCount++
            val lastModified = child.lastModified ?: 0L
            val entry = PagedTreeEntry(
                documentId = documentId,
                name = name,
                mimeType = mimeType,
                size = child.size ?: 0L,
                lastModified = lastModified,
                relativePath = active.relativePath,
            )
            if (mimeType == DocumentsContract.Document.MIME_TYPE_DIR) {
                val childPath = if (active.relativePath.isEmpty()) {
                    name
                } else {
                    "${active.relativePath}/$name"
                }
                // Push to the front so nested directories are traversed before
                // later siblings, matching depth-first behavior without keeping
                // a full directory listing in memory.
                session.pending.addFirst(
                    SafDirWork(
                        documentId,
                        childPath,
                        isRoot = false,
                        lastModifiedMs = child.lastModified,
                    ),
                )
            } else {
                val emitted = emitSafFile(session, entry, files)
                if (emitted && files.size >= pageLimit) {
                    // Pause after emitting a full page. The cursor/buffer
                    // remains open for the next page.
                    return
                }
            }
        }
        if (processed < maxRowsPerPage) {
            active.exhausted = true
        }
    }

    private fun finishSafDirectory(session: SafAudioScanSession, active: SafActiveDirectory) {
        try {
            active.cursor?.close()
        } catch (_: Exception) {
        }
        session.activeDirectory = null
        if (active.isRoot && session.complete && !active.sawAnyEntry) {
            var confirmed = false
            val cached = session.rootIsDirectory
            if (cached != null) {
                confirmed = cached
            } else {
                val treeUri = session.treeUri
                val rootDocId = session.rootDocId
                if (treeUri != null && rootDocId != null) {
                    try {
                        val rootUri = DocumentsContract.buildDocumentUriUsingTree(
                            treeUri,
                            rootDocId,
                        )
                        val cursor = resolver.query(
                            rootUri,
                            arrayOf(DocumentsContract.Document.COLUMN_MIME_TYPE),
                            null,
                            null,
                            null,
                        )
                        if (cursor != null) {
                            cursor.use { rootCursor ->
                                if (
                                    !isCursorIncomplete(rootCursor) &&
                                    rootCursor.moveToFirst()
                                ) {
                                    val mimeIdx = rootCursor.getColumnIndex(
                                        DocumentsContract.Document.COLUMN_MIME_TYPE,
                                    )
                                    confirmed = mimeIdx >= 0 &&
                                        !rootCursor.isNull(mimeIdx) &&
                                        rootCursor.getString(mimeIdx) ==
                                        DocumentsContract.Document.MIME_TYPE_DIR
                                }
                            }
                        }
                    } catch (e: Exception) {
                        Log.w(TAG, "Root accessibility confirmation failed", e)
                    }
                }
            }
            session.rootAccessible = confirmed
            if (!session.rootAccessible) {
                session.complete = false
            }
        }
        val treeUri = session.treeUri
        var location: String? = null
        if (treeUri != null) {
            try {
                location = DocumentsContract.buildDocumentUriUsingTree(
                    treeUri,
                    active.docId,
                ).toString()
            } catch (_: Exception) {
                location = null
            }
        }
        val event = mutableMapOf<String, Any?>(
            "relativePath" to active.relativePath,
            "documentId" to active.docId,
            "location" to location,
            "lastModifiedMs" to active.lastModifiedMs,
            "entryCount" to active.entryCount,
            "complete" to (active.initialComplete && active.invalidEntries == 0),
            "isRoot" to active.isRoot,
            "providerReportsStableTimestamp" to false,
        )
        session.directoryEvents.addLast(event)
    }

    private fun emitSafFile(
        session: SafAudioScanSession,
        entry: PagedTreeEntry,
        files: MutableList<Map<String, Any?>>,
    ): Boolean {
        val extension = entry.name.substringAfterLast('.', "").lowercase()
        if (session.filterAudio && extension !in AUDIO_EXTENSIONS) return false
        val treeUri = session.treeUri ?: run {
            session.complete = false
            return false
        }
        val uri = try {
            DocumentsContract.buildDocumentUriUsingTree(treeUri, entry.documentId).toString()
        } catch (e: Exception) {
            Log.w(TAG, "Failed to build document URI for ${entry.documentId}", e)
            session.complete = false
            return false
        }
        files.add(
            mapOf(
                "uri" to uri,
                "name" to entry.name,
                "size" to entry.size,
                "lastModified" to entry.lastModified,
                "mimeType" to entry.mimeType,
                "extension" to extension,
                "relativeFolderPath" to entry.relativePath,
            ),
        )
        return true
    }

    private fun queryMediaStoreAudioCursor(
        session: MediaStoreAudioScanSession,
        collection: Uri,
        baseProjection: Array<String>,
        selection: String?,
        selectionArgs: Array<String>?,
        sortOrder: String?,
    ): Cursor {
        if (session.extendedAudioProjection) {
            val extendedProjection = baseProjection + arrayOf("samplerate", "bits_per_sample")
            try {
                return queryCursor(
                    collection,
                    extendedProjection,
                    selection,
                    selectionArgs,
                    sortOrder,
                )
            } catch (e: Exception) {
                // Some OEM MediaStore providers reject unknown audio columns.
                // Remember the failure for this session and fall back to the
                // legacy projection so discovery still succeeds.
                session.extendedAudioProjection = false
                Log.w(TAG, "Extended audio projection unsupported; using fallback", e)
            }
        }
        return queryCursor(collection, baseProjection, selection, selectionArgs, sortOrder)
    }

    private fun queryCursor(
        collection: Uri,
        projection: Array<String>,
        selection: String?,
        selectionArgs: Array<String>?,
        sortOrder: String?,
    ): Cursor {
        val cursor = checkNotNull(
            resolver.query(collection, projection, selection, selectionArgs, sortOrder),
        ) { "MediaStore returned no cursor for $collection" }
        try {
            check(!isCursorIncomplete(cursor)) {
                "MediaStore returned an incomplete cursor for $collection"
            }
            return cursor
        } catch (e: Exception) {
            cursor.close()
            throw e
        }
    }

    private fun isCursorIncomplete(cursor: Cursor): Boolean {
        val extras = cursor.extras ?: return false
        return extras.getBoolean(DocumentsContract.EXTRA_LOADING) ||
            extras.containsKey(DocumentsContract.EXTRA_ERROR)
    }

    private fun healMediaStoreIndex(paths: List<String>) {
        if (paths.isEmpty()) return
        try {
            MediaScannerConnection.scanFile(
                context.applicationContext,
                paths.toTypedArray(),
                null,
                null,
            )
        } catch (e: Exception) {
            Log.w(TAG, "Failed to heal MediaStore index", e)
        }
    }
}
