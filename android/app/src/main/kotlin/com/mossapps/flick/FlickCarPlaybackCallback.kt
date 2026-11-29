package com.mossapps.flick

import android.content.Context
import android.os.Bundle
import android.provider.MediaStore
import android.support.v4.media.session.MediaSessionCompat

/** Car playback commands work before MusicNotificationService exists. */
internal open class FlickCarPlaybackCallback(private val context: Context) :
    MediaSessionCompat.Callback() {
    override fun onPlay() = command("resume")

    override fun onPlayFromMediaId(mediaId: String?, extras: Bundle?) {
        val parsed = CarMediaId.parse(mediaId) ?: return
        val args = mapOf("kind" to parsed.kind, "id" to parsed.id, "trackId" to parsed.trackId)
        command("play", args)
    }

    override fun onPlayFromSearch(query: String?, extras: Bundle?) {
        command(
            "playSearch",
            mapOf(
                "query" to query.orEmpty(),
                "focus" to extras?.getString(MediaStore.EXTRA_MEDIA_FOCUS),
                "title" to extras?.getString(MediaStore.EXTRA_MEDIA_TITLE),
                "artist" to extras?.getString(MediaStore.EXTRA_MEDIA_ARTIST),
                "album" to extras?.getString(MediaStore.EXTRA_MEDIA_ALBUM),
                "playlist" to extras?.getString(MediaStore.EXTRA_MEDIA_PLAYLIST),
                "genre" to extras?.getString(MediaStore.EXTRA_MEDIA_GENRE),
            ),
        )
    }

    protected fun command(method: String, args: Map<String, Any?>? = null) {
        if (BuildConfig.FLAVOR == "full") CarChannel.playback(context, method, args)
    }
}
