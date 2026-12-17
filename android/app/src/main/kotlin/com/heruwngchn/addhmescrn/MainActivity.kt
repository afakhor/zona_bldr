package com.heruwngchn.addhmescrn

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var ruteAwal: Map<String, String>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ruteAwal = bacaRute(intent)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "zona_bldr/deeplink")
        channel?.setMethodCallHandler { call, result ->
            if (call.method == "ruteAwal") {
                result.success(ruteAwal)
                ruteAwal = null
            } else {
                result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val rute = bacaRute(intent)
        if (rute != null) channel?.invokeMethod("buka", rute)
    }

    private fun bacaRute(intent: Intent?): Map<String, String>? {
        val rute = intent?.getStringExtra("rute") ?: return null
        val hasil = mutableMapOf("rute" to rute)
        intent.getStringExtra("atletId")?.let { hasil["atletId"] = it }
        return hasil
    }
}
