package com.thebluepocket.app.timetable

import android.app.Activity
import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.InputStream

/**
 * Hands Dart a timetable file that another app opened with Blue Pocket ("Open with"), as bytes.
 * Dart checks the file and asks the person before anything changes.
 */
internal class SharedTimetableChannel(private val activity: Activity) {

    private var channel: MethodChannel? = null

    fun register(flutterEngine: FlutterEngine) {
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(::onCall)
        }
    }

    /** The file that started the app, once; null when the app was not opened with a file. */
    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "takeInitial") {
            read(activity.intent) { result.success(it) }
        } else {
            result.notImplemented()
        }
    }

    /** The app was already running; Dart gets the file when it arrives. */
    fun onNewIntent(intent: Intent) {
        read(intent) { bytes -> bytes?.let { channel?.invokeMethod("opened", it) } }
    }

    /**
     * Reads off the main thread, so a slow provider cannot freeze the app. A file that cannot be
     * read arrives empty, and Dart reports it as not a timetable.
     */
    private fun read(intent: Intent, deliver: (ByteArray?) -> Unit) {
        val uri = takeFileUri(intent)
        if (uri == null) {
            deliver(null)
            return
        }
        Thread {
            val data = try {
                activity.contentResolver.openInputStream(uri)?.use { it.readUpTo(MAX_BYTES) }
            } catch (e: Exception) {
                null
            }
            activity.runOnUiThread {
                if (!activity.isFinishing && !activity.isDestroyed) deliver(data ?: ByteArray(0))
            }
        }.start()
    }

    private fun InputStream.readUpTo(limit: Int): ByteArray {
        val out = ByteArrayOutputStream()
        val buffer = ByteArray(8 * 1024)
        while (out.size() < limit) {
            val n = read(buffer, 0, minOf(buffer.size, limit - out.size()))
            if (n < 0) break
            out.write(buffer, 0, n)
        }
        return out.toByteArray()
    }

    /** The file this intent opens, once. Re-delivery from Recents or a restart is ignored. */
    private fun takeFileUri(intent: Intent): Uri? {
        if (intent.action != Intent.ACTION_VIEW) return null
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return null
        if (intent.getBooleanExtra(EXTRA_TAKEN, false)) return null
        val uri = intent.data ?: return null
        if (uri.scheme != ContentResolver.SCHEME_CONTENT) return null
        // Never read the app's own providers on another app's behalf.
        if (uri.authority?.startsWith(activity.packageName) == true) return null
        intent.putExtra(EXTRA_TAKEN, true)
        return uri
    }

    private companion object {
        const val CHANNEL = "com.thebluepocket.app/shared_timetable"
        const val EXTRA_TAKEN = "com.thebluepocket.app.FILE_TAKEN"

        /** One byte over Dart's `kShareMaxBytes` (256 KB), so Dart can tell "too big" from "fits". */
        const val MAX_BYTES = 256 * 1024 + 1
    }
}
