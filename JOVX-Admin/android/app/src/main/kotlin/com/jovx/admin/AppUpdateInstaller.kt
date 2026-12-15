package com.jovx.admin

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import androidx.core.content.FileProvider
import java.io.File

/** Serves the downloaded update, and nothing else, to the system installer (res/xml/app_update_file_paths.xml). */
class AppUpdateFileProvider : FileProvider()

/**
 * In-app updates: hands a verified APK to the installer that is part of the system.
 *
 * "View this APK" asked of Android in general goes to whichever app the phone opens APK files
 * with, and that can be a file-sharing or file-manager app the user installed: the update then
 * never reaches an installer. The request is therefore addressed to the system's own package
 * installer by name. Only when the phone shows no such installer is it asked in general, as a
 * last resort.
 */
object AppUpdateInstaller {
    private const val APK = "application/vnd.android.package-archive"

    /** True when an installer was started for the file at [path]; false when it could not be. */
    fun open(context: Context, path: String): Boolean = try {
        val file = File(path).canonicalFile
        if (!file.isFile) {
            false
        } else {
            // Throws for any file outside the update cache folder.
            val uri = FileProvider.getUriForFile(context, context.packageName + ".app_update", file)
            val intent = Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, APK)
                .addCategory(Intent.CATEGORY_DEFAULT)
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            systemInstaller(context.packageManager, intent)?.let { intent.setClassName(it.first, it.second) }
            context.startActivity(intent)
            true
        }
    } catch (error: Throwable) {
        false
    }

    /** Package and activity of the system's installer for [intent], or null when it cannot be told. */
    @Suppress("DEPRECATION")
    private fun systemInstaller(manager: PackageManager, intent: Intent): Pair<String, String>? {
        // Apps on the system image only: an installed app cannot put itself in this list.
        val handlers = manager
            .queryIntentActivities(intent, PackageManager.MATCH_DEFAULT_ONLY or PackageManager.MATCH_SYSTEM_ONLY)
            .mapNotNull { it.activityInfo }
            .filter { it.exported && it.enabled }
            .map { it.packageName to it.name }
        return choose(handlers)
    }

    /**
     * The installer among the system apps that can open an APK: the package installer when there
     * is one (com.android, com.google.android, com.miui, com.samsung.android ... .packageinstaller),
     * otherwise the only candidate. Several candidates with no package installer among them
     * (a system file manager next to an installer of another name) give no answer.
     */
    internal fun choose(handlers: List<Pair<String, String>>): Pair<String, String>? =
        handlers.firstOrNull { it.first.endsWith(".packageinstaller") }
            ?: handlers.firstOrNull { it.first.contains("packageinstaller") }
            ?: handlers.singleOrNull()
}
