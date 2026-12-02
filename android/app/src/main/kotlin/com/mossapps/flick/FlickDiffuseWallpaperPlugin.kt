package com.mossapps.flick

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.content.pm.PackageManager
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.Message
import android.os.Messenger
import android.os.RemoteException
import android.util.Log
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry

/** Receives Diffuse's rendered frames as a Flutter texture. All state is main-thread owned. */
class FlickDiffuseWallpaperPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private companion object {
        const val CHANNEL = "com.mossapps.flick/diffuse_wallpaper"
        const val SERVICE = "com.depthware.lwp.diffuse.service.FlickWallpaperService"
        // Diffuse's V1 protocol: send an Android Surface and wait for a submitted frame.
        const val ACTION = "com.depthware.lwp.diffuse.action.FLICK_WALLPAPER_V1"
        const val START = 1
        const val STOP = 2
        const val READY = 3
        const val FAILED = 4
        const val MAX_DIMENSION = 1080
        const val START_TIMEOUT_MS = 8_000L
        val PACKAGES = listOf("com.depthware.lwp.diffuse.v2.flick", "com.depthware.lwp.diffuse.v2")
    }

    private lateinit var context: Context
    private lateinit var textures: TextureRegistry
    private lateinit var channel: MethodChannel
    private val main = Handler(Looper.getMainLooper())
    private var output: Output? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        textures = binding.textureRegistry
        channel = MethodChannel(binding.binaryMessenger, CHANNEL)
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        stop()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val request = call.argument<Number>("request")?.toLong()
        when (call.method) {
            "isAvailable" -> result.success(findService() != null)
            "start" -> {
                val width = call.argument<Int>("width") ?: 0
                val height = call.argument<Int>("height") ?: 0
                if (request == null || width !in 1..MAX_DIMENSION || height !in 1..MAX_DIMENSION) {
                    result.success(false)
                } else {
                    result.success(start(request, width, height))
                }
            }
            "stop" -> {
                if (request != null && output?.request == request) stop()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun start(request: Long, width: Int, height: Int): Boolean {
        stop(notify = true)
        val component = findService() ?: return false
        return try {
            val producer = textures.createSurfaceProducer(TextureRegistry.SurfaceLifecycle.manual)
            val stream = Output(request, component, producer, width, height)
            output = stream
            producer.setSize(width, height)
            producer.setCallback(stream)
            if (stream.connect()) {
                true
            } else {
                stop()
                false
            }
        } catch (e: RuntimeException) {
            Log.w("FlickDiffuseWallpaper", "Could not start the Diffuse texture", e)
            stop()
            false
        }
    }

    private fun findService(): ComponentName? {
        for (packageName in PACKAGES) {
            val component = ComponentName(packageName, SERVICE)
            try {
                @Suppress("DEPRECATION")
                val info = context.packageManager.getServiceInfo(component, 0)
                if (info.exported && info.enabled && info.applicationInfo.enabled) return component
            } catch (_: PackageManager.NameNotFoundException) {
                // Diffuse is missing or this build does not provide a wallpaper texture.
            }
        }
        return null
    }

    private fun stop(notify: Boolean = false) {
        val stream = output ?: return
        output = null
        if (notify) reportTexture(stream.request, null)
        stream.disconnect()
        stream.producer.setCallback(null)
        stream.producer.release()
    }

    private fun reportTexture(request: Long, textureId: Long?) {
        channel.invokeMethod("textureChanged", mapOf("request" to request, "textureId" to textureId))
    }

    private inner class Output(
        val request: Long,
        private val component: ComponentName,
        val producer: TextureRegistry.SurfaceProducer,
        val width: Int,
        val height: Int
    ) : TextureRegistry.SurfaceProducer.Callback {
        var connection: Connection? = null
            private set

        fun connect(): Boolean {
            val next = Connection(this)
            connection = next
            return next.bind(component)
        }

        fun disconnect() {
            val previous = connection
            connection = null
            previous?.close()
        }

        override fun onSurfaceCleanup() {
            main.post {
                if (output !== this) return@post
                reportTexture(request, null)
                disconnect()
            }
        }

        override fun onSurfaceAvailable() {
            main.post {
                if (output === this && connection == null && !connect()) stop(notify = true)
            }
        }
    }

    private inner class Connection(private val stream: Output) : ServiceConnection {
        private var bindingRequested = false
        private var service: Messenger? = null
        private val isCurrent: Boolean
            get() = output === stream && stream.connection === this

        private val timeout = Runnable { fail("Diffuse did not submit a first frame") }
        private val reply = Messenger(Handler(Looper.getMainLooper()) { message ->
            if (isCurrent) {
                when (message.what) {
                    READY -> {
                        main.removeCallbacks(timeout)
                        reportTexture(stream.request, stream.producer.id())
                    }
                    FAILED -> fail("Diffuse could not produce a wallpaper texture")
                }
            }
            true
        })

        fun bind(component: ComponentName): Boolean {
            bindingRequested = true
            return try {
                val intent = Intent(ACTION).setComponent(component)
                context.bindService(intent, this, Context.BIND_AUTO_CREATE).also { bound ->
                    if (bound) main.postDelayed(timeout, START_TIMEOUT_MS)
                }
            } catch (e: RuntimeException) {
                Log.w("FlickDiffuseWallpaper", "Could not bind to Diffuse", e)
                false
            }
        }

        override fun onServiceConnected(name: ComponentName, binder: IBinder) {
            if (!isCurrent) return
            val endpoint = Messenger(binder)
            service = endpoint
            try {
                val surface = stream.producer.surface
                check(surface.isValid)
                endpoint.send(Message.obtain(null, START, stream.width, stream.height).apply {
                    replyTo = reply
                    data = Bundle().apply { putParcelable("surface", surface) }
                })
            } catch (_: RemoteException) {
                fail("Diffuse disconnected before the texture started")
            } catch (_: RuntimeException) {
                fail("Could not provide Diffuse with a texture surface")
            }
        }

        override fun onServiceDisconnected(name: ComponentName) = fail("Diffuse disconnected")
        override fun onBindingDied(name: ComponentName) = fail("Diffuse binding was lost")
        override fun onNullBinding(name: ComponentName) = fail("Diffuse declined the V1 texture connection")

        private fun fail(message: String) {
            if (!isCurrent) return
            Log.w("FlickDiffuseWallpaper", message)
            stop(notify = true)
        }

        fun close() {
            main.removeCallbacks(timeout)
            try {
                service?.send(Message.obtain(null, STOP).apply { replyTo = reply })
            } catch (_: RemoteException) {
                // The service has already disconnected.
            }
            if (bindingRequested) {
                try {
                    context.unbindService(this)
                } catch (_: IllegalArgumentException) {
                    // Android did not register this connection.
                }
            }
        }
    }
}
