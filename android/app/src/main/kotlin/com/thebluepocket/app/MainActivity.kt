package com.thebluepocket.app

import com.thebluepocket.app.shortcuts.PortalShortcutChannel
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        PortalShortcutChannel(this).register(flutterEngine)
    }
}
