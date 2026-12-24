package com.mossapps.flick

import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.os.Parcel
import android.os.ResultReceiver
import android.util.Log
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

/**
 * The one place a Flutter engine is created. The activity and the car both come
 * here, so there is exactly one engine (cached as [ENGINE_ID]) and one plugin
 * registration path, whether or not an activity exists.
 *
 * Only handlers that need a [Context] and no activity live here. Everything
 * that needs the activity stays in MainActivity.configureFlutterEngine and has
 * no handler until the user opens the app.
 *
 * Main thread only.
 */
object FlickEngine {
    const val ENGINE_ID = "main_engine"
    private const val PLAYER_CHANNEL = "com.mossapps.flick/player"

    /** The cached engine, created, prepared and started on first use. */
    fun ensure(context: Context, backgroundSync: Boolean = false): FlutterEngine {
        val cache = FlutterEngineCache.getInstance()
        cache.get(ENGINE_ID)?.let { return it }
        val appContext = context.applicationContext
        System.loadLibrary("rust_lib_flick_player")
        if (!nativeInitRustAndroidContext(appContext)) {
            Log.e("Flick", "Failed to initialize Rust Android audio context")
        }
        // Flutter automatically registers the generated plugins.
        val engine = FlutterEngine(appContext)
        try {
            engine.plugins.add(FlickVisualizerPlugin())
            engine.plugins.add(FlickDiffuseWallpaperPlugin())
            BatterySaverBridge.attach(appContext, engine)
            registerNetworkCredentialChannel(appContext, engine)
            NetworkStorageBridge.register(appContext, engine)
            NetworkDownloadBackground.register(appContext, engine)
            NetworkSyncBackground.register(appContext, engine)
            PlaybackStaging(appContext).attach(engine.dartExecutor.binaryMessenger)
            registerPlayerChannel(appContext, engine)
            registerTvListeningChannel(appContext, engine)
            if (BuildConfig.FLAVOR == "full") CarChannel.attach(engine)
            if (backgroundSync) {
                NetworkSyncBackground.markBackgroundLaunch()
            }
            engine.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint.createDefault()
            )
        } catch (t: Throwable) {
            engine.destroy()
            throw t
        }
        cache.put(ENGINE_ID, engine)
        return engine
    }

    private external fun nativeInitRustAndroidContext(context: Context): Boolean

    internal fun playerChannel(engine: FlutterEngine): MethodChannel =
        MethodChannel(engine.dartExecutor.binaryMessenger, PLAYER_CHANNEL)

    private fun registerNetworkCredentialChannel(appContext: Context, engine: FlutterEngine) {
        val messenger = engine.dartExecutor.binaryMessenger
        MethodChannel(
            messenger,
            "com.mossapps.flick/network_credentials",
            StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue(),
        ).setMethodCallHandler { call, result ->
            if (call.method != "flush") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            // Commit after flutter_secure_storage's apply() before Isar is updated.
            val prefs = listOf(
                "FlutterSecureKeyStorage:network_credentials",
                "FlutterSecureStorageConfiguration:network_credentials",
                "network_credentials",
            )
            try {
                result.success(prefs.all { name ->
                    appContext.getSharedPreferences(name, Context.MODE_PRIVATE)
                        .edit()
                        .putString("flick_flush_marker", System.nanoTime().toString())
                        .commit()
                })
            } catch (_: Exception) {
                result.success(false)
            }
        }
    }

    private fun registerTvListeningChannel(context: Context, engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, "com.mossapps.flick/tv_listening")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getTvListeningState" -> result.success(TvListeningRuntime.status(context))
                    "startTvListening" -> {
                        try {
                            result.success(TvListeningRuntime.start(context))
                        } catch (error: Exception) {
                            result.error(
                                "tv_listening_unavailable",
                                error.message ?: "Could not start TV Listening.",
                                null,
                            )
                        }
                    }
                    "stopTvListening" -> result.success(TvListeningRuntime.stop(context))
                    else -> result.notImplemented()
                }
            }
    }

    private fun registerPlayerChannel(context: Context, engine: FlutterEngine) {
        playerChannel(engine).setMethodCallHandler { call, result ->
            when (call.method) {
                "beginCarPlayback" -> {
                    beginCarPlayback(context, call.argument<String>("title"), result)
                }
                "finishCarPlayback" -> {
                    val id = call.argument<Int>("preparation") ?: 0
                    MusicNotificationService.finishCarPlayback(id, call.argument<Boolean>("started") == true)
                    result.success(null)
                }
                "showNotification" -> {
                    val title = call.argument<String>("title")
                    val artist = call.argument<String>("artist")
                    val albumArtPath = call.argument<String>("albumArtPath")
                    val isPlaying = call.argument<Boolean>("isPlaying") ?: true
                    // Handle both Integer and Long types from Flutter
                    val duration = when (val d = call.argument<Any>("duration")) {
                        is Long -> d
                        is Int -> d.toLong()
                        else -> 0L
                    }
                    val position = when (val p = call.argument<Any>("position")) {
                        is Long -> p
                        is Int -> p.toLong()
                        else -> 0L
                    }
                    val isShuffle = call.argument<Boolean>("isShuffle") ?: false
                    val isFavorite = call.argument<Boolean>("isFavorite") ?: false
                    val color = call.argument<Any>("color")?.let { c ->
                        when (c) {
                            is Int -> c
                            is Long -> c.toInt()
                            else -> null
                        }
                    }
                    val isCasting = call.argument<Boolean>("isCasting") ?: false
                    val castDeviceName = call.argument<String>("castDeviceName")
                    val castVolume = call.argument<Int>("castVolume")
                    val loopMode = call.argument<String>("loopMode")
                    val album = call.argument<String>("album")
                    val mediaId = call.argument<String>("mediaId")

                    val intent = Intent(context, MusicNotificationService::class.java).apply {
                        putExtra("title", title)
                        putExtra("artist", artist)
                        putExtra("albumArtPath", albumArtPath)
                        putExtra("isPlaying", isPlaying)
                        putExtra("duration", duration)
                        putExtra("position", position)
                        putExtra("isShuffle", isShuffle)
                        putExtra("isFavorite", isFavorite)
                        putExtra("isCasting", isCasting)
                        castDeviceName?.let { putExtra("castDeviceName", it) }
                        castVolume?.let { putExtra("castVolume", it) }
                        color?.let { putExtra("color", it) }
                        loopMode?.let { putExtra("loopMode", it) }
                        album?.let { putExtra("album", it) }
                        mediaId?.let { putExtra("mediaId", it) }
                    }

                    ContextCompat.startForegroundService(context, intent)
                    result.success(null)
                }
                "updateNotification" -> {
                    val title = call.argument<String>("title")
                    val artist = call.argument<String>("artist")
                    val albumArtPath = call.argument<String>("albumArtPath")
                    val isPlaying = call.argument<Boolean>("isPlaying")
                    // Handle both Integer and Long types from Flutter
                    val duration = call.argument<Any>("duration")?.let { d ->
                        when (d) {
                            is Long -> d
                            is Int -> d.toLong()
                            else -> null
                        }
                    }
                    val position = call.argument<Any>("position")?.let { p ->
                        when (p) {
                            is Long -> p
                            is Int -> p.toLong()
                            else -> null
                        }
                    }
                    val isShuffle = call.argument<Boolean>("isShuffle")
                    val isFavorite = call.argument<Boolean>("isFavorite")
                    val color = call.argument<Any>("color")?.let { c ->
                        when (c) {
                            is Int -> c
                            is Long -> c.toInt()
                            else -> null
                        }
                    }
                    val isCasting = call.argument<Boolean>("isCasting")
                    val castDeviceName = call.argument<String>("castDeviceName")
                    val castVolume = call.argument<Int>("castVolume")
                    val loopMode = call.argument<String>("loopMode")
                    val album = call.argument<String>("album")
                    val mediaId = call.argument<String>("mediaId")

                    val intent = Intent(context, MusicNotificationService::class.java).apply {
                        title?.let { putExtra("title", it) }
                        artist?.let { putExtra("artist", it) }
                        // A partial update (play/pause, position, cast) carries no
                        // art key; only an explicit key, null included, may clear it.
                        if (call.hasArgument("albumArtPath")) putExtra("albumArtPath", albumArtPath)
                        isPlaying?.let { putExtra("isPlaying", it) }
                        duration?.let { putExtra("duration", it) }
                        position?.let { putExtra("position", it) }
                        isShuffle?.let { putExtra("isShuffle", it) }
                        isFavorite?.let { putExtra("isFavorite", it) }
                        isCasting?.let { putExtra("isCasting", it) }
                        castDeviceName?.let { putExtra("castDeviceName", it) }
                        castVolume?.let { putExtra("castVolume", it) }
                        color?.let { putExtra("color", it) }
                        loopMode?.let { putExtra("loopMode", it) }
                        album?.let { putExtra("album", it) }
                        mediaId?.let { putExtra("mediaId", it) }
                    }
                    ContextCompat.startForegroundService(context, intent)
                    result.success(null)
                }
                "hideNotification" -> {
                    context.stopService(Intent(context, MusicNotificationService::class.java))
                    result.success(null)
                }
                "updateDacVolume" -> {
                    MainActivity.updateDacVolume(
                        call.argument<Number>("generation")?.toLong(),
                        call.argument<Int>("volume"),
                    )
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun beginCarPlayback(context: Context, title: String?, result: MethodChannel.Result) {
        if (MusicNotificationService.hasForegroundService) {
            result.success(0)
            return
        }
        val receiver = object : ResultReceiver(Handler(Looper.getMainLooper())) {
            override fun onReceiveResult(resultCode: Int, data: android.os.Bundle?) {
                if (resultCode >= 0) result.success(resultCode)
                else result.error("car_foreground", "Could not start foreground playback", null)
            }
        }
        // Marshal the platform receiver rather than its anonymous subclass.
        val parcel = Parcel.obtain()
        val reply = try {
            receiver.writeToParcel(parcel, 0)
            parcel.setDataPosition(0)
            ResultReceiver.CREATOR.createFromParcel(parcel)
        } finally {
            parcel.recycle()
        }
        val intent = Intent(context, MusicNotificationService::class.java).apply {
            action = MusicNotificationService.ACTION_PREPARE_CAR_PLAYBACK
            putExtra(MusicNotificationService.EXTRA_PREPARATION_REPLY, reply)
            putExtra("title", title)
        }
        try {
            ContextCompat.startForegroundService(context, intent)
        } catch (e: Exception) {
            result.error("car_foreground", e.message, null)
        }
    }
}
