package com.thebluepocket.app

import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PortalShortcuts.CHANNEL)
            .setMethodCallHandler(::onPortalShortcutCall)
    }

    /** Home Screen shortcuts for Student Hub portals (see PortalShortcuts.kt). */
    private fun onPortalShortcutCall(call: MethodCall, result: MethodChannel.Result) {
        // Pinning relies on API 26's confirmation flow; older devices report "unsupported".
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            when (call.method) {
                "isPinSupported", "requestPin", "sync" -> result.success(false)
                "pinnedIds" -> result.success(emptyList<String>())
                else -> result.notImplemented()
            }
            return
        }

        try {
            when (call.method) {
                "isPinSupported" -> result.success(PortalShortcuts.isPinSupported(this))

                "requestPin" -> {
                    val spec = PortalShortcutSpec.fromMap(call.arguments as? Map<*, *>)
                    result.success(spec != null && PortalShortcuts.requestPin(this, spec))
                }

                "pinnedIds" -> result.success(PortalShortcuts.pinnedIds(this))

                "sync" -> {
                    val args = call.arguments as? Map<*, *>
                    val specs = (args?.get("items") as? List<*>)
                        ?.mapNotNull { PortalShortcutSpec.fromMap(it as? Map<*, *>) }
                        .orEmpty()
                    val dynamicIds = (args?.get("dynamicIds") as? List<*>)
                        ?.filterIsInstance<String>()
                        .orEmpty()
                    val message = args?.get("disabledMessage") as? String ?: ""
                    result.success(PortalShortcuts.sync(this, specs, dynamicIds, message))
                }

                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            // Locked user, rate limiting, launcher quirks: Dart treats this as "didn't work".
            result.error("portal_shortcut_error", e.message, null)
        }
    }
}
