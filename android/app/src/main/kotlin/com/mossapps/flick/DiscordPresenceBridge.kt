package com.mossapps.flick

import android.app.Activity
import android.os.Handler
import android.os.HandlerThread
import android.util.Log
import io.flutter.plugin.common.MethodChannel

/**
 * Thin Kotlin wrapper around the native Discord Social SDK bridge.
 *
 * The SDK itself is proprietary and is not committed to this repo. If it is
 * missing, the reflective engine lookup or `System.loadLibrary` fails and
 * every method reports "unavailable" instead of crashing the app.
 *
 * The Discord Social SDK requires its engine activity to be registered before
 * the client is created, and it is not thread-safe: every call, including
 * `RunCallbacks`, must happen on one thread. Because the AAR is optional at
 * compile time, the engine registration is done through reflection.
 */
object DiscordPresenceBridge {
    private const val TAG = "DiscordPresence"
    private const val LIBRARY = "flick_discord"
    private const val CALLBACK_INTERVAL_MS = 1_000L

    @Volatile
    private var libraryLoaded = false

    @Volatile
    private var initialized = false

    /**
     * One worker for the whole process lifetime. Reusing it across
     * disable/enable cycles keeps the SDK on a single thread, and keeping it
     * alive means a re-enable cannot race a shutdown that is still queued.
     */
    @Volatile
    private var worker: Handler? = null

    /** Guards against a pump tick that is already running when shutdown runs. */
    @Volatile
    private var pumping = false

    private val callbackPump = object : Runnable {
        override fun run() {
            if (!pumping) return
            try {
                nativeRunCallbacks()
            } catch (t: Throwable) {
                Log.w(TAG, "Discord callback pump failed: ${t.message}")
            }
            if (pumping) {
                worker?.postDelayed(this, CALLBACK_INTERVAL_MS)
            }
        }
    }

    /**
     * Creates the client on the worker thread and answers [result] there, so
     * the caller's platform thread is never blocked on SDK startup.
     */
    fun initialize(activity: Activity, applicationId: Long, result: MethodChannel.Result) {
        if (applicationId <= 0L) {
            result.success(false)
            return
        }
        // Registration also loads the SDK's Java class and native library,
        // which flick_discord links against, so keep it ahead of loadLibrary.
        if (!registerEngineActivity(activity)) {
            result.success(false)
            return
        }
        val handler = ensureWorker()
        if (handler == null) {
            result.success(false)
            return
        }

        handler.post {
            val available = try {
                loadLibrary() && (initialized || nativeInitialize(applicationId))
            } catch (t: Throwable) {
                Log.w(TAG, "Discord initialize failed: ${t.message}")
                false
            }

            if (available) {
                initialized = true
                startCallbackPump(handler)
            }
            result.success(available)
        }
    }

    /**
     * Re-registers the current Activity with the SDK after a configuration
     * change. The Flutter engine (and this client) survive activity recreation,
     * so Rich Presence keeps working without a Dart-side re-initialize.
     */
    fun attach(activity: Activity) {
        if (!libraryLoaded || !initialized) return
        registerEngineActivity(activity)
    }

    fun update(
        title: String,
        subtitle: String,
        largeImageUrl: String?,
        smallImageUrl: String?,
        startMillis: Long,
    ): Boolean {
        if (!initialized) return false
        val handler = worker ?: return false
        // JNI's GetStringUTFChars returns modified UTF-8, which corrupts emoji
        // and other supplementary characters, so hand the SDK plain UTF-8.
        val titleUtf8 = title.toByteArray(Charsets.UTF_8)
        val subtitleUtf8 = subtitle.toByteArray(Charsets.UTF_8)
        val largeUtf8 = largeImageUrl.orEmpty().toByteArray(Charsets.UTF_8)
        val smallUtf8 = smallImageUrl.orEmpty().toByteArray(Charsets.UTF_8)
        handler.post {
            try {
                nativeUpdateActivity(
                    titleUtf8,
                    subtitleUtf8,
                    largeUtf8,
                    smallUtf8,
                    startMillis,
                )
            } catch (t: Throwable) {
                Log.w(TAG, "Discord presence update failed: ${t.message}")
            }
        }
        return true
    }

    fun clear(): Boolean {
        if (!initialized) return false
        val handler = worker ?: return false
        handler.post {
            try {
                nativeClear()
            } catch (t: Throwable) {
                Log.w(TAG, "Discord presence clear failed: ${t.message}")
            }
        }
        return true
    }

    fun shutdown() {
        val handler = worker
        initialized = false
        pumping = false
        if (handler == null) return
        handler.removeCallbacks(callbackPump)
        handler.post {
            try {
                nativeShutdown()
            } catch (t: Throwable) {
                Log.w(TAG, "Discord shutdown failed: ${t.message}")
            }
        }
    }

    private fun loadLibrary(): Boolean {
        if (libraryLoaded) return true
        return try {
            System.loadLibrary(LIBRARY)
            libraryLoaded = true
            true
        } catch (t: Throwable) {
            Log.w(TAG, "Discord native bridge unavailable: ${t.message}")
            false
        }
    }

    private fun registerEngineActivity(activity: Activity): Boolean {
        return try {
            val initClass = Class.forName("com.discord.socialsdk.DiscordSocialSdkInit")
            initClass
                .getMethod("setEngineActivity", Activity::class.java)
                .invoke(null, activity)
            true
        } catch (t: Throwable) {
            Log.w(TAG, "Discord Social SDK is not present: ${t.message}")
            false
        }
    }

    private fun ensureWorker(): Handler? {
        worker?.let { return it }
        return try {
            val thread = HandlerThread("discord-presence-callbacks").apply { start() }
            Handler(thread.looper).also { worker = it }
        } catch (t: Throwable) {
            Log.w(TAG, "Could not start Discord worker thread: ${t.message}")
            null
        }
    }

    private fun startCallbackPump(handler: Handler) {
        handler.removeCallbacks(callbackPump)
        pumping = true
        handler.postDelayed(callbackPump, CALLBACK_INTERVAL_MS)
    }

    private external fun nativeInitialize(applicationId: Long): Boolean
    private external fun nativeUpdateActivity(
        title: ByteArray,
        subtitle: ByteArray,
        largeImageUrl: ByteArray,
        smallImageUrl: ByteArray,
        startMillis: Long,
    ): Boolean
    private external fun nativeClear(): Boolean
    private external fun nativeRunCallbacks()
    private external fun nativeShutdown()
}
