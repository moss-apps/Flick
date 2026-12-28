package com.mossapps.flick

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest
import java.util.concurrent.Executors

private const val CANARY_METHOD_CHANNEL = "com.mossapps.flick/canary_update"
private const val CANARY_EVENT_CHANNEL = "com.mossapps.flick/canary_update_status"
private const val CANARY_ACTION_INSTALL_STATUS =
    "com.mossapps.flick.CANARY_UPDATE_STATUS"
private const val CANARY_PREFS_NAME = "canary_update"
private const val CANARY_PENDING_STATUS = "pending_status"
private const val CANARY_PENDING_MESSAGE = "pending_message"
private const val CANARY_PENDING_INSTALL_PATH = "pending_install_path"
private const val CANARY_PENDING_INSTALL_SHA256 = "pending_install_sha256"
private const val CANARY_PENDING_INSTALL_VERSION_CODE = "pending_install_version_code"
private const val CANARY_PENDING_INSTALL_VERSION_NAME = "pending_install_version_name"
private const val CANARY_UPDATE_DIR = "flick_updates"
private const val CANARY_APK_NAME = "flick-nightly.apk"
private const val HEX_CHARS = "0123456789abcdef"

private fun ByteArray.toHex(): String = buildString(size * 2) {
    for (byte in this@toHex) {
        val value = byte.toInt() and 0xFF
        append(HEX_CHARS[value ushr 4])
        append(HEX_CHARS[value and 0x0F])
    }
}

private class InstallException(val code: String, message: String) : Exception(message)

private class PermissionMissingException : Exception()

object CanaryUpdateBridge {
    private val executor = Executors.newSingleThreadExecutor()
    private var mainHandler: Handler? = null
    @Volatile
    private var eventSink: EventChannel.EventSink? = null

    fun attach(context: Context, messenger: BinaryMessenger) {
        val appContext = context.applicationContext
        mainHandler = Handler(Looper.getMainLooper())

        val methodChannel = MethodChannel(messenger, CANARY_METHOD_CHANNEL)
        methodChannel.setMethodCallHandler { call, result ->
            if (BuildConfig.FLAVOR != "canary") {
                result.error(
                    "UNSUPPORTED_FLAVOR",
                    "Canary updates are only available in the Nightly build.",
                    null,
                )
                return@setMethodCallHandler
            }
            when (call.method) {
                "canRequestPackageInstalls" -> {
                    result.success(appContext.packageManager.canRequestPackageInstalls())
                }
                "openInstallPermissionSettings" -> {
                    openInstallPermissionSettings(appContext, result)
                }
                "installApk" -> {
                    handleInstallApk(appContext, call, result)
                }
                "getPendingInstall" -> {
                    result.success(readPendingInstall(appContext))
                }
                "clearPendingInstall" -> {
                    clearPendingInstall(appContext)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        val eventChannel = EventChannel(messenger, CANARY_EVENT_CHANNEL)
        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
                emitPendingStatus(appContext)
            }

            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })
    }

    fun publishResult(context: Context, status: String, message: String?) {
        val appContext = context.applicationContext
        val payload = hashMapOf<String, Any?>(
            "status" to status,
            "message" to message,
        )
        val handler = mainHandler
        if (handler == null) {
            if (status != "success") persistPending(appContext, status, message)
            return
        }
        handler.post {
            val sink = eventSink
            if (sink != null) {
                sink.success(payload)
            } else if (status != "success") {
                persistPending(appContext, status, message)
            }
        }
    }

    private fun emitPendingStatus(context: Context) {
        val prefs = context.getSharedPreferences(CANARY_PREFS_NAME, Context.MODE_PRIVATE)
        val status = prefs.getString(CANARY_PENDING_STATUS, null) ?: return
        val message = prefs.getString(CANARY_PENDING_MESSAGE, null)
        prefs.edit()
            .remove(CANARY_PENDING_STATUS)
            .remove(CANARY_PENDING_MESSAGE)
            .apply()
        eventSink?.success(
            hashMapOf<String, Any?>(
                "status" to status,
                "message" to message,
            ),
        )
    }

    private fun persistPending(context: Context, status: String, message: String?) {
        context.getSharedPreferences(CANARY_PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(CANARY_PENDING_STATUS, status)
            .putString(CANARY_PENDING_MESSAGE, message)
            .apply()
    }

    private fun rememberPendingInstall(
        context: Context,
        path: String,
        sha256: String,
        versionCode: Long,
        versionName: String,
    ) {
        context.getSharedPreferences(CANARY_PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(CANARY_PENDING_INSTALL_PATH, path)
            .putString(CANARY_PENDING_INSTALL_SHA256, sha256)
            .putLong(CANARY_PENDING_INSTALL_VERSION_CODE, versionCode)
            .putString(CANARY_PENDING_INSTALL_VERSION_NAME, versionName)
            .commit()
    }

    private fun clearPendingInstall(context: Context) {
        context.getSharedPreferences(CANARY_PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .remove(CANARY_PENDING_INSTALL_PATH)
            .remove(CANARY_PENDING_INSTALL_SHA256)
            .remove(CANARY_PENDING_INSTALL_VERSION_CODE)
            .remove(CANARY_PENDING_INSTALL_VERSION_NAME)
            .apply()
    }

    private fun readPendingInstall(context: Context): Map<String, Any?>? {
        val prefs = context.getSharedPreferences(CANARY_PREFS_NAME, Context.MODE_PRIVATE)
        val path = prefs.getString(CANARY_PENDING_INSTALL_PATH, null)
        val sha256 = prefs.getString(CANARY_PENDING_INSTALL_SHA256, null)
        val versionCode = prefs.getLong(CANARY_PENDING_INSTALL_VERSION_CODE, 0L)
        val versionName = prefs.getString(CANARY_PENDING_INSTALL_VERSION_NAME, null)
        if (path.isNullOrBlank() ||
            sha256 == null ||
            !Regex("^[0-9a-f]{64}$").matches(sha256) ||
            versionCode <= 0L ||
            versionName.isNullOrBlank()
        ) {
            clearPendingInstall(context)
            return null
        }
        try {
            validateCacheFile(context, path)
        } catch (_: InstallException) {
            clearPendingInstall(context)
            return null
        }
        return hashMapOf(
            "path" to path,
            "sha256" to sha256,
            "versionCode" to versionCode,
            "versionName" to versionName,
        )
    }

    private fun openInstallPermissionSettings(
        context: Context,
        result: MethodChannel.Result,
    ) {
        val packageManager = context.packageManager
        if (packageManager.canRequestPackageInstalls()) {
            result.success(true)
            return
        }
        val intent = Intent(
            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
            Uri.parse("package:${context.packageName}"),
        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            context.startActivity(intent)
            result.success(true)
        } catch (error: Exception) {
            result.error(
                "SETTINGS_UNAVAILABLE",
                error.message ?: "Could not open install permission settings.",
                null,
            )
        }
    }

    private fun handleInstallApk(
        context: Context,
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        val path = call.argument<String>("path")
        val sha256 = call.argument<String>("sha256")?.lowercase()
        val versionCode =
            (call.argument<Any>("versionCode") as? Number)?.toLong()
        val versionName = call.argument<String>("versionName")

        if (path.isNullOrBlank() ||
            sha256 == null ||
            !Regex("^[0-9a-f]{64}$").matches(sha256) ||
            versionCode == null ||
            versionCode <= 0 ||
            versionName.isNullOrBlank()
        ) {
            result.error(
                "INVALID_ARGUMENTS",
                "Missing or invalid update installer arguments.",
                null,
            )
            return
        }

        if (!context.packageManager.canRequestPackageInstalls()) {
            rememberPendingInstall(context, path, sha256, versionCode, versionName)
            result.success("permissionRequired")
            return
        }

        executor.execute {
            try {
                installOnBackground(
                    context,
                    path,
                    sha256,
                    versionCode,
                    versionName,
                )
                postResult { result.success("started") }
            } catch (_: PermissionMissingException) {
                rememberPendingInstall(context, path, sha256, versionCode, versionName)
                postResult { result.success("permissionRequired") }
            } catch (error: InstallException) {
                postResult { result.error(error.code, error.message, null) }
            } catch (error: SecurityException) {
                if (!context.packageManager.canRequestPackageInstalls()) {
                    rememberPendingInstall(context, path, sha256, versionCode, versionName)
                    postResult { result.success("permissionRequired") }
                } else {
                    postResult {
                        result.error(
                            "INSTALL_FAILED",
                            error.message ?: "Could not start the installer.",
                            null,
                        )
                    }
                }
            } catch (error: Exception) {
                postResult {
                    result.error(
                        "INSTALL_FAILED",
                        error.message ?: "Could not start the installer.",
                        null,
                    )
                }
            }
        }
    }

    private fun postResult(block: () -> Unit) {
        val handler = mainHandler
        if (handler != null) {
            handler.post(block)
        } else {
            Handler(Looper.getMainLooper()).post(block)
        }
    }

    private fun installOnBackground(
        context: Context,
        path: String,
        expectedSha256: String,
        expectedVersionCode: Long,
        expectedVersionName: String,
    ) {
        val packageManager = context.packageManager
        if (!packageManager.canRequestPackageInstalls()) {
            throw PermissionMissingException()
        }

        val file = validateCacheFile(context, path)
        verifyArchive(
            context,
            file,
            expectedVersionCode,
            expectedVersionName,
        )

        val installer = packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(
            PackageInstaller.SessionParams.MODE_FULL_INSTALL,
        ).apply {
            setAppPackageName(context.packageName)
            setSize(file.length())
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_REQUIRED)
            }
        }

        val sessionId = installer.createSession(params)
        val session = installer.openSession(sessionId)
        var committed = false
        try {
            val digest = MessageDigest.getInstance("SHA-256")
            val size = file.length()
            if (size <= 0L) {
                throw InstallException("APK_INVALID", "Update file is empty.")
            }
            session.openWrite("base.apk", 0L, size).use { output ->
                file.inputStream().use { input ->
                    val buffer = ByteArray(64 * 1024)
                    while (true) {
                        val read = input.read(buffer)
                        if (read == -1) break
                        output.write(buffer, 0, read)
                        digest.update(buffer, 0, read)
                    }
                }
                session.fsync(output)
            }
            val actualSha256 = digest.digest().toHex()
            if (actualSha256 != expectedSha256) {
                throw InstallException(
                    "APK_DIGEST_MISMATCH",
                    "Downloaded update failed installer verification.",
                )
            }

            val statusIntent = Intent(
                context,
                CanaryInstallResultReceiver::class.java,
            ).setAction(CANARY_ACTION_INSTALL_STATUS)
            var flags = PendingIntent.FLAG_UPDATE_CURRENT
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                flags = flags or PendingIntent.FLAG_MUTABLE
            }
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                sessionId,
                statusIntent,
                flags,
            )
            session.commit(pendingIntent.intentSender)
            committed = true
            clearPendingInstall(context)
        } catch (error: Exception) {
            if (!committed) {
                try {
                    installer.abandonSession(sessionId)
                } catch (_: Exception) {}
            }
            throw error
        } finally {
            try {
                session.close()
            } catch (_: Exception) {}
        }
    }

    private fun validateCacheFile(context: Context, path: String): File {
        val file = File(path)
        if (!file.exists() || !file.isFile) {
            throw InstallException("APK_NOT_FOUND", "Update file was not found.")
        }
        val canonicalFile = try {
            file.canonicalFile
        } catch (_: Exception) {
            throw InstallException("APK_UNTRUSTED", "Update file path is invalid.")
        }
        val updateDir = File(context.cacheDir, CANARY_UPDATE_DIR).let {
            try {
                it.canonicalFile
            } catch (_: Exception) {
                it.absoluteFile
            }
        }
        if (canonicalFile.parentFile != updateDir ||
            canonicalFile.name != CANARY_APK_NAME
        ) {
            throw InstallException(
                "APK_UNTRUSTED",
                "Update file is outside the update cache.",
            )
        }
        return canonicalFile
    }

    @Suppress("DEPRECATION")
    private fun verifyArchive(
        context: Context,
        file: File,
        expectedVersionCode: Long,
        expectedVersionName: String,
    ) {
        val packageManager = context.packageManager
        val archiveInfo = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageArchiveInfo(
                    file.absolutePath,
                    PackageManager.PackageInfoFlags.of(
                        PackageManager.GET_SIGNING_CERTIFICATES.toLong(),
                    ),
                )
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                packageManager.getPackageArchiveInfo(
                    file.absolutePath,
                    PackageManager.GET_SIGNING_CERTIFICATES,
                )
            } else {
                packageManager.getPackageArchiveInfo(
                    file.absolutePath,
                    PackageManager.GET_SIGNATURES,
                )
            }
        } catch (_: Exception) {
            null
        } ?: throw InstallException("APK_INVALID", "Update file is not a valid APK.")

        if (archiveInfo.packageName != context.packageName) {
            throw InstallException(
                "APK_PACKAGE_MISMATCH",
                "Update package does not match Flick Nightly.",
            )
        }
        val archiveVersionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            archiveInfo.longVersionCode
        } else {
            archiveInfo.versionCode.toLong()
        }
        if (archiveVersionCode != expectedVersionCode) {
            throw InstallException(
                "APK_VERSION_MISMATCH",
                "Update versionCode does not match the release metadata.",
            )
        }
        if (archiveInfo.versionName != expectedVersionName) {
            throw InstallException(
                "APK_VERSION_MISMATCH",
                "Update versionName does not match the release metadata.",
            )
        }

        val installedInfo = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(
                    context.packageName,
                    PackageManager.PackageInfoFlags.of(
                        PackageManager.GET_SIGNING_CERTIFICATES.toLong(),
                    ),
                )
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                packageManager.getPackageInfo(
                    context.packageName,
                    PackageManager.GET_SIGNING_CERTIFICATES,
                )
            } else {
                packageManager.getPackageInfo(
                    context.packageName,
                    PackageManager.GET_SIGNATURES,
                )
            }
        } catch (_: Exception) {
            throw InstallException(
                "APK_INVALID",
                "Could not inspect the installed Nightly build.",
            )
        }
        val installedVersionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            installedInfo.longVersionCode
        } else {
            installedInfo.versionCode.toLong()
        }
        if (archiveVersionCode <= installedVersionCode) {
            throw InstallException(
                "APK_VERSION_MISMATCH",
                "Update versionCode is not newer than the installed build.",
            )
        }

        val archiveCertificates = signingCertificates(archiveInfo)
        val installedCertificates = signingCertificates(installedInfo)
        if (archiveCertificates.isEmpty() ||
            installedCertificates.isEmpty() ||
            !installedCertificates.containsAll(archiveCertificates)
        ) {
            throw InstallException(
                "APK_SIGNATURE_MISMATCH",
                "Update is not signed by the same key as Flick Nightly.",
            )
        }
    }

    @Suppress("DEPRECATION")
    private fun signingCertificates(info: PackageInfo): Set<String> {
        val signatures: Array<Signature>? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val signingInfo = info.signingInfo ?: return emptySet()
            if (signingInfo.hasMultipleSigners()) {
                signingInfo.apkContentsSigners
            } else {
                signingInfo.signingCertificateHistory
            }
        } else {
            info.signatures
        }
        if (signatures == null) return emptySet()
        return signatures.map { signature ->
            MessageDigest.getInstance("SHA-256")
                .digest(signature.toByteArray())
                .toHex()
        }.toSet()
    }
}

class CanaryInstallResultReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != CANARY_ACTION_INSTALL_STATUS) return
        val status = intent.getIntExtra(
            PackageInstaller.EXTRA_STATUS,
            PackageInstaller.STATUS_FAILURE,
        )
        val statusMessage = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE)
        when (status) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                val confirmIntent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    intent.getParcelableExtra(
                        Intent.EXTRA_INTENT,
                        Intent::class.java,
                    )
                } else {
                    @Suppress("DEPRECATION")
                    (intent.getParcelableExtra(Intent.EXTRA_INTENT) as? Intent)
                }
                if (confirmIntent != null) {
                    confirmIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    try {
                        context.startActivity(confirmIntent)
                    } catch (error: Exception) {
                        CanaryUpdateBridge.publishResult(
                            context,
                            "failed",
                            error.message,
                        )
                    }
                } else {
                    CanaryUpdateBridge.publishResult(
                        context,
                        "failed",
                        "Missing installer confirmation.",
                    )
                }
            }
            PackageInstaller.STATUS_SUCCESS -> {
                CanaryUpdateBridge.publishResult(context, "success", null)
            }
            PackageInstaller.STATUS_FAILURE_ABORTED -> {
                CanaryUpdateBridge.publishResult(
                    context,
                    "canceled",
                    statusMessage,
                )
            }
            else -> {
                CanaryUpdateBridge.publishResult(
                    context,
                    "failed",
                    statusMessage ?: "Installer status $status",
                )
            }
        }
    }
}
