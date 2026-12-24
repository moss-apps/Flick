package com.mossapps.flick

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.BatteryManager
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel

/**
 * Thin Android JobScheduler wake-up layer for opt-in scheduled library syncs.
 *
 * Dart owns schedule persistence, strict Wi-Fi/Ethernet/VPN/charging policy,
 * sync execution, retry backoff and history. This object only:
 *  - schedules/cancels one ordinary persisted background JobScheduler job,
 *  - reports sanitized connectivity/charging conditions,
 *  - starts or reuses the shared Flutter engine and calls into Dart,
 *  - reports JobService completion and cooperative interrupts.
 *
 * It deliberately uses a normal background job (not user-initiated transfer
 * jobs) so Android may defer it under Doze/battery restrictions. Routine
 * scheduled successes are quiet; no completion notification is posted.
 */
object NetworkSyncBackground {
    private const val CHANNEL = "com.mossapps.flick/network_sync_background"
    private const val JOB_ID = 7311
    private const val JOB_TIMEOUT_MS = 9 * 60 * 1000L
    private const val HELPERS_GRACE_MS = 5 * 1000L

    @Volatile
    var hasActiveSync = false
        private set

    @Volatile
    private var pendingBackgroundLaunch = false

    @Volatile
    private var headlessEngine = false

    @Volatile
    private var activeParams: JobParameters? = null

    @Volatile
    private var activeService: NetworkSyncJobService? = null

    @Volatile
    private var activeRunId: Long = 0

    @Volatile
    private var appContext: Context? = null

    private data class PendingReschedule(
        val enabledCount: Int,
        val earliestDueAtMs: Long?,
        val wifiOnly: Boolean,
        val requiresCharging: Boolean,
    )

    private var pendingReschedule: PendingReschedule? = null

    private val handler = Handler(Looper.getMainLooper())
    private var timeoutRunnable: Runnable? = null

    fun register(context: Context, engine: FlutterEngine) {
        val appContext = context.applicationContext
        this.appContext = appContext
        MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "consumeLaunchMode" -> {
                        val background = pendingBackgroundLaunch
                        pendingBackgroundLaunch = false
                        result.success(if (background) "background" else "ui")
                    }
                    "markUiAttached" -> {
                        headlessEngine = false
                        result.success(null)
                    }
                    "reschedule" -> {
                        val enabledCount =
                            call.argument<Number>("enabledCount")?.toInt() ?: 0
                        val earliestDueAtMs =
                            call.argument<Number>("earliestDueAtMs")?.toLong()
                        val wifiOnly = call.argument<Boolean>("wifiOnly") == true
                        val requiresCharging =
                            call.argument<Boolean>("requiresCharging") == true
                        reschedule(
                            appContext,
                            enabledCount,
                            earliestDueAtMs,
                            wifiOnly,
                            requiresCharging,
                        )
                        result.success(null)
                    }
                    "readConditions" -> {
                        result.success(readConditions(appContext))
                    }
                    "jobFinished" -> {
                        val runId = call.argument<Number>("runId")?.toLong()
                        finishActiveFromDart(runId)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /** Called by FlickEngine before executing Dart for a background job. */
    fun markBackgroundLaunch() {
        pendingBackgroundLaunch = true
        headlessEngine = true
    }

    private fun reschedule(
        context: Context,
        enabledCount: Int,
        earliestDueAtMs: Long?,
        wifiOnly: Boolean,
        requiresCharging: Boolean,
    ) {
        val pending = PendingReschedule(
            enabledCount = enabledCount,
            earliestDueAtMs = earliestDueAtMs,
            wifiOnly = wifiOnly,
            requiresCharging = requiresCharging,
        )
        if (activeParams != null) {
            // Scheduling or cancelling JOB_ID while it is running stops the
            // active job and triggers onStopJob. Apply the next schedule once
            // the current job finishes.
            pendingReschedule = pending
            return
        }
        applyReschedule(context, pending)
    }

    private fun applyReschedule(context: Context, pending: PendingReschedule) {
        try {
            val scheduler = context.getSystemService(JobScheduler::class.java)
            scheduler.cancel(JOB_ID)
            if (pending.enabledCount <= 0) return
            val now = System.currentTimeMillis()
            val delay = if (pending.earliestDueAtMs == null) {
                0L
            } else {
                (pending.earliestDueAtMs - now).coerceAtLeast(0L)
            }
            val builder = JobInfo.Builder(
                JOB_ID,
                ComponentName(context, NetworkSyncJobService::class.java),
            )
                .setPersisted(true)
                .setMinimumLatency(delay)
                .setRequiredNetworkType(
                    if (pending.wifiOnly) JobInfo.NETWORK_TYPE_UNMETERED
                    else JobInfo.NETWORK_TYPE_ANY,
                )
                .setRequiresCharging(pending.requiresCharging)
                .setBackoffCriteria(15 * 60 * 1000L, JobInfo.BACKOFF_POLICY_LINEAR)
            scheduler.schedule(builder.build())
        } catch (_: Exception) {
            // JobScheduler may be unavailable during direct boot/teardown; the
            // next app start or settings change reschedules from Isar.
        }
    }

    private fun applyPendingReschedule() {
        val context = appContext ?: return
        val pending = pendingReschedule ?: return
        pendingReschedule = null
        applyReschedule(context, pending)
    }

    private fun readConditions(context: Context): Map<String, Any> {
        val transports = mutableSetOf<String>()
        var connected = false
        var vpn = false
        try {
            val cm = context.getSystemService(ConnectivityManager::class.java)
            val active = cm?.activeNetwork
            val caps = active?.let { cm.getNetworkCapabilities(it) }
            connected = active != null &&
                caps != null &&
                caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
            if (caps != null) {
                collectTransports(caps, transports)
                if (caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) vpn = true
            }
            try {
                for (network in cm.allNetworks) {
                    val networkCaps = cm.getNetworkCapabilities(network) ?: continue
                    if (networkCaps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) {
                        vpn = true
                    }
                }
            } catch (_: SecurityException) {
                // Without ACCESS_NETWORK_STATE only the active network is readable.
            }
        } catch (_: Exception) {
            // Leave fail-closed values: disconnected, empty transports.
        }
        val charging = try {
            val manager = context.getSystemService(BatteryManager::class.java)
            val property = manager?.isCharging
            if (property != null) {
                property
            } else {
                val battery = context.registerReceiver(
                    null,
                    IntentFilter(Intent.ACTION_BATTERY_CHANGED),
                )
                val status = battery?.getIntExtra(
                    BatteryManager.EXTRA_STATUS,
                    BatteryManager.BATTERY_STATUS_UNKNOWN,
                )
                status == BatteryManager.BATTERY_STATUS_CHARGING ||
                    status == BatteryManager.BATTERY_STATUS_FULL
            }
        } catch (_: Exception) {
            false
        }
        return mapOf(
            "connected" to connected,
            "transports" to transports.toList(),
            "vpn" to vpn,
            "charging" to charging,
        )
    }

    private fun collectTransports(
        caps: NetworkCapabilities,
        transports: MutableSet<String>,
    ) {
        if (caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) transports.add("wifi")
        if (caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET)) transports.add("ethernet")
        if (caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)) transports.add("mobile")
        if (caps.hasTransport(NetworkCapabilities.TRANSPORT_BLUETOOTH)) transports.add("bluetooth")
        if (caps.hasTransport(NetworkCapabilities.TRANSPORT_USB)) transports.add("usb")
        if (caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) transports.add("vpn")
    }

    fun attachJob(service: NetworkSyncJobService, params: JobParameters): Boolean {
        if (activeParams != null) return false
        activeRunId += 1
        activeService = service
        activeParams = params
        hasActiveSync = true
        scheduleTimeout(service, params)
        return true
    }

    private fun scheduleTimeout(
        service: NetworkSyncJobService,
        params: JobParameters,
    ) {
        cancelTimeout()
        val runnable = Runnable {
            if (activeParams === params) {
                interruptDart()
                // Keep the job's wakelock briefly so Dart can cooperatively
                // cancel and finalize Isar state before the process sleeps.
                handler.postDelayed({
                    if (activeParams === params) {
                        finishParams(service, params, false)
                    }
                }, HELPERS_GRACE_MS)
            }
        }
        timeoutRunnable = runnable
        handler.postDelayed(runnable, JOB_TIMEOUT_MS)
    }

    private fun cancelTimeout() {
        timeoutRunnable?.let { handler.removeCallbacks(it) }
        timeoutRunnable = null
    }

    private fun finishParams(
        service: NetworkSyncJobService?,
        params: JobParameters,
        wantsRetry: Boolean,
    ) {
        cancelTimeout()
        activeParams = null
        activeService = null
        activeRunId = 0
        hasActiveSync = false
        try {
            service?.jobFinished(params, wantsRetry)
        } catch (_: Exception) {
        }
        applyPendingReschedule()
    }

    fun detachJobForSystemStop(params: JobParameters?) {
        if (params != null && activeParams !== params) return
        cancelTimeout()
        activeParams = null
        activeService = null
        activeRunId = 0
        hasActiveSync = false
        interruptDart()
        applyPendingReschedule()
    }

    fun detachJobForStartFailure(params: JobParameters) {
        if (activeParams !== params) return
        val service = activeService
        finishParams(service, params, false)
    }

    /** Clear state when onStartJob will return false and must not call jobFinished. */
    fun abortStartBeforeWork(params: JobParameters) {
        if (activeParams !== params) return
        cancelTimeout()
        activeParams = null
        activeService = null
        activeRunId = 0
        hasActiveSync = false
        applyPendingReschedule()
    }

    private fun finishActiveFromDart(runId: Long?) {
        if (runId != null && runId != activeRunId) return
        val params = activeParams ?: return
        val service = activeService
        finishParams(service, params, false)
    }

    fun ensureBackgroundEngine(context: Context): FlutterEngine? {
        return try {
            FlickEngine.ensure(context, backgroundSync = true)
        } catch (_: Throwable) {
            null
        }
    }

    /** Ask Dart to run all due scheduled servers. */
    fun startDartScheduledSync(
        context: Context,
        engine: FlutterEngine,
        onStarted: (Boolean) -> Unit,
    ) {
        val channel = MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
        val runId = activeRunId
        var attempts = 0
        fun attempt() {
            try {
                channel.invokeMethod(
                    "startScheduledSync",
                    mapOf("runId" to runId),
                    object : MethodChannel.Result {
                        override fun success(result: Any?) {
                            onStarted(result == true)
                        }

                        override fun error(
                            code: String,
                            message: String?,
                            details: Any?,
                        ) {
                            onStarted(false)
                        }

                        override fun notImplemented() {
                            attempts++
                            if (attempts <= 60) {
                                handler.postDelayed({ attempt() }, 500)
                            } else {
                                onStarted(false)
                            }
                        }
                    },
                )
            } catch (_: Exception) {
                onStarted(false)
            }
        }
        handler.post { attempt() }
    }

    private fun interruptDart() {
        val engine = FlutterEngineCache.getInstance().get(FlickEngine.ENGINE_ID)
            ?: return
        try {
            MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
                .invokeMethod("interruptScheduledSync", null)
        } catch (_: Exception) {
        }
    }

    /**
     * Called when an Activity attaches to the shared engine. If the engine was
     * started headlessly by a scheduled job, Dart promotes the same container
     * into the full UI instead of starting a second engine.
     */
    fun attachUi(context: Context, engine: FlutterEngine) {
        if (!headlessEngine) return
        val channel = MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
        var attempts = 0
        fun attempt() {
            if (!headlessEngine) return
            try {
                channel.invokeMethod(
                    "attachUi",
                    null,
                    object : MethodChannel.Result {
                        override fun success(result: Any?) {
                            headlessEngine = false
                        }

                        override fun error(
                            code: String,
                            message: String?,
                            details: Any?,
                        ) {
                            retry()
                        }

                        override fun notImplemented() {
                            retry()
                        }

                        private fun retry() {
                            attempts++
                            if (attempts <= 60) {
                                handler.postDelayed({ attempt() }, 250)
                            }
                        }
                    },
                )
            } catch (_: Exception) {
                attempts++
                if (attempts <= 60) {
                    handler.postDelayed({ attempt() }, 250)
                }
            }
        }
        handler.post { attempt() }
    }
}

class NetworkSyncJobService : JobService() {
    override fun onStartJob(params: JobParameters): Boolean {
        if (!NetworkSyncBackground.attachJob(this, params)) {
            // An earlier job is still active; decline this duplicate without
            // touching its JobParameters or Dart cancellation state.
            return false
        }
        val engine = NetworkSyncBackground.ensureBackgroundEngine(this)
        if (engine == null) {
            // Returning false already tells JobScheduler there is no work left.
            NetworkSyncBackground.abortStartBeforeWork(params)
            return false
        }
        NetworkSyncBackground.startDartScheduledSync(this, engine) { started ->
            if (!started) {
                NetworkSyncBackground.detachJobForStartFailure(params)
            }
        }
        return true
    }

    override fun onStopJob(params: JobParameters?): Boolean {
        // The system stopped the job (Doze, constraints, timeout). Dart cancels
        // cooperatively and explicitly reschedules from persisted Isar state
        // (including auth/empty-library suspensions), so do not also ask
        // JobScheduler for an automatic retry.
        NetworkSyncBackground.detachJobForSystemStop(params)
        return false
    }
}
