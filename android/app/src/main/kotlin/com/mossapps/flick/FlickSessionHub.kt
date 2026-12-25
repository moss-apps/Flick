package com.mossapps.flick

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.support.v4.media.session.MediaSessionCompat
import android.support.v4.media.session.PlaybackStateCompat
import java.util.concurrent.CopyOnWriteArrayList

/**
 * The full/canary flavors' session token must outlive MusicNotificationService.
 * A connected MediaBrowser cannot replace its token when the user stops playback.
 * Session ownership and car connections are managed on the main thread.
 */
object FlickSessionHub {
    fun interface Listener {
        /** Main thread. The listener can read [albumColor] on registration. */
        fun onChanged(albumColor: Int?)
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val listeners = CopyOnWriteArrayList<Listener>()
    private var carMediaSession: MediaSessionCompat? = null

    @Volatile
    var albumColor: Int? = null
        private set

    var carSessionCount = 0
        private set

    fun carConnected() {
        carSessionCount++
    }

    fun carDisconnected() {
        if (carSessionCount > 0) carSessionCount--
    }

    fun carSession(context: Context): MediaSessionCompat =
        carMediaSession ?: MediaSessionCompat(context.applicationContext, "FlickMusicSession").also {
            carMediaSession = it
            idle(context, it)
        }

    /** Leave a usable controller for the next car command without a foreground notification. */
    fun idle(context: Context, session: MediaSessionCompat) {
        session.isActive = false
        session.setMetadata(null)
        session.setQueue(null)
        session.setQueueTitle(null)
        session.setCallback(FlickCarPlaybackCallback(context.applicationContext))
        session.setPlaybackState(
            PlaybackStateCompat.Builder()
                .setActions(IDLE_ACTIONS)
                .setState(PlaybackStateCompat.STATE_NONE, 0, 0f)
                .build()
        )
    }

    const val IDLE_ACTIONS = PlaybackStateCompat.ACTION_PLAY or
        PlaybackStateCompat.ACTION_PLAY_FROM_MEDIA_ID or PlaybackStateCompat.ACTION_PLAY_FROM_SEARCH

    fun addListener(listener: Listener) {
        listeners.addIfAbsent(listener)
    }

    fun removeListener(listener: Listener) {
        listeners.remove(listener)
    }

    fun setAlbumColor(value: Int?) {
        if (albumColor == value) return
        albumColor = value
        notifyListeners()
    }

    private fun notifyListeners() {
        if (Looper.myLooper() === Looper.getMainLooper()) {
            dispatch()
        } else {
            mainHandler.post { dispatch() }
        }
    }

    private fun dispatch() {
        val currentColor = albumColor
        for (listener in listeners) {
            try {
                listener.onChanged(currentColor)
            } catch (t: Throwable) {
                android.util.Log.w("FlickSessionHub", "listener failed: ${t.message}", t)
            }
        }
    }
}
