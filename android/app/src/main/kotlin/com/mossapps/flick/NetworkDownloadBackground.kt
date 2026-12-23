package com.mossapps.flick

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel

/**
 * Keeps user-requested offline downloads alive outside the activity:
 * API 34+ uses user-initiated data-transfer jobs; older releases use a
 * dataSync foreground service. The Dart coordinator remains the single queue
 * and transfer owner, reached through the shared FlickEngine.
 */
object NetworkDownloadBackground {
    private const val CHANNEL = "com.mossapps.flick/network_downloads"
    private const val JOB_ID = 4109
    const val NOTIFICATION_CHANNEL = "flick_network_downloads"
    const val NOTIFICATION_ID = 4109
    const val COMPLETION_NOTIFICATION_CHANNEL = "flick_network_downloads_complete"
    const val COMPLETION_NOTIFICATION_ID = 4110

    @Volatile
    var stopRequested = false

    @Volatile
    var hasActiveDownloads = false

    @Volatile
    private var activeJob: JobParameters? = null

    @Volatile
    private var progressTitle = ""

    @Volatile
    private var progressText = ""

    @Volatile
    private var progressReceivedBytes = 0L

    @Volatile
    private var progressTotalBytes = 0L

    fun register(context: Context, engine: FlutterEngine) {
        val appContext = context.applicationContext
        MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "schedule" -> {
                        val wifiOnly = call.argument<Boolean>("wifiOnly") ?: true
                        schedule(appContext, wifiOnly)
                        result.success(null)
                    }
                    "cancel" -> {
                        finish(appContext)
                        result.success(null)
                    }
                    "progress" -> {
                        val title = call.argument<String>("title")?.trim().orEmpty()
                        val text = call.argument<String>("text")?.trim().orEmpty()
                        val received =
                            call.argument<Number>("receivedBytes")?.toLong() ?: 0L
                        val total = call.argument<Number>("totalBytes")?.toLong() ?: 0L
                        updateProgress(appContext, title, text, received, total)
                        result.success(null)
                    }
                    "complete" -> {
                        val title = call.argument<String>("title")?.trim().orEmpty()
                        val body = call.argument<String>("body")?.trim().orEmpty()
                        showCompletion(appContext, title, body)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    fun schedule(context: Context, wifiOnly: Boolean) {
        val startingNewRun = !hasActiveDownloads
        stopRequested = false
        hasActiveDownloads = true
        if (startingNewRun) {
            resetProgress()
            cancelCompletion(context)
        }
        ensureChannel(context)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val scheduler = context.getSystemService(JobScheduler::class.java)
            if (scheduler.allPendingJobs.any { it.id == JOB_ID }) return
            val builder = JobInfo.Builder(
                JOB_ID,
                ComponentName(context, NetworkDownloadJobService::class.java),
            )
                .setUserInitiated(true)
                .setPersisted(true)
                .setEstimatedNetworkBytes(64L * 1024 * 1024, 1024L * 1024 * 1024)
                .setRequiredNetworkType(
                    if (wifiOnly) JobInfo.NETWORK_TYPE_UNMETERED else JobInfo.NETWORK_TYPE_ANY,
                )
            try {
                scheduler.schedule(builder.build())
            } catch (_: Exception) {
                // The in-app queue continues while the process is alive.
            }
        } else {
            val intent = Intent(context, NetworkDownloadForegroundService::class.java)
                .setAction(NetworkDownloadForegroundService.ACTION_START)
            try {
                ContextCompat.startForegroundService(context, intent)
            } catch (_: Exception) {
                // Background-start restrictions can reject this when not visible.
            }
        }
    }

    fun finish(context: Context) {
        stopRequested = true
        hasActiveDownloads = false
        val params = activeJob
        activeJob = null
        if (params != null) {
            try {
                NetworkDownloadJobService.instance?.jobFinished(params, false)
            } catch (_: Exception) {
                // Service may already have been destroyed.
            }
        }
        try {
            context.getSystemService(JobScheduler::class.java).cancel(JOB_ID)
        } catch (_: Exception) {
        }
        try {
            context.stopService(Intent(context, NetworkDownloadForegroundService::class.java))
        } catch (_: Exception) {
        }
        try {
            context.getSystemService(NotificationManager::class.java)
                .cancel(NOTIFICATION_ID)
        } catch (_: Exception) {
        }
        resetProgress()
    }

    fun attachJob(params: JobParameters) {
        activeJob = params
    }

    fun detachJob() {
        activeJob = null
    }

    fun ensureEngine(context: Context): FlutterEngine = FlickEngine.ensure(context)

    fun startDartDownloads(context: Context, onStarted: (Boolean) -> Unit) {
        val engine = ensureEngine(context)
        val channel = MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
        var attempts = 0
        val handler = Handler(Looper.getMainLooper())
        fun attempt() {
            if (stopRequested) {
                onStarted(false)
                return
            }
            channel.invokeMethod(
                "start",
                null,
                object : MethodChannel.Result {
                    override fun success(result: Any?) {
                        onStarted(result == true)
                    }

                    override fun error(code: String, message: String?, details: Any?) {
                        onStarted(false)
                    }

                    override fun notImplemented() {
                        attempts++
                        if (attempts <= 40) {
                            handler.postDelayed({ attempt() }, 500)
                        } else {
                            onStarted(false)
                        }
                    }
                },
            )
        }
        attempt()
    }

    fun stopDartDownloads(context: Context, interrupt: Boolean = false) {
        val engine = FlutterEngineCache.getInstance().get(FlickEngine.ENGINE_ID) ?: return
        val channel = MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
        try {
            channel.invokeMethod(if (interrupt) "interrupt" else "stop", null)
        } catch (_: Exception) {
        }
    }

    fun ensureChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java)
        val channel = NotificationChannel(
            NOTIFICATION_CHANNEL,
            "Network downloads",
            NotificationManager.IMPORTANCE_LOW,
        )
        channel.description = "Downloading music for offline use"
        manager.createNotificationChannel(channel)
    }

    fun ensureCompletionChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java)
        val channel = NotificationChannel(
            COMPLETION_NOTIFICATION_CHANNEL,
            "Download complete",
            NotificationManager.IMPORTANCE_DEFAULT,
        )
        channel.description = "Notifications when offline downloads finish"
        manager.createNotificationChannel(channel)
    }

    private fun resetProgress() {
        progressTitle = ""
        progressText = ""
        progressReceivedBytes = 0L
        progressTotalBytes = 0L
    }

    private fun openAppIntent(context: Context): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        return PendingIntent.getActivity(
            context,
            1,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    fun updateProgress(
        context: Context,
        title: String,
        text: String,
        receivedBytes: Long,
        totalBytes: Long,
    ) {
        progressTitle = title
        progressText = text
        progressReceivedBytes = receivedBytes.coerceAtLeast(0L)
        progressTotalBytes = totalBytes.coerceAtLeast(0L)
        publishProgress(context)
    }

    private fun publishProgress(context: Context) {
        ensureChannel(context)
        val notification = buildNotification(context)
        val params = activeJob
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE && params != null) {
            val service = NetworkDownloadJobService.instance
            if (service != null) {
                try {
                    service.setNotification(
                        params,
                        NOTIFICATION_ID,
                        notification,
                        JobService.JOB_END_NOTIFICATION_POLICY_DETACH,
                    )
                    return
                } catch (_: Exception) {
                }
            }
        }
        try {
            context.getSystemService(NotificationManager::class.java)
                .notify(NOTIFICATION_ID, notification)
        } catch (_: Exception) {
        }
    }

    fun showCompletion(context: Context, title: String, body: String) {
        ensureCompletionChannel(context)
        val resolvedTitle = title.ifBlank { "Download complete" }
        val resolvedBody = body.ifBlank { "Your music is available offline" }
        val notification = NotificationCompat.Builder(context, COMPLETION_NOTIFICATION_CHANNEL)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(resolvedTitle)
            .setContentText(resolvedBody)
            .setStyle(NotificationCompat.BigTextStyle().bigText(resolvedBody))
            .setAutoCancel(true)
            .setContentIntent(openAppIntent(context))
            .setCategory(NotificationCompat.CATEGORY_STATUS)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .build()
        try {
            context.getSystemService(NotificationManager::class.java)
                .notify(COMPLETION_NOTIFICATION_ID, notification)
        } catch (_: Exception) {
        }
    }

    private fun cancelCompletion(context: Context) {
        try {
            context.getSystemService(NotificationManager::class.java)
                .cancel(COMPLETION_NOTIFICATION_ID)
        } catch (_: Exception) {
        }
    }

    fun buildNotification(context: Context): Notification {
        ensureChannel(context)
        val cancelIntent = PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, NetworkDownloadCancelReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = NotificationCompat.Builder(context, NOTIFICATION_CHANNEL)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(progressTitle.ifBlank { "Flick" })
            .setContentText(
                progressText.ifBlank { "Downloading music for offline use" },
            )
            .setContentIntent(openAppIntent(context))
            .setCategory(NotificationCompat.CATEGORY_PROGRESS)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setShowWhen(false)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .addAction(0, "Cancel", cancelIntent)
        if (progressTotalBytes > 0L) {
            val percent = (
                (progressReceivedBytes.coerceAtLeast(0L) * 100L) /
                    progressTotalBytes
                ).coerceIn(0L, 100L).toInt()
            builder.setProgress(100, percent, false)
        } else {
            builder.setProgress(0, 0, true)
        }
        return builder.build()
    }
}

class NetworkDownloadJobService : JobService() {
    override fun onCreate() {
        super.onCreate()
        instance = this
    }

    override fun onDestroy() {
        if (instance === this) instance = null
        super.onDestroy()
    }

    override fun onStartJob(params: JobParameters): Boolean {
        NetworkDownloadBackground.stopRequested = false
        NetworkDownloadBackground.attachJob(params)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            try {
                setNotification(
                    params,
                    NetworkDownloadBackground.NOTIFICATION_ID,
                    NetworkDownloadBackground.buildNotification(this),
                    JobService.JOB_END_NOTIFICATION_POLICY_DETACH,
                )
            } catch (_: Exception) {
            }
        }
        NetworkDownloadBackground.startDartDownloads(this) { started ->
            if (!started) {
                NetworkDownloadBackground.detachJob()
                jobFinished(params, !NetworkDownloadBackground.stopRequested)
            }
        }
        return true
    }

    override fun onStopJob(params: JobParameters?): Boolean {
        NetworkDownloadBackground.detachJob()
        // A system interruption pauses active transfers without deleting the
        // durable jobs; returning true asks Android to retry the queue later.
        NetworkDownloadBackground.stopDartDownloads(this, interrupt = true)
        return !NetworkDownloadBackground.stopRequested
    }

    companion object {
        @Volatile
        var instance: NetworkDownloadJobService? = null
    }
}

class NetworkDownloadForegroundService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_CANCEL) {
            NetworkDownloadBackground.stopDartDownloads(this)
            NetworkDownloadBackground.finish(this)
            stopSelf()
            return START_NOT_STICKY
        }
        startForeground(
            NetworkDownloadBackground.NOTIFICATION_ID,
            NetworkDownloadBackground.buildNotification(this),
        )
        NetworkDownloadBackground.startDartDownloads(this) { started ->
            if (!started) stopSelf()
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        // A system-driven service teardown preserves durable jobs; an explicit
        // cancel already stopped Dart before stopSelf().
        NetworkDownloadBackground.stopDartDownloads(this, interrupt = true)
        NetworkDownloadBackground.detachJob()
        super.onDestroy()
    }

    companion object {
        const val ACTION_START = "com.mossapps.flick.action.START_NETWORK_DOWNLOADS"
        const val ACTION_CANCEL = "com.mossapps.flick.action.CANCEL_NETWORK_DOWNLOADS"
    }
}

class NetworkDownloadCancelReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        NetworkDownloadBackground.stopDartDownloads(context)
        NetworkDownloadBackground.finish(context)
    }
}
