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
 * In-app updates: before the system installer is opened ([AppUpdateInstaller]), proves that a
 * downloaded APK is this app.
 *
 * Rule: the archive has this app's package name, and the certificate this installed app is signed
 * with now is among the archive's signing certificates, its rotation history included (so the same
 * key passes, and so does a properly rotated key, as Android itself accepts). With several signers
 * on either side the two sets must be equal. Anything unexpected answers false; the updater then
 * deletes the file.
 */
object AppUpdateVerifier {
    private const val CHANNEL = "jovx/app_update"

    private class Certificates(val digests: Set<String>, val severalSigners: Boolean)

    /** [context] is the activity: the installer is started from the screen the user is looking at. */
    fun register(messenger: BinaryMessenger, context: Context) {
        val app = context.applicationContext
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            val path = call.argument<String>("path") ?: ""
            when (call.method) {
                // Parsing a large APK is slow: keep it off the UI thread.
                "verifyApk" -> Thread {
                    val genuine = isOwnSignedApk(app, path)
                    Handler(Looper.getMainLooper()).post { result.success(genuine) }
                }.start()
                "openInstaller" -> result.success(AppUpdateInstaller.open(context, path))
                else -> result.notImplemented()
            }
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
            val archive = certificates(name, history = true) { manager.getPackageArchiveInfo(file.path, it) }
            val installed = certificates(name, history = false) { manager.getPackageInfo(name, it) }
            when {
                archive == null || installed == null || installed.digests.isEmpty() -> false
                archive.severalSigners || installed.severalSigners -> archive.digests == installed.digests
                else -> archive.digests.containsAll(installed.digests)
            }
        }
    } catch (error: Throwable) {
        false
    }

    /** Signing certificates of a package named [name]; with [history], past certificates of a single signer too. */
    @Suppress("DEPRECATION")
    private fun certificates(name: String, history: Boolean, load: (Int) -> PackageInfo?): Certificates? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val info = load(PackageManager.GET_SIGNING_CERTIFICATES)
            if (info != null && info.packageName != name) return null
            val signing = info?.signingInfo
            if (signing != null && signing.hasMultipleSigners()) {
                val signers = signing.apkContentsSigners
                if (!signers.isNullOrEmpty()) return Certificates(digests(signers), severalSigners = true)
            } else if (signing != null) {
                // Oldest first: the last entry is the certificate in use now.
                val past = signing.signingCertificateHistory
                if (!past.isNullOrEmpty()) {
                    return Certificates(digests(if (history) past else arrayOf(past.last())), severalSigners = false)
                }
            }
        }
        // Below Android 9, and where no signing info is reported, read the signatures the old way.
        val info = load(PackageManager.GET_SIGNATURES) ?: return null
        val signatures = info.signatures
        if (info.packageName != name || signatures.isNullOrEmpty()) return null
        return Certificates(digests(signatures), severalSigners = signatures.size > 1)
    }

    private fun digests(certificates: Array<Signature>): Set<String> = certificates.map { certificate ->
        MessageDigest.getInstance("SHA-256").digest(certificate.toByteArray())
            .joinToString("") { byte -> "%02x".format(byte) }
    }.toSet()
}
