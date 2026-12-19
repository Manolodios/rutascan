package com.manolodios.rutascan

import android.os.Build
import android.os.SystemClock
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.manolodios.rutascan/clock",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "read" -> {
                    val elapsed = SystemClock.elapsedRealtime()
                    val bootCount = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                        try {
                            Settings.Global.getInt(
                                contentResolver,
                                Settings.Global.BOOT_COUNT,
                                0,
                            )
                        } catch (_: Exception) {
                            0
                        }
                    } else {
                        0
                    }
                    result.success(
                        mapOf(
                            "elapsedMs" to elapsed,
                            "bootCount" to bootCount,
                        ),
                    )
                }
                else -> result.notImplemented()
            }
        }
    }
}
