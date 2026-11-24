package com.jovx.admin

import android.content.Context
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

/**
 * In-app updates: before the system installer is opened, proves that a downloaded APK is this
 * app (same package name) signed with the certificate this installed app is signed with.
 * Anything unexpected answers false; the updater then deletes the file.
 */
object AppUpdateVerifier {
    private const val CHANNEL = "jovx/app_update"

    fun register(messenger: BinaryMessenger, context: Context) {
        val app = context.applicationContext
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method != "verifyApk") { result.notImplemented(); return@setMethodCallHandler }
            val path = call.argument<String>("path") ?: ""
            // Parsing a large APK is slow: keep it off the UI thread.
            Thread {
                val genuine = isOwnSignedApk(app, path)
                Handler(Looper.getMainLooper()).post { result.success(genuine) }
            }.start()
        }
    }

    private fun isOwnSignedApk(context: Context, path: String): Boolean = try {
        val file = File(path).canonicalFile
        val cache = context.cacheDir.canonicalPath + File.separator
        val manager = context.packageManager
        val name = context.packageName
        if (!file.isFile || !file.path.startsWith(cache)) {
            false
        } else {
            val archive = signers(name) { flags -> manager.getPackageArchiveInfo(file.path, flags) }
            val installed = signers(name) { flags -> manager.getPackageInfo(name, flags) }
            archive.isNotEmpty() && archive == installed
        }
    } catch (error: Exception) {
        false
    }

    /** SHA-256 of the package's current signing certificate(s); empty when it is not [name]. */
    @Suppress("DEPRECATION")
    private fun signers(name: String, load: (Int) -> PackageInfo?): Set<String> {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val info = load(PackageManager.GET_SIGNING_CERTIFICATES)
            if (info != null && info.packageName != name) return emptySet()
            val signing = info?.signingInfo
            val current: Array<Signature>? = when {
                signing == null -> null
                signing.hasMultipleSigners() -> signing.apkContentsSigners
                // The history is oldest first: the last entry is the certificate in use now.
                else -> signing.signingCertificateHistory?.lastOrNull()?.let { arrayOf(it) }
            }
            if (!current.isNullOrEmpty()) return digests(current)
        }
        // Below Android 9, and where an archive reports no signing info, read it the old way.
        val info = load(PackageManager.GET_SIGNATURES) ?: return emptySet()
        if (info.packageName != name) return emptySet()
        return digests(info.signatures ?: return emptySet())
    }

    private fun digests(certificates: Array<Signature>): Set<String> = certificates.map { certificate ->
        MessageDigest.getInstance("SHA-256").digest(certificate.toByteArray())
            .joinToString("") { byte -> "%02x".format(byte) }
    }.toSet()
}
