package com.mossapps.flick

/** One upcoming track as the MediaSession queue shows it. */
internal data class SessionQueueEntry(
    /** ID issued by Dart for this occurrence in the published queue. */
    val id: Long,
    val mediaId: String,
    val title: String,
    val subtitle: String?,
)

internal data class SessionQueue(
    val title: String,
    val entries: List<SessionQueueEntry>,
)

internal const val SESSION_QUEUE_LIMIT = 100
internal const val SESSION_QUEUE_DEFAULT_TITLE = "Up next"

/**
 * Reads the Dart `queue` answer: `{fromYou: [Track], fromContext: [Track], contextName?}`.
 * Malformed rows and repeated queue IDs are ignored.
 */
internal fun parseSessionQueue(raw: Any?, limit: Int = SESSION_QUEUE_LIMIT): SessionQueue {
    val map = raw as? Map<*, *> ?: return SessionQueue(SESSION_QUEUE_DEFAULT_TITLE, emptyList())
    val combined = listOf(map["fromYou"], map["fromContext"])
        .flatMap { (it as? List<*>) ?: emptyList() }

    val seen = mutableSetOf<Long>()
    val entries = combined.take(limit).mapNotNull { item ->
        val track = item as? Map<*, *> ?: return@mapNotNull null
        val queueId = carQueueId(track["queueId"]) ?: return@mapNotNull null
        val id = track["id"]?.toString()?.takeIf { it.isNotEmpty() }
            ?: return@mapNotNull null
        if (!seen.add(queueId)) return@mapNotNull null
        SessionQueueEntry(
            id = queueId,
            mediaId = id,
            title = (track["title"] as? String)?.takeIf { it.isNotBlank() } ?: "Unknown",
            subtitle = (track["artist"] as? String)?.takeIf { it.isNotBlank() },
        )
    }

    val title = (map["contextName"] as? String)?.takeIf { it.isNotBlank() }
        ?: SESSION_QUEUE_DEFAULT_TITLE
    return SessionQueue(title, entries)
}

internal fun carQueueId(raw: Any?): Long? = when (raw) {
    is Int -> raw.toLong()
    is Long -> raw
    else -> null
}?.takeIf { it > 0 }
