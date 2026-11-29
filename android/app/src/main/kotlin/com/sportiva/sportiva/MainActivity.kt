package com.sportiva.sportiva

import android.app.UiModeManager
import android.content.Context
import android.content.res.Configuration
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Canale usato da lib/core/layout/device_info.dart per riconoscere Android TV.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sportiva/device").setMethodCallHandler { call, result ->
            when (call.method) {
                "isTv" -> {
                    val uiMode = getSystemService(Context.UI_MODE_SERVICE) as UiModeManager
                    val isTv = uiMode.currentModeType == Configuration.UI_MODE_TYPE_TELEVISION ||
                        packageManager.hasSystemFeature("android.software.leanback")
                    result.success(isTv)
                }
                else -> result.notImplemented()
            }
        }
    }
}
