package com.mossapps.flick

import java.io.File

// Pure (no Android deps) so it runs in plain JVM unit tests.
//
// Raw stat-only walk recovering DSD-family files that OEM MediaScanners never
// indexed (MIUI/HyperOS, Vivo/Funtouch, Honor skip .dsf/.dff/.wv entirely,
// so they land in neither Audio.Media nor the Files collection).
internal object DsdReconciliation {

    // Extensions OEM MediaScanners love to skip entirely.
    private val dsdExtensions = setOf("dsf", "dff", "wv")

    private fun isIgnoredByMediaWalk(name: String): Boolean =
        name.startsWith(".")

    internal fun isDsdExtension(extension: String): Boolean =
        dsdExtensions.contains(extension.lowercase())

    /**
     * Bounded, incremental reconciliation walk.
     *
     * Results are produced a batch at a time instead of materializing every
     * missing file up front. Any unreadable root/directory or null listing
     * marks the walk incomplete so callers never infer deletions from it.
     */
    class Walker(
        folderPaths: List<String>,
        seenPaths: Set<String>,
        private val batchSize: Int = 500,
    ) {
        data class Batch(
            val files: List<File>,
            val done: Boolean,
            val complete: Boolean,
            val rootAccessible: Boolean,
        )

        private val roots: List<File> = folderPaths.map { File(it) }
        private val seenNormalized: HashSet<String> = HashSet()
        private val foundNormalized: HashSet<String> = HashSet()
        private val pendingDirectories = ArrayDeque<File>()

        private var currentChildren: Array<File>? = null
        private var currentChildIndex = 0
        private var initialized = false
        private var incomplete = false
        private var rootAccessible = true
        private var cancelled = false
        private var finished = false

        init {
            // Only DSD-family paths can ever match, so avoid canonicalizing
            // tens of thousands of unrelated MediaStore rows.
            for (p in seenPaths) {
                if (!isDsdExtension(File(p).extension)) continue
                seenNormalized.add(canonical(p))
            }
        }

        private fun canonical(path: String): String =
            runCatching { File(path).canonicalPath }.getOrDefault(path)

        fun cancel() {
            cancelled = true
        }

        private fun initialize() {
            if (initialized) return
            initialized = true
            // Push roots in reverse so the first root is walked first.
            for (root in roots.asReversed()) {
                if (!root.isDirectory || !root.canRead()) {
                    rootAccessible = false
                    incomplete = true
                    continue
                }
                if (isIgnoredByMediaWalk(root.name)) continue
                if (File(root, ".nomedia").exists()) continue
                pendingDirectories.addLast(root)
            }
        }

        fun nextBatch(): Batch {
            if (finished) {
                return Batch(emptyList(), done = true, complete = false, rootAccessible = rootAccessible)
            }
            if (cancelled) {
                finished = true
                incomplete = true
                return Batch(emptyList(), done = true, complete = false, rootAccessible = rootAccessible)
            }
            initialize()
            val limit = batchSize.coerceAtLeast(1)
            val batch = ArrayList<File>(minOf(limit, 64))
            while (batch.size < limit) {
                val children = currentChildren
                if (children != null) {
                    if (currentChildIndex >= children.size) {
                        currentChildren = null
                        currentChildIndex = 0
                        continue
                    }
                    val child = children[currentChildIndex++]
                    if (isIgnoredByMediaWalk(child.name)) continue
                    if (child.isDirectory) {
                        pendingDirectories.addLast(child)
                        continue
                    }
                    if (!child.isFile) continue
                    if (!isDsdExtension(child.extension)) continue
                    val canonical = canonical(child.absolutePath)
                    if (seenNormalized.contains(canonical)) continue
                    if (!foundNormalized.add(canonical)) continue
                    batch.add(child)
                    continue
                }
                if (pendingDirectories.isEmpty()) break
                val dir = pendingDirectories.removeLast()
                if (isIgnoredByMediaWalk(dir.name)) continue
                if (File(dir, ".nomedia").exists()) continue
                val listed = try {
                    dir.listFiles()
                } catch (_: SecurityException) {
                    null
                }
                if (listed == null) {
                    incomplete = true
                    continue
                }
                currentChildren = listed
                currentChildIndex = 0
            }
            if (cancelled) {
                finished = true
                incomplete = true
                return Batch(emptyList(), done = true, complete = false, rootAccessible = rootAccessible)
            }
            if (currentChildren != null && currentChildIndex >= currentChildren!!.size) {
                currentChildren = null
                currentChildIndex = 0
            }
            val done = currentChildren == null && pendingDirectories.isEmpty()
            if (done) finished = true
            return Batch(
                files = batch,
                done = done,
                complete = !incomplete && !cancelled,
                rootAccessible = rootAccessible,
            )
        }
    }

    /**
     * Collects DSD files under [folderPaths] that are absent from [seenPaths]
     * (MediaStore-covered paths). Skips dotfiles, dot-directories and
     * `.nomedia` subtrees, mirroring MediaStore semantics so reconciliation
     * never resurrects intentionally hidden files.
     *
     * Kept for existing callers/tests; production paging uses [Walker].
     */
    fun findUnindexedDsdFiles(
        folderPaths: List<String>,
        seenPaths: Set<String>,
    ): List<File> {
        val missing = mutableListOf<File>()
        val walker = Walker(folderPaths, seenPaths)
        while (true) {
            val batch = walker.nextBatch()
            missing.addAll(batch.files)
            if (batch.done) break
        }
        return missing
    }
}
