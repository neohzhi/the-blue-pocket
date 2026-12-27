package com.thebluepocket.app

import android.content.Intent
import com.thebluepocket.app.shortcuts.PortalShortcutChannel
import com.thebluepocket.app.timetable.SharedTimetableChannel
import com.thebluepocket.app.widget.BusWidgetBatchChannel
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {

    private val sharedTimetable = SharedTimetableChannel(this)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        PortalShortcutChannel(this).register(flutterEngine)
        sharedTimetable.register(flutterEngine)
        BusWidgetBatchChannel(this).register(flutterEngine)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        sharedTimetable.onNewIntent(intent)
    }
}
