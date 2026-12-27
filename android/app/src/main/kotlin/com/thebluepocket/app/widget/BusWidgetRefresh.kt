package com.thebluepocket.app.widget

import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.util.Log
import es.antonborri.home_widget.HomeWidgetBackgroundIntent

/** Asking Dart for a fresh snapshot, and knowing when the stored one can't be trusted yet. */
internal object BusWidgetRefresh {
    private const val TAG = BusWidgetKeys.LOG_TAG

    private const val WRITE_IN_PROGRESS_STALE_MS = 30 * 1000L // 30 seconds

    /** Oldest a snapshot may get before a refresh is requested even on the same day. */
    private const val MAX_SNAPSHOT_AGE_MS = 12 * 60 * 60 * 1000L // 12 hours

    /** Minimum gap between background-refresh requests, to avoid repeatedly starting the Flutter engine. */
    private const val REFRESH_REQUEST_MIN_GAP_MS = 15 * 60 * 1000L // 15 minutes

    private const val FORCED_HEAL_THROTTLE_MS = 15 * 60 * 1000L // 15 minutes

    private const val LAST_REFRESH_REQUEST_MS = "widget_last_refresh_request_ms"
    private const val LAST_FORCED_HEAL_MS = "widget_last_forced_heal_ms"

    /**
     * True while Dart is part-way through writing a snapshot, when painting would show a mix of
     * old and new values. A marker left behind by a crashed write stops counting after
     * [WRITE_IN_PROGRESS_STALE_MS].
     */
    fun isWriteInProgress(data: SharedPreferences): Boolean {
        val startedAt = data.getString(BusWidgetKeys.WRITE_IN_PROGRESS, "")?.toLongOrNull() ?: return false
        val elapsed = System.currentTimeMillis() - startedAt
        return elapsed in 0 until WRITE_IN_PROGRESS_STALE_MS
    }

    /** Requests a Dart recompute only when the date changed or the snapshot is very old;
     *  otherwise the stored departure list drives the widget. */
    fun maybeTriggerBackgroundRefresh(context: Context, data: SharedPreferences) {
        try {
            val hasPin = data.getString(BusWidgetKeys.HAS_PIN, "false") == "true"
            if (!hasPin) return // nothing pinned -- nothing to keep fresh

            val now = System.currentTimeMillis()
            val lastRefresh = data.getString(BusWidgetKeys.LAST_REFRESH_EPOCH_MS, null)?.toLongOrNull() ?: 0L

            val needsRefresh = lastRefresh == 0L ||
                now < lastRefresh ||
                !BusWidgetFormat.isSameLocalDay(lastRefresh, now) ||
                now - lastRefresh > MAX_SNAPSHOT_AGE_MS
            if (!needsRefresh) return

            val lastRequest = data.getString(LAST_REFRESH_REQUEST_MS, null)?.toLongOrNull() ?: 0L
            val sinceRequest = now - lastRequest
            if (sinceRequest in 0 until REFRESH_REQUEST_MIN_GAP_MS) return
            data.edit().putString(LAST_REFRESH_REQUEST_MS, now.toString()).apply()

            HomeWidgetBackgroundIntent.getBroadcast(
                context,
                Uri.parse("thebluepocket://refreshWidget"),
            ).send()
        } catch (e: Exception) {
            // Best effort; the next update can retry.
            Log.e(TAG, "maybeTriggerBackgroundRefresh: broadcast send failed", e)
        }
    }

    fun requestImmediateSelfHeal(context: Context, data: SharedPreferences) {
        try {
            val last = data.getString(LAST_FORCED_HEAL_MS, null)?.toLongOrNull() ?: 0L
            val now = System.currentTimeMillis()
            val elapsed = now - last
            if (elapsed in 0 until FORCED_HEAL_THROTTLE_MS) return
            data.edit().putString(LAST_FORCED_HEAL_MS, now.toString()).apply()

            HomeWidgetBackgroundIntent.getBroadcast(
                context,
                Uri.parse("thebluepocket://refreshWidget"),
            ).send()
        } catch (e: Exception) {
            Log.e(TAG, "requestImmediateSelfHeal: broadcast send failed", e)
        }
    }
}
