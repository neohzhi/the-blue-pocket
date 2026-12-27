package com.thebluepocket.app.widget

import android.app.Activity
import android.os.Handler
import android.os.Looper
import es.antonborri.home_widget.HomeWidgetPlugin
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/**
 * Atomic single-commit batch writer for `HomeWidgetPreferences` so updating a
 * bus widget snapshot performs 1 background `SharedPreferences.commit()` instead
 * of ~39 sequential main-thread fsyncs. Uses the exact same preference file and
 * keys as `HomeWidget.saveWidgetData` (zero storage schema change).
 */
class BusWidgetBatchChannel(private val activity: Activity) {

    private val mainHandler = Handler(Looper.getMainLooper())
    private val executor = Executors.newSingleThreadExecutor { runnable ->
        Thread(runnable, "bus-widget-batch").apply { isDaemon = true }
    }

    fun register(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler(::onCall)
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "saveBatch") {
            result.notImplemented()
            return
        }
        val raw = call.arguments as? Map<*, *>
        if (raw == null) {
            result.error("bad_args", "Expected Map<String, String>", null)
            return
        }
        val entries = HashMap<String, String>(raw.size)
        for ((k, v) in raw) {
            if (k is String && v is String) entries[k] = v
        }
        val appContext = activity.applicationContext
        executor.execute {
            try {
                val editor = HomeWidgetPlugin.getData(appContext).edit()
                for ((k, v) in entries) editor.putString(k, v)
                editor.putString(BusWidgetKeys.WRITE_IN_PROGRESS, "")
                val ok = editor.commit()
                mainHandler.post { result.success(ok) }
            } catch (e: Exception) {
                mainHandler.post { result.error("save_failed", e.message, null) }
            }
        }
    }

    companion object {
        const val CHANNEL = "com.thebluepocket.app/bus_widget_batch"
    }
}
