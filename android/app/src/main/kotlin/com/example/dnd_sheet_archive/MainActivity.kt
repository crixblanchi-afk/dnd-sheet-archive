package com.example.dnd_sheet_archive

import io.flutter.embedding.android.FlutterActivity

import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var picco: PiccoBle? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        picco = PiccoBle(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, results: IntArray) {
        super.onRequestPermissionsResult(code, permissions, results)
        if (code == PiccoBle.PERMISSION) picco?.resumePermission()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        picco?.dispose()
        picco = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
