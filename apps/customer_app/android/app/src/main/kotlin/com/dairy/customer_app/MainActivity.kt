package com.dairy.customer_app

import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // dairy/device: a stable per-install device id for the intro-offer abuse guard
        // ("one intro offer per device"). ANDROID_ID survives app reinstalls and needs
        // no permission, so a family can't re-register on the same phone to get the offer again.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dairy/device").setMethodCallHandler { call, result ->
            when (call.method) {
                "getDeviceId" -> result.success(Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID))
                else -> result.notImplemented()
            }
        }
    }
}
