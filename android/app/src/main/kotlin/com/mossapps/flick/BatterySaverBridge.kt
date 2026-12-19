package com.mossapps.flick

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.PowerManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * Bridges Android's system Battery Saver state to Flutter without polling.
 *
 * The method channel returns the current state once; the event channel emits it
 * immediately on listen and again whenever the system broadcasts a change.
 */
class BatterySaverBridge private constructor(
    private val appContext: Context,
    engine: FlutterEngine,
) : EventChannel.StreamHandler {
    private val powerManager =
        appContext.getSystemService(Context.POWER_SERVICE) as PowerManager
    private var eventSink: EventChannel.EventSink? = null
    private var receiver: BroadcastReceiver? = null

    init {
        val messenger = engine.dartExecutor.binaryMessenger
        MethodChannel(messenger, METHOD_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "isPowerSaveMode" -> result.success(powerManager.isPowerSaveMode)
                else -> result.notImplemented()
            }
        }
        EventChannel(messenger, EVENT_CHANNEL).setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        if (events == null) return
        eventSink = events
        if (receiver == null) {
            val changeReceiver = object : BroadcastReceiver() {
                override fun onReceive(context: Context?, intent: Intent?) {
                    eventSink?.success(powerManager.isPowerSaveMode)
                }
            }
            val filter = IntentFilter(PowerManager.ACTION_POWER_SAVE_MODE_CHANGED)
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    appContext.registerReceiver(
                        changeReceiver,
                        filter,
                        Context.RECEIVER_NOT_EXPORTED,
                    )
                } else {
                    appContext.registerReceiver(changeReceiver, filter)
                }
                receiver = changeReceiver
            } catch (_: Exception) {
                receiver = null
            }
        }
        events.success(powerManager.isPowerSaveMode)
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
        val activeReceiver = receiver
        receiver = null
        if (activeReceiver != null) {
            try {
                appContext.unregisterReceiver(activeReceiver)
            } catch (_: Exception) {
                // Already unregistered during teardown.
            }
        }
    }

    companion object {
        private const val METHOD_CHANNEL = "com.mossapps.flick/battery_saver"
        private const val EVENT_CHANNEL = "com.mossapps.flick/battery_saver_events"

        /** Registers the bridge once on the cached engine in [FlickEngine.ensure]. */
        fun attach(context: Context, engine: FlutterEngine): BatterySaverBridge {
            return BatterySaverBridge(context.applicationContext, engine)
        }
    }
}
