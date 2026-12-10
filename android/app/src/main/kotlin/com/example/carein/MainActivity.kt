package com.example.carein

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "carein/screen_flash"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setMaxBrightness" -> {
                        runOnUiThread {
                            val params = window.attributes
                            params.screenBrightness = 1.0f
                            window.attributes = params
                        }
                        result.success(true)
                    }
                    "restoreBrightness" -> {
                        runOnUiThread {
                            val params = window.attributes
                            params.screenBrightness =
                                WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
                            window.attributes = params
                        }
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
