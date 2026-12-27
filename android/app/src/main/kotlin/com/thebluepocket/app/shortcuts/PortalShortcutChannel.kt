package com.thebluepocket.app.shortcuts

import android.app.Activity
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/** Dart's way to pin and sync Home Screen shortcuts for Student Hub portals (see [PortalShortcuts]). */
internal class PortalShortcutChannel(private val activity: Activity) {

    private val mainHandler = Handler(Looper.getMainLooper())
    private val syncExecutor = Executors.newSingleThreadExecutor { runnable ->
        Thread(runnable, "portal-shortcut-sync").apply { isDaemon = true }
    }

    fun register(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PortalShortcuts.CHANNEL)
            .setMethodCallHandler(::onCall)
    }

    /** Answers one call from Dart; any failure is reported as an error Dart treats as "didn't work". */
    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        // Pinning relies on API 26's confirmation flow; older devices report "unsupported".
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            when (call.method) {
                "isPinSupported", "isSyncSupported", "requestPin", "sync" -> result.success(false)
                "pinnedIds" -> result.success(emptyList<String>())
                else -> result.notImplemented()
            }
            return
        }

        try {
            when (call.method) {
                "isPinSupported" -> result.success(PortalShortcuts.isPinSupported(activity))

                "isSyncSupported" -> result.success(true)

                "requestPin" -> {
                    val spec = PortalShortcutSpec.fromMap(call.arguments as? Map<*, *>)
                    result.success(spec != null && PortalShortcuts.requestPin(activity, spec))
                }

                "pinnedIds" -> result.success(PortalShortcuts.pinnedIds(activity))

                "sync" -> {
                    val args = call.arguments as? Map<*, *>
                    val specs = (args?.get("items") as? List<*>)
                        ?.mapNotNull { PortalShortcutSpec.fromMap(it as? Map<*, *>) }
                        .orEmpty()
                    val dynamicIds = (args?.get("dynamicIds") as? List<*>)
                        ?.filterIsInstance<String>()
                        .orEmpty()
                    val message = args?.get("disabledMessage") as? String ?: ""
                    val appContext = activity.applicationContext
                    syncExecutor.execute {
                        try {
                            val ok = PortalShortcuts.sync(appContext, specs, dynamicIds, message)
                            mainHandler.post { result.success(ok) }
                        } catch (e: Exception) {
                            mainHandler.post { result.error("portal_shortcut_error", e.message, null) }
                        }
                    }
                }

                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            // Locked user, rate limiting, launcher quirks: Dart treats this as "didn't work".
            result.error("portal_shortcut_error", e.message, null)
        }
    }
}
