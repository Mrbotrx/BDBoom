package com.bdboom.app

import android.content.Intent
import com.bdboom.app.player.Media3PlatformViewFactory
import com.bdboom.app.updater.ApkInstallerHelper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val updaterChannelName = "com.bdboom.app/updater"
    private lateinit var apkInstallerHelper: ApkInstallerHelper

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        flutterEngine
            .platformViewsController
            .registry
            .registerViewFactory(
                "com.bdboom.app/media3_player",
                Media3PlatformViewFactory(flutterEngine.dartExecutor.binaryMessenger)
            )

        apkInstallerHelper = ApkInstallerHelper(this)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, updaterChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canRequestPackageInstalls" -> {
                        result.success(apkInstallerHelper.canRequestPackageInstalls())
                    }
                    "openUnknownSourcesSettings" -> {
                        apkInstallerHelper.openUnknownSourcesSettings()
                        result.success(true)
                    }
                    "installApk" -> {
                        val filePath = call.argument<String>("filePath")
                        if (filePath.isNullOrBlank()) {
                            result.error("INVALID_ARGS", "Missing APK filePath", null)
                        } else {
                            apkInstallerHelper.installApk(filePath, result)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (::apkInstallerHelper.isInitialized) {
            apkInstallerHelper.handleActivityResult(requestCode, resultCode)
        }
    }
}
