package com.mossapps.flick

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.ResultReceiver
import android.support.v4.media.MediaDescriptionCompat
import android.support.v4.media.MediaMetadataCompat
import androidx.media.VolumeProviderCompat
import android.support.v4.media.session.MediaSessionCompat
import android.support.v4.media.session.PlaybackStateCompat
import androidx.core.app.NotificationCompat
import androidx.media.app.NotificationCompat as MediaNotificationCompat
import com.mossapps.flick.widgets.WidgetPrefs
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel

class MusicNotificationService : Service() {

    companion object {
        const val CHANNEL_ID = "flick_music_channel"
        const val NOTIFICATION_ID = 1001
        const val ACTION_PLAY_PAUSE = "com.mossapps.flick.PLAY_PAUSE"
        const val ACTION_NEXT = "com.mossapps.flick.NEXT"
        const val ACTION_PREVIOUS = "com.mossapps.flick.PREVIOUS"
        const val ACTION_STOP = "com.mossapps.flick.STOP"
        const val ACTION_SHUFFLE = "com.mossapps.flick.SHUFFLE"
        const val ACTION_FAVORITE = "com.mossapps.flick.FAVORITE"
        const val ACTION_REPEAT = "com.mossapps.flick.REPEAT"
        const val ACTION_DISCONNECT_CAST = "com.mossapps.flick.DISCONNECT_CAST"

        internal const val ACTION_PREPARE_CAR_PLAYBACK = "com.mossapps.flick.PREPARE_CAR_PLAYBACK"
        internal const val EXTRA_PREPARATION_REPLY = "preparationReply"
        private const val PLAYER_CHANNEL = "com.mossapps.flick/player"

        private var foregroundService: MusicNotificationService? = null
        private var nextPreparationId = 0
        internal val hasForegroundService: Boolean get() = foregroundService != null

        internal fun finishCarPlayback(id: Int, started: Boolean) {
            foregroundService?.finishPreparation(id, started)
        }
    }

    private lateinit var mediaSession: MediaSessionCompat
    private lateinit var notificationManager: NotificationManager
    private var methodChannel: MethodChannel? = null
    private var isForegroundServiceStarted = false
    private var preparationId = 0
    private var playbackWakeLock: PlaybackWakeLock? = null

    private var currentTitle: String = "Unknown"
    private var currentArtist: String = "Unknown Artist"
    private var currentAlbumArtPath: String? = null
    private var currentAlbum: String = ""
    private var currentMediaId: String = ""
    private var currentLoopMode: String = LoopMode.OFF
    private var isPlaying: Boolean = false
    private var currentDuration: Long = 0
    private var currentPosition: Long = 0
    private var isShuffleMode: Boolean = false
    private var isFavorite: Boolean = false
    private var currentColor: Int? = null
    private var isCasting: Boolean = false
    private var castDeviceName: String? = null
    private var castVolumePercent: Int = 70
    private var castVolumeProvider: VolumeProviderCompat? = null
    private var dacVolumeProvider: VolumeProviderCompat? = null
    private var dacVolumeProviderGeneration: Long? = null
    private val dacVolumeListener: () -> Unit = ::syncVolumeRouting

    private var cachedAlbumArt: Bitmap? = null
    private var cachedAlbumArtPath: String? = null

    private var floatingOverlay: FloatingPlayerOverlay? = null

    // The session queue mirrors Dart's upcoming queue for car hosts. One request
    // at a time; a change that arrives meanwhile triggers one more afterwards.
    private var queueRequestInFlight = false
    private var queueRefreshPending = false
    private var lastPublishedQueue: SessionQueue? = null
    private var isDestroyed = false
    private val carChangeListener: (String) -> Unit = { what ->
        if (what == "queue" || what == "track") refreshSessionQueue()
    }

    private val actionReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            android.util.Log.d("MusicNotification", "Received action: ${intent?.action}")
            when (intent?.action) {
                ACTION_PLAY_PAUSE -> {
                    android.util.Log.d("MusicNotification", "Play/Pause tapped. Current isPlaying=$isPlaying")
                    sendCommandToFlutter("togglePlayPause")
                    isPlaying = !isPlaying
                    val notification = buildNotification()
                    notificationManager.notify(NOTIFICATION_ID, notification)
                    updateWakeLock()
                    android.util.Log.d("MusicNotification", "Optimistically updated to isPlaying=$isPlaying")
                }
                ACTION_NEXT -> {
                    android.util.Log.d("MusicNotification", "Next action triggered")
                    sendCommandToFlutter("next")
                }
                ACTION_PREVIOUS -> {
                    android.util.Log.d("MusicNotification", "Previous action triggered")
                    sendCommandToFlutter("previous")
                }
                ACTION_STOP -> {
                    android.util.Log.d("MusicNotification", "Stop action triggered")
                    sendCommandToFlutter("stop")
                    isPlaying = false
                    val notification = buildNotification()
                    notificationManager.notify(NOTIFICATION_ID, notification)
                    updateWakeLock()
                }
                ACTION_SHUFFLE -> {
                    android.util.Log.d("MusicNotification", "Shuffle action triggered")
                    isShuffleMode = !isShuffleMode
                    sendCommandToFlutter("toggleShuffle")
                    val notification = buildNotification()
                    notificationManager.notify(NOTIFICATION_ID, notification)
                }
                ACTION_FAVORITE -> {
                    android.util.Log.d("MusicNotification", "Favorite action triggered")
                    isFavorite = !isFavorite
                    sendCommandToFlutter("toggleFavorite")
                    val notification = buildNotification()
                    notificationManager.notify(NOTIFICATION_ID, notification)
                }
                ACTION_DISCONNECT_CAST -> {
                    android.util.Log.d("MusicNotification", "Disconnect cast action triggered")
                    sendCommandToFlutter("disconnectCast")
                }
            }
        }
    }

    private val noisyReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action == AudioManager.ACTION_AUDIO_BECOMING_NOISY) {
                // ponytail: audio is on the TV while casting — headphone unplug
                // says nothing about remote playback.
                if (isCasting) {
                    android.util.Log.d(
                        "MusicNotification",
                        "ACTION_AUDIO_BECOMING_NOISY ignored while casting"
                    )
                    return
                }
                if (isPauseOnDisconnectEnabled()) {
                    android.util.Log.d(
                        "MusicNotification",
                        "ACTION_AUDIO_BECOMING_NOISY → pause"
                    )
                    sendCommandToFlutter("pause")
                } else {
                    android.util.Log.d(
                        "MusicNotification",
                        "[AudioFocus] ACTION_AUDIO_BECOMING_NOISY observed; pause-on-disconnect disabled"
                    )
                }
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        createNotificationChannel()
        setupMediaSession()
        DacVolumeKeys.onChange = dacVolumeListener

        val filter = IntentFilter().apply {
            addAction(ACTION_PLAY_PAUSE)
            addAction(ACTION_NEXT)
            addAction(ACTION_PREVIOUS)
            addAction(ACTION_STOP)
            addAction(ACTION_SHUFFLE)
            addAction(ACTION_FAVORITE)
            addAction(ACTION_DISCONNECT_CAST)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            registerReceiver(actionReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(actionReceiver, filter)
        }

        val noisyFilter = IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            registerReceiver(noisyReceiver, noisyFilter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(noisyReceiver, noisyFilter)
        }

        FlutterEngineCache.getInstance().get("main_engine")?.let { engine ->
            methodChannel = MethodChannel(engine.dartExecutor.binaryMessenger, PLAYER_CHANNEL)
        }

        if (BuildConfig.FLAVOR == "full") CarChannel.addListener(carChangeListener)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_PREPARE_CAR_PLAYBACK) {
            prepareCarPlayback(intent)
            return START_NOT_STICKY
        }
        intent?.let {
            if (it.hasExtra("title")) currentTitle = it.getStringExtra("title") ?: "Unknown"
            if (it.hasExtra("artist")) currentArtist = it.getStringExtra("artist") ?: "Unknown Artist"
            if (it.hasExtra("albumArtPath")) currentAlbumArtPath = it.getStringExtra("albumArtPath")
            if (it.hasExtra("album")) currentAlbum = it.getStringExtra("album") ?: ""
            if (it.hasExtra("mediaId")) currentMediaId = it.getStringExtra("mediaId") ?: ""
            if (it.hasExtra("loopMode")) currentLoopMode = LoopMode.normalize(it.getStringExtra("loopMode"))
            if (it.hasExtra("isPlaying")) isPlaying = it.getBooleanExtra("isPlaying", false)
            if (it.hasExtra("duration")) {
                currentDuration = it.getLongExtra("duration", -1L).takeIf { v -> v != -1L }
                    ?: it.getIntExtra("duration", 0).toLong()
            }
            if (it.hasExtra("position")) {
                currentPosition = it.getLongExtra("position", -1L).takeIf { v -> v != -1L }
                    ?: it.getIntExtra("position", 0).toLong()
            }
            if (it.hasExtra("isShuffle")) isShuffleMode = it.getBooleanExtra("isShuffle", false)
            if (it.hasExtra("isFavorite")) isFavorite = it.getBooleanExtra("isFavorite", false)
            if (it.hasExtra("color")) {
                currentColor = it.getIntExtra("color", 0)
                FlickSessionHub.setAlbumColor(currentColor)
            }
            if (it.hasExtra("isCasting")) isCasting = it.getBooleanExtra("isCasting", false)
            if (it.hasExtra("castDeviceName")) castDeviceName = it.getStringExtra("castDeviceName")
            if (it.hasExtra("castVolume")) {
                castVolumePercent = it.getIntExtra("castVolume", 70).coerceIn(0, 100)
            }
            it.getStringExtra("floating")?.let { action ->
                when (action) {
                    "show" -> showFloatingOverlay()
                    "hide" -> hideFloatingOverlay()
                }
            }
        }

        if (floatingOverlay?.shown == true) {
            floatingOverlay?.update(
                currentTitle, currentArtist, getAlbumArtBitmap(), isPlaying,
                currentDuration, currentPosition
            )
        }

        syncAudioFocusState()
        syncVolumeRouting()

        val notification = buildNotification()

        if (!isForegroundServiceStarted) {
            android.util.Log.d("MusicNotification", "Starting foreground service: isPlaying=$isPlaying")
            startForeground(NOTIFICATION_ID, notification)
            isForegroundServiceStarted = true
            foregroundService = this
            // Dart may have changed the queue before this session existed.
            if (BuildConfig.FLAVOR == "full") refreshSessionQueue()
        } else {
            android.util.Log.d("MusicNotification", "Updating notification: isPlaying=$isPlaying, position=$currentPosition, duration=$currentDuration")
            notificationManager.notify(NOTIFICATION_ID, notification)
        }
        if (isPlaying) preparationId = 0

        updateWakeLock()

        return START_NOT_STICKY
    }

    private fun prepareCarPlayback(intent: Intent) {
        @Suppress("DEPRECATION")
        val reply = intent.getParcelableExtra<ResultReceiver>(EXTRA_PREPARATION_REPLY)
        if (isForegroundServiceStarted) {
            reply?.send(0, null)
            return
        }
        try {
            val notification = NotificationCompat.Builder(this, CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(intent.getStringExtra("title"))
                .setCategory(NotificationCompat.CATEGORY_TRANSPORT)
                .setOngoing(true)
                .build()
            startForeground(NOTIFICATION_ID, notification)
            isForegroundServiceStarted = true
            foregroundService = this
            val id = ++nextPreparationId
            preparationId = id
            reply?.send(id, null)
            // Clean up if the engine goes away before acknowledging preparation.
            Handler(mainLooper).postDelayed({ finishPreparation(id, false) }, 45_000L)
            refreshSessionQueue()
        } catch (e: Exception) {
            android.util.Log.w("MusicNotification", "Car playback could not enter the foreground", e)
            reply?.send(-1, null)
            stopSelf()
        }
    }

    private fun finishPreparation(id: Int, started: Boolean) {
        if (id != preparationId || id == 0 || isDestroyed) return
        preparationId = 0
        if (!started && !isPlaying) {
            stopForeground(STOP_FOREGROUND_REMOVE)
            foregroundService = null
            isForegroundServiceStarted = false
            stopSelf()
        }
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        super.onTaskRemoved(rootIntent)
        if (FlickSessionHub.carSessionCount > 0) {
            android.util.Log.d("MusicNotification", "Task removed but a car session is bound; staying alive")
            return
        }
        if (isKeepPlayingOnQuit() && isPlaying) {
            android.util.Log.d("MusicNotification", "Task removed but keep-playing enabled; staying alive")
            return
        }
        if (NetworkDownloadBackground.hasActiveDownloads) {
            android.util.Log.d("MusicNotification", "Task removed but downloads are active; staying alive")
            return
        }
        if (NetworkSyncBackground.hasActiveSync) {
            android.util.Log.d("MusicNotification", "Task removed but scheduled sync is active; staying alive")
            return
        }
        android.util.Log.d("MusicNotification", "Task removed, shutting down app process")
        shutdownForTaskRemoval()
    }

    private fun isKeepPlayingOnQuit(): Boolean {
        return try {
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            prefs.getBoolean("flutter.app_keep_playing_on_quit", false)
        } catch (e: Exception) {
            false
        }
    }

    private fun isPauseOnDisconnectEnabled(): Boolean {
        return try {
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            prefs.getBoolean("flutter.app_pause_on_bluetooth_disconnect", true)
        } catch (e: Exception) {
            true
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        super.onDestroy()
        isDestroyed = true
        if (foregroundService === this) foregroundService = null
        CarChannel.removeListener(carChangeListener)
        FlickSessionHub.setAlbumColor(null)
        try {
            unregisterReceiver(actionReceiver)
        } catch (e: Exception) {
        }
        try {
            unregisterReceiver(noisyReceiver)
        } catch (e: Exception) {
        }
        releaseWakeLock()
        if (DacVolumeKeys.onChange === dacVolumeListener) DacVolumeKeys.onChange = null
        detachCastVolume()
        detachDacVolume()
        if (BuildConfig.FLAVOR == "full") {
            FlickSessionHub.idle(applicationContext, mediaSession)
        } else {
            mediaSession.release()
        }
        isForegroundServiceStarted = false
        hideFloatingOverlay()
    }

    private fun shutdownForTaskRemoval() {
        // Playback dies with the process; mirror that on home-screen widgets so the
        // play/pause icon can't stay stuck on "playing" after the app is killed.
        try {
            WidgetPrefs.get(this).edit().putBoolean(WidgetPrefs.KEY_IS_PLAYING, false).apply()
            WidgetPrefs.updateAllWidgets(this)
        } catch (_: Exception) {
        }

        try {
            if (isForegroundServiceStarted) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            }
        } catch (_: Exception) {
        }

        releaseWakeLock()

        try {
            FlutterEngineCache.getInstance().remove("main_engine")
        } catch (_: Exception) {
        }

        stopSelf()

        Handler(Looper.getMainLooper()).post {
            android.os.Process.killProcess(android.os.Process.myPid())
        }
    }

    private fun getAlbumArtBitmap(): Bitmap? {
        val path = currentAlbumArtPath
        if (path.isNullOrEmpty()) {
            cachedAlbumArt = null
            cachedAlbumArtPath = null
            return null
        }
        if (path == cachedAlbumArtPath && cachedAlbumArt != null) {
            return cachedAlbumArt
        }
        return try {
            val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(path, options)
            val maxDim = maxOf(options.outWidth, options.outHeight)
            var sampleSize = 1
            while (maxDim / sampleSize > 512) {
                sampleSize *= 2
            }
            val decodeOptions = BitmapFactory.Options().apply {
                inSampleSize = sampleSize
                inPreferredConfig = Bitmap.Config.ARGB_8888
            }
            val bitmap = BitmapFactory.decodeFile(path, decodeOptions)
            if (bitmap != null) {
                cachedAlbumArt = bitmap
                cachedAlbumArtPath = path
            }
            bitmap
        } catch (e: Exception) {
            android.util.Log.w("MusicNotification", "Failed to decode album art: ${e.message}")
            cachedAlbumArt
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Music Playback",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shows currently playing song with playback controls"
                setShowBadge(false)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            notificationManager.createNotificationChannel(channel)
        }
    }

    private fun setupMediaSession() {
        mediaSession = if (BuildConfig.FLAVOR == "full") {
            FlickSessionHub.carSession(applicationContext)
        } else {
            MediaSessionCompat(this, "FlickMusicSession")
        }
        mediaSession.apply {
            @Suppress("DEPRECATION")
            setFlags(
                MediaSessionCompat.FLAG_HANDLES_MEDIA_BUTTONS or
                MediaSessionCompat.FLAG_HANDLES_TRANSPORT_CONTROLS
            )

            setCallback(object : FlickCarPlaybackCallback(applicationContext) {
                override fun onPlay() { sendCommandToFlutter("play") }
                override fun onPause() { sendCommandToFlutter("pause") }
                override fun onSkipToNext() { sendCommandToFlutter("next") }
                override fun onSkipToPrevious() { sendCommandToFlutter("previous") }
                override fun onStop() {
                    sendCommandToFlutter("stop")
                }
                override fun onSeekTo(pos: Long) {
                    sendCommandToFlutter("seek", mapOf("position" to pos))
                }
                override fun onSetShuffleMode(shuffleMode: Int) {
                    if (BuildConfig.FLAVOR == "full") {
                        command("setShuffle", mapOf("enabled" to (shuffleMode != PlaybackStateCompat.SHUFFLE_MODE_NONE)))
                    } else {
                        sendCommandToFlutter("toggleShuffle")
                    }
                }
                override fun onSetRepeatMode(repeatMode: Int) {
                    val mode = LoopMode.fromRepeatMode(repeatMode)
                    if (BuildConfig.FLAVOR == "full") {
                        command("setRepeat", mapOf("mode" to mode))
                    } else {
                        repeat(LoopMode.togglesToReach(currentLoopMode, mode)) {
                            sendCommandToFlutter("toggleLoop")
                        }
                    }
                }
                override fun onSkipToQueueItem(id: Long) {
                    if (id > 0) command("jump", mapOf("queueId" to id))
                }
                override fun onCustomAction(action: String?, extras: android.os.Bundle?) {
                    android.util.Log.d("MusicNotification", "Custom action received: $action")
                    when (action) {
                        ACTION_SHUFFLE -> {
                            isShuffleMode = !isShuffleMode
                            sendCommandToFlutter("toggleShuffle")
                            updatePlaybackState()
                            val notification = buildNotification()
                            notificationManager.notify(NOTIFICATION_ID, notification)
                        }
                        ACTION_FAVORITE -> {
                            isFavorite = !isFavorite
                            sendCommandToFlutter("toggleFavorite")
                            updatePlaybackState()
                            val notification = buildNotification()
                            notificationManager.notify(NOTIFICATION_ID, notification)
                        }
                        ACTION_REPEAT -> {
                            // Dart answers with the new loopMode, which redraws the action.
                            sendCommandToFlutter("toggleLoop")
                        }
                    }
                }
            })

            isActive = true
        }

        updateMediaSessionMetadata()
        updatePlaybackState()
    }

    private fun updateMediaSessionMetadata() {
        val metadata = MediaMetadataCompat.Builder()
            .putString(MediaMetadataCompat.METADATA_KEY_TITLE, currentTitle)
            .putString(MediaMetadataCompat.METADATA_KEY_ARTIST, currentArtist)
            .putLong(MediaMetadataCompat.METADATA_KEY_DURATION, currentDuration)

        if (currentAlbum.isNotEmpty()) {
            metadata.putString(MediaMetadataCompat.METADATA_KEY_ALBUM, currentAlbum)
        }
        if (currentMediaId.isNotEmpty()) {
            metadata.putString(MediaMetadataCompat.METADATA_KEY_MEDIA_ID, currentMediaId)
        }
        getAlbumArtBitmap()?.let { bitmap ->
            metadata.putBitmap(MediaMetadataCompat.METADATA_KEY_ALBUM_ART, bitmap)
        }

        mediaSession.setMetadata(metadata.build())
    }

    private fun updatePlaybackState() {
        val state = if (isPlaying) PlaybackStateCompat.STATE_PLAYING
                    else PlaybackStateCompat.STATE_PAUSED
        val playbackSpeed = if (isPlaying) 1.0f else 0.0f

        mediaSession.setShuffleMode(
            if (isShuffleMode) PlaybackStateCompat.SHUFFLE_MODE_ALL
            else PlaybackStateCompat.SHUFFLE_MODE_NONE
        )
        mediaSession.setRepeatMode(LoopMode.toRepeatMode(currentLoopMode))

        val carActions = if (BuildConfig.FLAVOR == "full") {
            FlickSessionHub.IDLE_ACTIONS or PlaybackStateCompat.ACTION_SKIP_TO_QUEUE_ITEM
        } else {
            0L
        }
        val stateBuilder = PlaybackStateCompat.Builder()
            .setActions(
                PlaybackStateCompat.ACTION_PLAY or
                PlaybackStateCompat.ACTION_PAUSE or
                PlaybackStateCompat.ACTION_PLAY_PAUSE or
                PlaybackStateCompat.ACTION_SKIP_TO_NEXT or
                PlaybackStateCompat.ACTION_SKIP_TO_PREVIOUS or
                PlaybackStateCompat.ACTION_STOP or
                PlaybackStateCompat.ACTION_SEEK_TO or
                PlaybackStateCompat.ACTION_SET_SHUFFLE_MODE or
                PlaybackStateCompat.ACTION_SET_REPEAT_MODE or carActions
            )
            .setState(state, currentPosition, playbackSpeed, android.os.SystemClock.elapsedRealtime())

        // Always present: car hosts read them below TIRAMISU too, and they are
        // harmless to the notification, which draws its own buttons there.
        val shuffleIcon = if (isShuffleMode) R.drawable.ic_shuffle_on else R.drawable.ic_shuffle
        val shuffleTitle = if (isShuffleMode) "Shuffle On" else "Shuffle Off"

        stateBuilder.addCustomAction(
            PlaybackStateCompat.CustomAction.Builder(
                ACTION_SHUFFLE,
                shuffleTitle,
                shuffleIcon
            ).build()
        )

        val repeatIcon = when (LoopMode.normalize(currentLoopMode)) {
            LoopMode.ALL -> R.drawable.ic_repeat_on
            LoopMode.ONE -> R.drawable.ic_repeat_one
            else -> R.drawable.ic_repeat
        }

        stateBuilder.addCustomAction(
            PlaybackStateCompat.CustomAction.Builder(
                ACTION_REPEAT,
                LoopMode.title(currentLoopMode),
                repeatIcon
            ).build()
        )

        val favoriteIcon = if (isFavorite) R.drawable.ic_favorite else R.drawable.ic_favorite_border
        val favoriteTitle = if (isFavorite) "Unfavorite" else "Favorite"

        stateBuilder.addCustomAction(
            PlaybackStateCompat.CustomAction.Builder(
                ACTION_FAVORITE,
                favoriteTitle,
                favoriteIcon
            ).build()
        )

        mediaSession.setPlaybackState(stateBuilder.build())
    }

    private fun updateWakeLock() {
        val controller = playbackWakeLock() ?: run {
            android.util.Log.w("MusicNotification", "[WakeLock] PowerManager unavailable")
            return
        }
        controller.update(isPlaying)
    }

    private fun releaseWakeLock() {
        playbackWakeLock?.release()
        playbackWakeLock = null
    }

    private fun playbackWakeLock(): PlaybackWakeLock? {
        playbackWakeLock?.let { return it }
        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return null
        val handle = object : PlaybackWakeLockHandle {
            private var lock: PowerManager.WakeLock? = null

            override val isHeld: Boolean
                get() = lock?.isHeld == true

            override fun acquire(timeoutMillis: Long) {
                val wakeLock = lock ?: pm.newWakeLock(
                    PowerManager.PARTIAL_WAKE_LOCK,
                    "Flick:audio_playback"
                ).apply {
                    setReferenceCounted(false)
                }.also { lock = it }
                wakeLock.acquire(timeoutMillis)
            }

            override fun renew(timeoutMillis: Long) {
                val wakeLock = lock
                if (wakeLock == null) {
                    acquire(timeoutMillis)
                } else {
                    // Non-reference-counted acquire() refreshes the timeout.
                    wakeLock.acquire(timeoutMillis)
                }
            }

            override fun release() {
                val wakeLock = lock
                if (wakeLock?.isHeld == true) wakeLock.release()
            }
        }
        val handler = Handler(Looper.getMainLooper())
        val controller = PlaybackWakeLock(
            handle = handle,
            scheduleRenewal = { delayMillis, action ->
                val runnable = Runnable { action() }
                handler.postDelayed(runnable, delayMillis)
                object : WakeLockRenewal {
                    override fun cancel() {
                        handler.removeCallbacks(runnable)
                    }
                }
            },
            log = { message ->
                android.util.Log.d("MusicNotification", "[WakeLock] $message")
            },
        )
        playbackWakeLock = controller
        return controller
    }

    private fun syncAudioFocusState() {
        android.util.Log.d(
            "MusicNotification",
            "[AudioFocus] Notification service defers focus ownership to the active playback engine (isPlaying=$isPlaying)"
        )
    }

    // ponytail: setPlaybackToRemote is what flips the system volume panel to the
    // cast target (TV icon, remote slider, hardware keys forwarded to us).
    // Route descriptor publishing alone doesn't do that.
    //
    // The session has one remote volume, so the cast target and the DAC share it
    // through sessionVolumeRoute(): cast wins, and the DAC (hardware volume
    // authority on direct USB) only gets the panel and the background volume
    // keys when nothing is being cast. Each attach replaces the other provider.
    private fun syncVolumeRouting() {
        val dac = DacVolumeKeys.state
        when (sessionVolumeRoute(isCasting, dac != null)) {
            SessionVolumeRoute.CAST -> {
                dacVolumeProvider = null
                dacVolumeProviderGeneration = null
                if (castVolumeProvider == null) attachCastVolume()
                castVolumeProvider?.setCurrentVolume(castVolumePercent)
            }
            SessionVolumeRoute.DAC -> if (dac != null) {
                castVolumeProvider = null
                if (dacVolumeProviderGeneration != dac.generation) attachDacVolume(dac)
                dacVolumeProvider?.let {
                    if (it.currentVolume != dac.percent) it.setCurrentVolume(dac.percent)
                }
            }
            SessionVolumeRoute.LOCAL -> {
                detachCastVolume()
                detachDacVolume()
            }
        }
    }

    private fun attachCastVolume() {
        val provider = object : VolumeProviderCompat(
            VOLUME_CONTROL_ABSOLUTE,
            100,
            castVolumePercent
        ) {
            override fun onSetVolumeTo(volumeIndex: Int) {
                sendCastVolume { volumeIndex }
            }

            override fun onAdjustVolume(direction: Int) {
                sendCastVolume { castVolumePercent + direction * 10 }
            }

            private fun sendCastVolume(level: () -> Int) {
                val provider = this
                android.os.Handler(mainLooper).post {
                    if (!isCasting || castVolumeProvider !== provider) return@post
                    castVolumePercent = level().coerceIn(0, 100)
                    sendCommandToFlutter("setCastVolume", mapOf("volume" to castVolumePercent / 100.0)) {
                        isCasting && castVolumeProvider === provider
                    }
                }
            }
        }
        castVolumeProvider = provider
        mediaSession.setPlaybackToRemote(provider)
        android.util.Log.d("MusicNotification", "[Cast] MediaSession → remote volume (${castDeviceName ?: "unknown"})")
    }

    private fun detachCastVolume() {
        if (castVolumeProvider == null) return
        mediaSession.setPlaybackToLocal(AudioManager.STREAM_MUSIC)
        castVolumeProvider = null
        android.util.Log.d("MusicNotification", "[Cast] MediaSession → local volume")
    }

    // The DAC's own volume (UAC feature unit) is the only thing that changes
    // the level over direct USB, so the panel and the volume keys must reach it
    // rather than STREAM_MUSIC. Requests go to Dart, which owns the safety gates.
    private fun attachDacVolume(dac: DacVolumeState) {
        val provider = object : VolumeProviderCompat(
            VOLUME_CONTROL_ABSOLUTE,
            100,
            dac.percent
        ) {
            override fun onSetVolumeTo(volumeIndex: Int) {
                sendDacCommand("setDacVolume", "volume", volumeIndex.coerceIn(0, 100) / 100.0)
            }

            override fun onAdjustVolume(direction: Int) {
                val step = remoteVolumeAdjustStep(direction)
                if (step != 0) sendDacCommand("adjustDacVolume", "direction", step)
            }

            private fun sendDacCommand(command: String, key: String, value: Number) {
                sendCommandToFlutter(command, mapOf(key to value, "generation" to dac.generation)) {
                    !isCasting && dacVolumeProvider === this && DacVolumeKeys.state?.generation == dac.generation
                }
            }
        }
        dacVolumeProvider = provider
        dacVolumeProviderGeneration = dac.generation
        mediaSession.setPlaybackToRemote(provider)
        android.util.Log.d("MusicNotification", "[DAC] MediaSession → DAC volume")
    }

    private fun detachDacVolume() {
        if (dacVolumeProvider == null) return
        mediaSession.setPlaybackToLocal(AudioManager.STREAM_MUSIC)
        dacVolumeProvider = null
        dacVolumeProviderGeneration = null
        android.util.Log.d("MusicNotification", "[DAC] MediaSession → local volume")
    }

    private fun buildNotification(): Notification {
        updateMediaSessionMetadata()
        updatePlaybackState()

        val contentIntent = packageManager.getLaunchIntentForPackage(packageName)?.let { intent ->
            intent.addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            PendingIntent.getActivity(
                this, 0, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        val albumArt: Bitmap? = getAlbumArtBitmap()

        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle(currentTitle)
            .setContentText(currentArtist)
            .setSubText(
                if (isCasting) "Casting to ${castDeviceName ?: "device"}"
                else "${formatTime(currentPosition)} / ${formatTime(currentDuration)}"
            )
            .setSmallIcon(R.drawable.ic_notification)
            .setLargeIcon(albumArt)
            .setContentIntent(contentIntent)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setShowWhen(false)
            .setOngoing(true)

        currentColor?.let { color ->
            builder.setColor(color)
            builder.setColorized(true)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val playPauseIntent = pendingBroadcast(100, ACTION_PLAY_PAUSE)
            val prevIntent = pendingBroadcast(101, ACTION_PREVIOUS)
            val nextIntent = pendingBroadcast(102, ACTION_NEXT)

            val playPauseIcon = if (isPlaying) R.drawable.ic_pause else R.drawable.ic_play
            val playPauseText = if (isPlaying) "Pause" else "Play"

            if (isCasting) {
                val disconnectIntent = pendingBroadcast(105, ACTION_DISCONNECT_CAST)
                builder
                    .addAction(R.drawable.ic_previous, "Previous", prevIntent)
                    .addAction(playPauseIcon, playPauseText, playPauseIntent)
                    .addAction(R.drawable.ic_cast, "Disconnect", disconnectIntent)
                    .setStyle(
                        MediaNotificationCompat.MediaStyle()
                            .setMediaSession(mediaSession.sessionToken)
                            .setShowActionsInCompactView(0, 1, 2)
                            .setShowCancelButton(true)
                    )
            } else {
                builder
                    .addAction(R.drawable.ic_previous, "Previous", prevIntent)
                    .addAction(playPauseIcon, playPauseText, playPauseIntent)
                    .addAction(R.drawable.ic_next, "Next", nextIntent)
                    .setStyle(
                        MediaNotificationCompat.MediaStyle()
                            .setMediaSession(mediaSession.sessionToken)
                            .setShowActionsInCompactView(0, 1, 2)
                            .setShowCancelButton(true)
                    )
            }
        } else {
            val playPauseIntent = pendingBroadcast(100, ACTION_PLAY_PAUSE)
            val prevIntent = pendingBroadcast(101, ACTION_PREVIOUS)
            val nextIntent = pendingBroadcast(102, ACTION_NEXT)
            val favoriteIntent = pendingBroadcast(103, ACTION_FAVORITE)
            val shuffleIntent = pendingBroadcast(104, ACTION_SHUFFLE)

            val playPauseIcon = if (isPlaying) R.drawable.ic_pause else R.drawable.ic_play
            val playPauseText = if (isPlaying) "Pause" else "Play"
            val favoriteIcon = if (isFavorite) R.drawable.ic_favorite else R.drawable.ic_favorite_border
            val favoriteText = if (isFavorite) "Unfavorite" else "Favorite"
            val shuffleIcon = if (isShuffleMode) R.drawable.ic_shuffle_on else R.drawable.ic_shuffle
            val shuffleText = if (isShuffleMode) "Shuffle On" else "Shuffle Off"

            if (isCasting) {
                val disconnectIntent = pendingBroadcast(105, ACTION_DISCONNECT_CAST)
                builder
                    .addAction(R.drawable.ic_previous, "Previous", prevIntent)
                    .addAction(playPauseIcon, playPauseText, playPauseIntent)
                    .addAction(R.drawable.ic_next, "Next", nextIntent)
                    .addAction(R.drawable.ic_cast, "Disconnect", disconnectIntent)
                    .setStyle(
                        MediaNotificationCompat.MediaStyle()
                            .setMediaSession(mediaSession.sessionToken)
                            .setShowActionsInCompactView(0, 1, 2)
                            .setShowCancelButton(true)
                    )
            } else {
                builder
                    .addAction(R.drawable.ic_previous, "Previous", prevIntent)
                    .addAction(playPauseIcon, playPauseText, playPauseIntent)
                    .addAction(R.drawable.ic_next, "Next", nextIntent)
                    .addAction(shuffleIcon, shuffleText, shuffleIntent)
                    .addAction(favoriteIcon, favoriteText, favoriteIntent)
                    .setStyle(
                        MediaNotificationCompat.MediaStyle()
                            .setMediaSession(mediaSession.sessionToken)
                            .setShowActionsInCompactView(0, 1, 2)
                            .setShowCancelButton(true)
                    )
            }
        }

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q && currentDuration > 0) {
            val progress = ((currentPosition.toFloat() / currentDuration.toFloat()) * 100).toInt()
            builder.setProgress(100, progress, false)
        }

        return builder.build()
    }

    private fun pendingBroadcast(requestCode: Int, action: String): PendingIntent =
        PendingIntent.getBroadcast(
            this,
            requestCode,
            Intent(action).apply { setPackage(packageName) },
            PendingIntent.FLAG_CANCEL_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

    private fun formatTime(millis: Long): String {
        val seconds = (millis / 1000).toInt()
        return String.format("%d:%02d", seconds / 60, seconds % 60)
    }

    fun updateNotification(
        title: String?, artist: String?, albumArtPath: String?,
        playing: Boolean?, duration: Long?, position: Long?,
        shuffle: Boolean?, favorite: Boolean?, color: Int? = null,
        casting: Boolean? = null, castName: String? = null, castVolume: Int? = null
    ) {
        title?.let { currentTitle = it }
        artist?.let { currentArtist = it }
        albumArtPath?.let { currentAlbumArtPath = it }
        playing?.let { isPlaying = it }
        duration?.let { currentDuration = it }
        position?.let { currentPosition = it }
        shuffle?.let { isShuffleMode = it }
        favorite?.let { isFavorite = it }
        color?.let {
            currentColor = it
            FlickSessionHub.setAlbumColor(it)
        }
        casting?.let { isCasting = it }
        castName?.let { castDeviceName = it }
        castVolume?.let { castVolumePercent = it.coerceIn(0, 100) }

        val notification = buildNotification()
        notificationManager.notify(NOTIFICATION_ID, notification)
    }

    private fun showFloatingOverlay() {
        if (floatingOverlay == null) {
            floatingOverlay = FloatingPlayerOverlay(applicationContext)
        }
        floatingOverlay?.show(currentTitle, currentArtist, getAlbumArtBitmap(), isPlaying, currentDuration, currentPosition)
    }

    private fun hideFloatingOverlay() {
        floatingOverlay?.hide()
    }

    private fun refreshSessionQueue() {
        if (isDestroyed) return
        if (queueRequestInFlight) {
            queueRefreshPending = true
            return
        }
        queueRequestInFlight = true
        CarChannel.invoke(applicationContext, "queue", mapOf("limit" to SESSION_QUEUE_LIMIT)) { result ->
            queueRequestInFlight = false
            if (isDestroyed) return@invoke
            result.onSuccess { publishSessionQueue(parseSessionQueue(it)) }
                .onFailure {
                    android.util.Log.w("MusicNotification", "Session queue not refreshed: ${it.message}")
                }
            if (queueRefreshPending) {
                queueRefreshPending = false
                refreshSessionQueue()
            }
        }
    }

    private fun publishSessionQueue(queue: SessionQueue) {
        if (queue == lastPublishedQueue) return
        lastPublishedQueue = queue
        val items = queue.entries.map { entry ->
            val description = MediaDescriptionCompat.Builder()
                .setMediaId(entry.mediaId)
                .setTitle(entry.title)
                .setSubtitle(entry.subtitle)
                .build()
            MediaSessionCompat.QueueItem(description, entry.id)
        }
        mediaSession.setQueue(items.ifEmpty { null })
        mediaSession.setQueueTitle(queue.title)
    }

    private fun sendCommandToFlutter(
        command: String,
        args: Map<String, Any>? = null,
        shouldSend: () -> Boolean = { true },
    ) {
        android.os.Handler(mainLooper).post {
            if (!shouldSend()) return@post
            try {
                if (methodChannel == null) {
                    android.util.Log.w("MusicNotification", "Method channel null, reconnecting…")
                    FlutterEngineCache.getInstance().get("main_engine")?.let { engine ->
                        methodChannel = MethodChannel(engine.dartExecutor.binaryMessenger, PLAYER_CHANNEL)
                        android.util.Log.d("MusicNotification", "Method channel reconnected")
                    } ?: android.util.Log.e("MusicNotification", "Flutter engine not in cache")
                }

                android.util.Log.d("MusicNotification", "→ Flutter: $command")
                methodChannel?.invokeMethod(command, args, object : MethodChannel.Result {
                    override fun success(result: Any?) {
                        android.util.Log.d("MusicNotification", "✓ $command")
                    }
                    override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
                        android.util.Log.e("MusicNotification", "✗ $command: $errorCode – $errorMessage")
                    }
                    override fun notImplemented() {
                        android.util.Log.e("MusicNotification", "✗ $command: not implemented")
                    }
                })
            } catch (e: Exception) {
                android.util.Log.e("MusicNotification", "Failed to send $command: ${e.message}", e)
            }
        }
    }
}
