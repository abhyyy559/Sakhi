package com.sakhi.app.sakhi

import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// Health Connect on Android 14+ uses registerForActivityResult, which needs
// a ComponentActivity. FlutterActivity is not one; FlutterFragmentActivity is.
class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val SECURE_WINDOW_CHANNEL = "sakhi.app/secure_window"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // FLAG_SECURE toggle for the lock screen / PIN entry: blocks
        // screenshots and hides the app in the recents switcher while
        // sensitive screens are shown. No other window flags are touched.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SECURE_WINDOW_CHANNEL,
        ).setMethodCallHandler { call, result ->
            if (call.method == "setSecure") {
                val secure = call.argument<Boolean>("secure") ?: true
                runOnUiThread {
                    if (secure) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    }
                }
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }
}
