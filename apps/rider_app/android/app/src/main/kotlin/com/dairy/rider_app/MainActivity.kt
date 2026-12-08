package com.dairy.rider_app

import android.os.Build
import android.os.SystemClock
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * "dairy/clock": a clock the rider can't change.
 *
 * - elapsedRealtime: ms since boot, keeps counting in deep sleep, and is NOT
 *   affected by changing the date/time in Settings.
 * - BOOT_COUNT: increases on every reboot. elapsedRealtime restarts from 0 on
 *   reboot, so the server uses this to tell whether two readings are comparable.
 */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dairy/clock").setMethodCallHandler { call, result ->
            when (call.method) {
                "read" -> result.success(
                    mapOf(
                        "elapsedMs" to SystemClock.elapsedRealtime(),
                        "bootCount" to bootCount(),
                    ),
                )
                else -> result.notImplemented()
            }
        }
    }

    // BOOT_COUNT exists from API 24; on older phones every reading shares 0,
    // which only means the server can't detect a reboot there.
    private fun bootCount(): Int =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            Settings.Global.getInt(contentResolver, Settings.Global.BOOT_COUNT, 0)
        } else {
            0
        }
}
