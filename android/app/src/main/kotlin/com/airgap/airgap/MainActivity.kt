package com.airgap.airgap

import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.airgap.airgap/hybrid_ai",
        ).setMethodCallHandler(HybridAiHandler())
        Log.d("AIRGAP", "Hybrid AI channel registered")
    }
}
