package com.bdboom.app.updater

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodChannel
import java.io.File

class ApkInstallerHelper(private val activity: Activity) {

    companion object {
        private const val REQUEST_INSTALL_APK = 9402
    }

    private var pendingInstallResult: MethodChannel.Result? = null

    fun canRequestPackageInstalls(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            activity.packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    fun openUnknownSourcesSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:${activity.packageName}")
            )
            activity.startActivity(intent)
        }
    }

    @Suppress("DEPRECATION")
    fun installApk(filePath: String, result: MethodChannel.Result) {
        val apkFile = File(filePath)
        if (!apkFile.exists()) {
            result.error("FILE_NOT_FOUND", "APK file does not exist.", null)
            return
        }

        if (!canRequestPackageInstalls()) {
            result.error(
                "PERMISSION_REQUIRED",
                "Install unknown apps permission is required before launching installer.",
                null
            )
            return
        }

        try {
            val contentUri: Uri = FileProvider.getUriForFile(
                activity,
                "${activity.packageName}.fileprovider",
                apkFile
            )

            val installIntent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(contentUri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                putExtra(Intent.EXTRA_RETURN_RESULT, true)
            }

            pendingInstallResult?.success("cancelled")
            pendingInstallResult = result
            activity.startActivityForResult(installIntent, REQUEST_INSTALL_APK)
        } catch (e: Exception) {
            pendingInstallResult = null
            result.error("INSTALL_LAUNCH_FAILED", e.localizedMessage ?: "Failed to open installer", null)
        }
    }

    fun handleActivityResult(requestCode: Int, resultCode: Int) {
        if (requestCode != REQUEST_INSTALL_APK) return
        val callback = pendingInstallResult ?: return
        pendingInstallResult = null
        when (resultCode) {
            Activity.RESULT_OK -> callback.success("installed")
            Activity.RESULT_CANCELED -> callback.success("cancelled")
            else -> callback.success("failed")
        }
    }
}
