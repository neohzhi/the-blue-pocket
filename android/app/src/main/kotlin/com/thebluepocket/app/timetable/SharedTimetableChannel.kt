package com.thebluepocket.app.timetable

import android.app.Activity
import android.content.ContentResolver
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.util.concurrent.Executors

/**
 * Hands Dart a timetable file that another app opened with Blue Pocket ("Open with"), as bytes.
 * Dart checks the file and asks the person before anything changes.
 */
internal class SharedTimetableChannel(private val activity: Activity) {

    private var channel: MethodChannel? = null
    private var dartReady = false
    private var pending: ByteArray? = null
    private var initialStarted = false
    private var readSequence = 0L
    private val readExecutor = Executors.newFixedThreadPool(2) { runnable ->
        Thread(runnable, "shared-timetable-read").apply { isDaemon = true }
    }

    fun register(flutterEngine: FlutterEngine) {
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(::onCall)
        }
        if (!initialStarted) {
            initialStarted = true
            // Start reading off the UI thread right away without blocking takeInitial/runApp.
            read(activity.intent) { bytes -> bytes?.let(::deliver) }
        }
    }

    /** Returns any buffered launch file immediately without blocking the splash screen. */
    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "takeInitial") {
            dartReady = true
            val data = pending
            pending = null
            result.success(data)
        } else {
            result.notImplemented()
        }
    }

    /** The app was already running; Dart gets the file when it arrives (or buffered if not ready). */
    fun onNewIntent(intent: Intent) {
        read(intent) { bytes -> bytes?.let(::deliver) }
    }

    private fun deliver(bytes: ByteArray) {
        if (dartReady) {
            channel?.invokeMethod("opened", bytes)
        } else {
            pending = bytes
        }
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
        val seq = ++readSequence
        val appContext = activity.applicationContext
        readExecutor.execute {
            val data = try {
                appContext.contentResolver.openInputStream(uri)?.use { it.readUpTo(MAX_BYTES) }
            } catch (e: Exception) {
                null
            }
            activity.runOnUiThread {
                if (seq == readSequence && !activity.isFinishing && !activity.isDestroyed) {
                    deliver(data ?: ByteArray(0))
                }
            }
        }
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
        val stripped = stripUserIdPrefix(uri.authority) ?: return null
        // Never read the app's own providers on another app's behalf (including via `<userId>@`).
        if (isOwnAuthority(uri.authority, activity.packageName)) return null
        if (resolveProviderPackage(stripped) == activity.packageName) return null
        intent.putExtra(EXTRA_TAKEN, true)
        return uri
    }

    private fun resolveProviderPackage(authority: String): String? {
        return try {
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                activity.packageManager.resolveContentProvider(
                    authority,
                    PackageManager.ComponentInfoFlags.of(0),
                )
            } else {
                @Suppress("DEPRECATION")
                activity.packageManager.resolveContentProvider(authority, 0)
            }
            info?.packageName
        } catch (_: Exception) {
            null
        }
    }

    internal companion object {
        const val CHANNEL = "com.thebluepocket.app/shared_timetable"
        const val EXTRA_TAKEN = "com.thebluepocket.app.FILE_TAKEN"

        /** One byte over Dart's `kShareMaxBytes` (256 KB), so Dart can tell "too big" from "fits". */
        const val MAX_BYTES = 256 * 1024 + 1

        /** Removes leading `<userId>@` cross-user prefix used by Android's ContentResolver. */
        internal fun stripUserIdPrefix(rawAuthority: String?): String? {
            if (rawAuthority.isNullOrEmpty()) return null
            return rawAuthority.substringAfterLast('@').takeIf { it.isNotEmpty() }
        }

        internal fun isOwnAuthority(rawAuthority: String?, packageName: String): Boolean {
            val authority = stripUserIdPrefix(rawAuthority) ?: return true
            return authority.startsWith(packageName, ignoreCase = true)
        }
    }
}
