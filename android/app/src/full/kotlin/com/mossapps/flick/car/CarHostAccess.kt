package com.mossapps.flick.car

import android.content.Context
import android.content.pm.PackageManager
import android.os.Process
import androidx.car.app.HostInfo
import androidx.car.app.validation.HostValidator
import androidx.core.content.pm.PackageInfoCompat

internal class CarHostAccess(private val context: Context) {
    private val validator = validator(context)

    fun canBrowse(packageName: String, uid: Int): Boolean {
        val packages = context.packageManager
        if (packages.getPackagesForUid(uid)?.contains(packageName) != true) return false
        if (uid == Process.SYSTEM_UID || uid == Process.myUid()) return true
        if (packageName == ASSISTANT) {
            return try {
                PackageInfoCompat.hasSignatures(packages, packageName, assistantSigningCert, false)
            } catch (_: PackageManager.NameNotFoundException) {
                false
            }
        }
        return validator.isValidHost(HostInfo(packageName, uid))
    }

    companion object {
        private const val ASSISTANT = "com.google.android.googlequicksearchbox"
        // Google Assistant on phones: developer.android.com/media/implement/assistant#signatures
        private const val ASSISTANT_SHA256 =
            "f0fd6c5b410f25cb25c3b53346c8972fae30f8ee7411df910480ad6b2d60db83"
        private val assistantSigningCert = mapOf(
            ASSISTANT_SHA256.chunked(2).map { it.toInt(16).toByte() }.toByteArray() to
                PackageManager.CERT_INPUT_SHA256,
        )

        fun validator(context: Context): HostValidator = HostValidator.Builder(context)
            .addAllowedHosts(androidx.car.app.R.array.hosts_allowlist_sample)
            .build()
    }
}
