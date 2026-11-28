package com.thebluepocket.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.res.Configuration
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.util.Log
import android.view.View
import android.widget.RemoteViews
import androidx.core.content.ContextCompat
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import java.util.Calendar
import java.util.Locale

/** Renders the pinned bus route in the Home Screen widget. */
class BusWidgetProvider : HomeWidgetProvider() {

    companion object {
        private const val TAG = "BusWidgetProvider"

        /** Stamped by Dart on every successful snapshot refresh. */
        private const val KEY_LAST_REFRESH_EPOCH_MS = "widget_last_refresh_epoch_ms"

        /** Set by Dart around its multi-key snapshot write; see the torn-read guard in [onUpdate]. */
        private const val KEY_WRITE_IN_PROGRESS = "widget_write_in_progress"

        private const val WRITE_IN_PROGRESS_STALE_MS = 30 * 1000L // 30 seconds

        private const val TICK_REQUEST_CODE = 9001

        /** Oldest a snapshot may get before a refresh is requested even on the same day. */
        private const val MAX_SNAPSHOT_AGE_MS = 12 * 60 * 60 * 1000L // 12 hours

        /** Minimum gap between background-refresh requests, to avoid repeatedly starting the Flutter engine. */
        private const val REFRESH_REQUEST_MIN_GAP_MS = 15 * 60 * 1000L // 15 minutes

        private const val KEY_LAST_REFRESH_REQUEST_MS = "widget_last_refresh_request_ms"

        private const val KEY_LAST_FORCED_HEAL_MS = "widget_last_forced_heal_ms"

        private const val FORCED_HEAL_THROTTLE_MS = 15 * 60 * 1000L // 15 minutes

        private const val KEY_BADGE_NO_SERVICE = "widget_badge_no_service"

        /** A translation key that leaked through untranslated: lowercase snake_case, no spaces. */
        private val RAW_KEY_REGEX = Regex("^[a-z][a-z0-9]*(_[a-z0-9]+)+$")

        /** True when [value] looks like an i18n key rather than human-readable text. */
        internal fun looksLikeRawKey(value: String): Boolean = RAW_KEY_REGEX.matches(value.trim())

        /** [value] if it is displayable text, otherwise "" so callers can fall back. */
        internal fun usableLabel(value: String): String = if (looksLikeRawKey(value)) "" else value

        private const val KEY_NEXT_BUS_BADGE_LABEL = "widget_next_bus_badge_label"
        private const val KEY_CURRENT_BUS_BADGE_LABEL = "widget_current_bus_badge_label"
        private const val KEY_FOLLOWING_BUS_LABEL = "widget_following_bus_label"
        private const val KEY_NEXT_STOP_LABEL = "widget_next_stop_label"
        private const val KEY_DEPARTING_FROM_LABEL = "widget_departing_from_label"

        /** Today's departures as comma-separated epoch ms, and the encoded stop list. Same for every route. */
        private const val KEY_DEPARTURES_RAW = "widget_departures_raw"
        private const val KEY_STOPS_RAW = "widget_stops_raw"

        /** A stop stays "next" for this long after the bus is due, so "Arriving now" is visible. */
        private const val STOP_DWELL_MS = 60_000L

        /** Before the first bus of the day, only count down once it is this close. */
        private const val SERVICE_START_COUNTDOWN_MS = 45 * 60_000L

        private const val KEY_FRIDAY_BREAK_START_EPOCH_MS = "widget_friday_break_start_epoch_ms"
        private const val KEY_FRIDAY_BREAK_END_EPOCH_MS = "widget_friday_break_end_epoch_ms"
        private const val KEY_FRIDAY_BREAK_MESSAGE = "widget_friday_break_message"
        private const val KEY_SERVICE_STARTS_MESSAGE = "widget_service_starts_message"
        private const val KEY_SERVICE_ENDED_MESSAGE = "widget_service_ended_message"

        /** "true"/"false" from Dart. Separate from [KEY_STATUS_MESSAGE], which is display text and must not drive scheduling. Missing means active. */
        private const val KEY_SERVICE_ACTIVE = "widget_service_active"
        private const val KEY_STATUS_MESSAGE = "widget_status_message"
    }

    private fun parseDepartures(raw: String): List<Long> {
        if (raw.isEmpty()) return emptyList()
        return raw.split(',').mapNotNull { it.trim().toLongOrNull() }.sorted()
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        // Don't paint a half-written snapshot, but still re-arm the alarm.
        val writeInProgressAt = widgetData.getString(KEY_WRITE_IN_PROGRESS, "")?.toLongOrNull()
        if (writeInProgressAt != null &&
            System.currentTimeMillis() - writeInProgressAt < WRITE_IN_PROGRESS_STALE_MS
        ) {
            maybeTriggerBackgroundRefresh(context, widgetData)
            scheduleTickAlarm(context, widgetData)
            return
        }

        maybeTriggerBackgroundRefresh(context, widgetData)

        var nextTargetEpochMs: Long? = null

        // The tick alarm is one-shot, so it must be re-armed even if a render throws;
        // otherwise the widget stays frozen until something else triggers an update.
        try {
            appWidgetIds.forEach { widgetId ->
                try {
                    val target = renderWidget(context, appWidgetManager, widgetId, widgetData)
                    if (target != null && (nextTargetEpochMs == null || target < nextTargetEpochMs!!)) {
                        nextTargetEpochMs = target
                    }
                } catch (e: Exception) {
                    // Skip this widget for this tick; the next tick retries.
                    Log.e(TAG, "onUpdate: failed to render widget $widgetId", e)
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "onUpdate: unexpected failure while rendering widgets", e)
        } finally {
            // Always re-arm, even after a failed render.
            scheduleTickAlarm(context, widgetData, nextTargetEpochMs)
        }
    }

    /**
     * Renders one widget at its own current size and returns the epoch its
     * content changes next (null when nothing is time-driven). Shared by the
     * periodic [onUpdate] and by [onAppWidgetOptionsChanged], so a resize
     * repaints with the same code path as a tick.
     */
    private fun renderWidget(
        context: Context,
        appWidgetManager: AppWidgetManager,
        widgetId: Int,
        widgetData: SharedPreferences,
        options: Bundle? = null,
    ): Long? {
        val views = RemoteViews(context.packageName, R.layout.bus_widget)
        val hasPin = widgetData.getString("widget_has_pin", "false") == "true"

        var target: Long? = null
        if (hasPin) {
            val size = readWidgetSize(context, options ?: appWidgetManager.getAppWidgetOptions(widgetId))
            target = bindContentState(context, views, widgetData, size)
        } else {
            bindEmptyState(context, views, widgetData)
        }

        val routeId = widgetData.getString("widget_route_id", "") ?: ""
        val launchUri = if (hasPin && routeId.isNotEmpty()) {
            Uri.parse("thebluepocket://openTransit").buildUpon()
                .appendQueryParameter("routeId", routeId)
                .build()
        } else {
            Uri.parse("thebluepocket://openTransit")
        }
        val launchIntent = Intent(context, MainActivity::class.java).apply {
            action = HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION
            data = launchUri
        }
        // Keep PendingIntent request codes distinct for different routes.
        val requestCode = routeId.hashCode()
        val pendingIntentFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val openAppIntent =
            PendingIntent.getActivity(context, requestCode, launchIntent, pendingIntentFlags)
        views.setOnClickPendingIntent(R.id.content_group, openAppIntent)
        views.setOnClickPendingIntent(R.id.empty_group, openAppIntent)

        appWidgetManager.updateAppWidget(widgetId, views)
        return target
    }

    /**
     * The user resized the widget, rotated the phone, or (un)folded it: the
     * number of stops that fit has changed, so repaint just this widget now
     * instead of waiting for the next tick. Deliberately does NOT touch the
     * tick alarm: the content is the same, only its size changed.
     */
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle?,
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        try {
            val data = HomeWidgetPlugin.getData(context)
            // Same torn-read guard as onUpdate: never paint a half-written snapshot.
            val writeInProgressAt = data.getString(KEY_WRITE_IN_PROGRESS, "")?.toLongOrNull()
            if (writeInProgressAt != null &&
                System.currentTimeMillis() - writeInProgressAt < WRITE_IN_PROGRESS_STALE_MS
            ) {
                return
            }
            renderWidget(context, appWidgetManager, appWidgetId, data, newOptions)
        } catch (e: Exception) {
            // The next tick repaints at the new size anyway.
            Log.e(TAG, "onAppWidgetOptionsChanged: failed to repaint widget $appWidgetId", e)
        }
    }

    private data class WidgetSize(val widthDp: Float, val heightDp: Float)

    /**
     * Size of the widget in dp as the launcher reports it. In portrait the
     * widget is MIN_WIDTH wide and MAX_HEIGHT tall; in landscape MAX_WIDTH and
     * MIN_HEIGHT. Returns null when the launcher reports nothing usable (some
     * OEM launchers), in which case [BusWidgetCapacity] assumes a 4x2 cell.
     */
    private fun readWidgetSize(context: Context, options: Bundle?): WidgetSize? {
        if (options == null) return null
        val landscape =
            context.resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
        val width = options.getInt(
            if (landscape) AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH
            else AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH,
            0,
        )
        val height = options.getInt(
            if (landscape) AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT
            else AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT,
            0,
        )
        return if (width > 0 && height > 0) WidgetSize(width.toFloat(), height.toFloat()) else null
    }

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        scheduleTickAlarm(context)
    }

    override fun onDisabled(context: Context) {
        cancelTickAlarm(context)
        super.onDisabled(context)
    }

    private fun scheduleTickAlarm(
        context: Context,
        widgetData: SharedPreferences? = null,
        nextTargetEpochMs: Long? = null,
    ) {
        try {
            if (currentWidgetIds(context).isEmpty()) return 
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return

            val hasActiveService = widgetData?.getString(KEY_SERVICE_ACTIVE, "true") != "false"
            val now = System.currentTimeMillis()
            if (!hasActiveService) {
                if (nextTargetEpochMs != null && nextTargetEpochMs > now) {
                    // Wake at the known change point (service start, Friday break end).
                    // Capped so a bad target can't leave the widget dormant.
                    val cappedDelayMs = (nextTargetEpochMs - now).coerceAtMost(6 * 60 * 60_000L)
                    setTickAlarm(alarmManager, context, SystemClock.elapsedRealtime() + cappedDelayMs)
                } else {
                    // Nothing to wait for: back off to save battery.
                    setTickAlarm(alarmManager, context, SystemClock.elapsedRealtime() + 30 * 60_000L)
                }
                return
            }

            val nextMinuteEpoch = ((now / 60_000L) + 1) * 60_000L

            // Fire at the next arrival or minute boundary, whichever is sooner.
            val targetEpoch = if (nextTargetEpochMs != null && nextTargetEpochMs > now && nextTargetEpochMs < nextMinuteEpoch) {
                nextTargetEpochMs
            } else {
                nextMinuteEpoch
            }

            val delayMs = (targetEpoch - now).coerceIn(1_000L, 60_000L)
            setTickAlarm(alarmManager, context, SystemClock.elapsedRealtime() + delayMs)
        } catch (e: Exception) {
            Log.e(TAG, "scheduleTickAlarm: primary scheduling path failed, falling back to +60s", e)
            try {
                val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
                setTickAlarm(alarmManager, context, SystemClock.elapsedRealtime() + 60_000L)
            } catch (e2: Exception) {
                Log.e(TAG, "scheduleTickAlarm: fallback scheduling also failed", e2)
            }
        }
    }

    /** Inexact alarm, so no exact-alarm permission is needed; it may be deferred during Doze. */
    private fun setTickAlarm(alarmManager: AlarmManager, context: Context, triggerElapsed: Long) {
        val pendingIntent = tickPendingIntent(context)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            alarmManager.setAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME, triggerElapsed, pendingIntent)
        } else {
            alarmManager.set(AlarmManager.ELAPSED_REALTIME, triggerElapsed, pendingIntent)
        }
    }

    private fun cancelTickAlarm(context: Context) {
        try {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            alarmManager.cancel(tickPendingIntent(context))
        } catch (e: Exception) {
            Log.e(TAG, "cancelTickAlarm: failed to cancel alarm", e)
        }
    }

    private fun currentWidgetIds(context: Context): IntArray {
        val component = ComponentName(context, BusWidgetProvider::class.java)
        return AppWidgetManager.getInstance(context).getAppWidgetIds(component)
    }

    private fun tickPendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, BusWidgetProvider::class.java).apply {
            action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, currentWidgetIds(context))
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getBroadcast(context, TICK_REQUEST_CODE, intent, flags)
    }

    private fun isSameLocalDay(a: Long, b: Long): Boolean {
        val ca = Calendar.getInstance().apply { timeInMillis = a }
        val cb = Calendar.getInstance().apply { timeInMillis = b }
        return ca.get(Calendar.YEAR) == cb.get(Calendar.YEAR) &&
            ca.get(Calendar.DAY_OF_YEAR) == cb.get(Calendar.DAY_OF_YEAR)
    }

    /** Requests a Dart recompute only when the date changed or the snapshot is very old;
     *  otherwise the stored departure list drives the widget. */
    private fun maybeTriggerBackgroundRefresh(context: Context, data: SharedPreferences) {
        try {
            val hasPin = data.getString("widget_has_pin", "false") == "true"
            if (!hasPin) return // nothing pinned -- nothing to keep fresh

            val now = System.currentTimeMillis()
            val lastRefresh = data.getString(KEY_LAST_REFRESH_EPOCH_MS, null)?.toLongOrNull() ?: 0L

            val needsRefresh = lastRefresh == 0L ||
                !isSameLocalDay(lastRefresh, now) ||
                now - lastRefresh > MAX_SNAPSHOT_AGE_MS
            if (!needsRefresh) return

            val lastRequest = data.getString(KEY_LAST_REFRESH_REQUEST_MS, null)?.toLongOrNull() ?: 0L
            if (now - lastRequest < REFRESH_REQUEST_MIN_GAP_MS) return
            data.edit().putString(KEY_LAST_REFRESH_REQUEST_MS, now.toString()).apply()

            HomeWidgetBackgroundIntent.getBroadcast(
                context,
                Uri.parse("thebluepocket://refreshWidget"),
            ).send()
        } catch (e: Exception) {
            // Best effort; the next update can retry.
            Log.e(TAG, "maybeTriggerBackgroundRefresh: broadcast send failed", e)
        }
    }

    private fun requestImmediateSelfHeal(context: Context, data: SharedPreferences) {
        try {
            val last = data.getString(KEY_LAST_FORCED_HEAL_MS, null)?.toLongOrNull() ?: 0L
            val now = System.currentTimeMillis()
            if (now - last < FORCED_HEAL_THROTTLE_MS) return
            data.edit().putString(KEY_LAST_FORCED_HEAL_MS, now.toString()).apply()

            HomeWidgetBackgroundIntent.getBroadcast(
                context,
                Uri.parse("thebluepocket://refreshWidget"),
            ).send()
        } catch (e: Exception) {
            Log.e(TAG, "requestImmediateSelfHeal: broadcast send failed", e)
        }
    }

    private fun bindContentState(
        context: Context,
        views: RemoteViews,
        data: SharedPreferences,
        size: WidgetSize?,
    ): Long? {
        views.setViewVisibility(R.id.content_group, View.VISIBLE)
        views.setViewVisibility(R.id.empty_group, View.GONE)

        fun s(key: String) = data.getString(key, "") ?: ""

        val routeName = s("widget_route_name")
        val statusMessage = s(KEY_STATUS_MESSAGE)
        // The pill must be a short label. Snapshots written by older builds put the
        // whole "no buses today" sentence in it (and again in the message below),
        // so when the two are identical show a short label instead.
        // Snapshots can also carry an untranslated key (e.g. "widget_badge_no_service")
        // when a string was missing from the Dart translation table. Never show
        // that on the pill: fall back to the natively localised label instead.
        val noServiceLabel = s(KEY_BADGE_NO_SERVICE)
            .takeUnless { it.isEmpty() || looksLikeRawKey(it) }
            ?: context.getString(R.string.bus_widget_badge_no_service)
        val rawBadge = s("widget_badge_label")
        val badgeLabel = when {
            statusMessage.isNotEmpty() && rawBadge.equals(statusMessage, ignoreCase = true) -> noServiceLabel
            looksLikeRawKey(rawBadge) -> noServiceLabel
            else -> rawBadge
        }
        val badgeTone = s("widget_badge_tone").ifEmpty { "primary" }
        val updatedAt = s("widget_updated_at")
        val refreshLabel = s("widget_refresh_label").ifEmpty { "Refresh" }

        views.setTextViewText(R.id.route_name, routeName)
        views.setTextViewText(R.id.badge_label, badgeLabel.uppercase())

        val lastRefresh = data.getString("widget_last_refresh_epoch_ms", null)?.toLongOrNull() ?: 0L
        // Timetable data is deterministic within a day, so a same-day snapshot
        // is accurate. Only flag it as outdated once the date has rolled over
        // without a successful refresh.
        val isStale = lastRefresh > 0L &&
            !isSameLocalDay(lastRefresh, System.currentTimeMillis())
        val updatedAtText = if (isStale) {
            updatedAt + context.getString(R.string.bus_widget_stale_suffix)
        } else {
            updatedAt
        }
        views.setTextViewText(R.id.updated_at, updatedAtText)

        applyBadge(context, views, badgeTone)

        val descriptionParts = mutableListOf(routeName, badgeLabel)

        val departures = parseDepartures(s(KEY_DEPARTURES_RAW))
        val stops = parseStops(s(KEY_STOPS_RAW))
        val nextTarget: Long?

        if (departures.isEmpty() || stops.isEmpty()) {
            // No service today, or a snapshot written before departures/stops
            // were stored: show Dart's sentence and ask for a fresh snapshot.
            views.setViewVisibility(R.id.stops_section, View.GONE)
            if (statusMessage.isNotEmpty()) {
                views.setViewVisibility(R.id.status_message, View.VISIBLE)
                views.setTextViewText(R.id.status_message, statusMessage)
                descriptionParts.add(statusMessage)
            } else {
                views.setViewVisibility(R.id.status_message, View.GONE)
                requestImmediateSelfHeal(context, data)
            }
            nextTarget = null
        } else {
            nextTarget = bindStopsSection(
                context, views, data, departures, stops, descriptionParts,
                size, routeName, updatedAtText,
            )
        }

        descriptionParts.add(updatedAtText)
        views.setContentDescription(R.id.content_group, descriptionParts.joinToString(". "))

        try {
            val refreshIntent = HomeWidgetBackgroundIntent.getBroadcast(
                context,
                Uri.parse("thebluepocket://refreshWidget"),
            )
            views.setOnClickPendingIntent(R.id.refresh_button, refreshIntent)
        } catch (e: Exception) {
            Log.e(TAG, "bindContentState: failed to wire refresh button", e)
        }
        views.setContentDescription(R.id.refresh_button, refreshLabel)

        return nextTarget
    }

    private data class Stop(val offsetMinutes: Int, val name: String)

    /** Parses the control-character format used for the raw stop list. */
    private fun parseStops(raw: String): List<Stop> {
        if (raw.isEmpty()) return emptyList()
        return raw.split('\u001E').mapNotNull { record ->
            val parts = record.split('\u001F')
            val offset = parts.getOrNull(0)?.toIntOrNull()
            val name = parts.getOrNull(1)
            if (offset != null && name != null) Stop(offset, name) else null
        }
    }

    private fun fillTemplate(template: String, params: Map<String, String>): String {
        var result = template
        for ((key, value) in params) result = result.replace("{$key}", value)
        return result
    }

    /** Formats time using the same 12-hour format as Dart. */
    private fun formatTime12h(epochMillis: Long): String {
        val cal = Calendar.getInstance().apply { timeInMillis = epochMillis }
        val hour24 = cal.get(Calendar.HOUR_OF_DAY)
        val minute = cal.get(Calendar.MINUTE)
        val hour12 = if (hour24 % 12 == 0) 12 else hour24 % 12
        val period = if (hour24 < 12) "AM" else "PM"
        return String.format(Locale.US, "%d:%02d %s", hour12, minute, period)
    }

    private fun formatDuration(minutes: Int, data: SharedPreferences): String {
        fun s(key: String) = data.getString(key, "") ?: ""
        if (minutes < 60) {
            return fillTemplate(s("widget_duration_minutes_template"), mapOf("min" to "$minutes"))
        }
        val hours = minutes / 60
        val remainder = minutes % 60
        return if (remainder == 0) {
            fillTemplate(s("widget_duration_hours_template"), mapOf("hr" to "$hours"))
        } else {
            fillTemplate(
                s("widget_duration_hours_minutes_template"),
                mapOf("hr" to "$hours", "min" to "$remainder"),
            )
        }
    }

    /** Binds a target time to the headline countdown and returns accessible text. */
    private fun bindCountdown(
        views: RemoteViews,
        data: SharedPreferences,
        targetEpochMs: Long,
        inTemplate: String,
        nowTemplate: String,
    ): String {
        val diffMs = targetEpochMs - System.currentTimeMillis()
        views.setViewVisibility(R.id.eta_line, View.VISIBLE)

        val time = formatTime12h(targetEpochMs)
        val etaMinutes = ((diffMs + 59_999L) / 60_000L).toInt()
        val text = if (diffMs <= 0 || (etaMinutes <= 1 && nowTemplate.isNotEmpty())) {
            fillTemplate(nowTemplate, mapOf("time" to time))
        } else {
            fillTemplate(
                inTemplate,
                mapOf("time" to time, "duration" to formatDuration(etaMinutes, data)),
            )
        }
        views.setTextViewText(R.id.eta_line, text)
        return text
    }

    private fun applyBadge(context: Context, views: RemoteViews, tone: String) {
        val background = when (tone) {
            "secondary" -> R.drawable.bus_widget_badge_secondary
            "muted" -> R.drawable.bus_widget_badge_muted
            "alert" -> R.drawable.bus_widget_badge_alert
            else -> R.drawable.bus_widget_badge_primary
        }
        val foreground = when (tone) {
            "secondary" -> R.color.bus_widget_badge_secondary_fg
            "muted" -> R.color.bus_widget_badge_muted_fg
            "alert" -> R.color.bus_widget_badge_alert_fg
            else -> R.color.bus_widget_badge_primary_fg
        }
        views.setInt(R.id.badge_label, "setBackgroundResource", background)
        views.setTextColor(R.id.badge_label, ContextCompat.getColor(context, foreground))
    }

    /**
     * Tells [scheduleTickAlarm] whether the card needs per-minute repaints. Dart only knows
     * this as of its last snapshot; the native side knows it at every render (e.g. the last
     * bus has gone, or the first one is hours away), so it keeps the flag current. Dart
     * rewrites it on every snapshot, so the two never drift for long.
     */
    private fun setTicking(data: SharedPreferences, active: Boolean) {
        val value = active.toString()
        if (data.getString(KEY_SERVICE_ACTIVE, "true") != value) {
            data.edit().putString(KEY_SERVICE_ACTIVE, value).apply()
        }
    }

    /** Swaps the stop list for a single status sentence (paused / ended / starts later). */
    private fun showStatus(
        context: Context,
        views: RemoteViews,
        message: String,
        badgeText: String,
        badgeTone: String,
        descriptionParts: MutableList<String>,
    ) {
        views.setViewVisibility(R.id.stops_section, View.GONE)
        views.setViewVisibility(R.id.status_message, View.VISIBLE)
        views.setTextViewText(R.id.status_message, message)
        views.setTextViewText(R.id.badge_label, badgeText.uppercase())
        applyBadge(context, views, badgeTone)
        // descriptionParts[1] was seeded with Dart's fallback badge; keep TalkBack in sync.
        if (descriptionParts.size > 1) descriptionParts[1] = badgeText
        if (message.isNotEmpty()) descriptionParts.add(message)
    }

    private data class StopRowData(val name: String, val time: String)

    /** The bus that follows the one on the card, shown as its own highlighted row. */
    private data class BusRowData(val label: String, val time: String, val isNextBus: Boolean)

    /**
     * The following stops: one quiet "stop name ...... time" row each, added
     * into the container at runtime. The container is cleared first because the
     * host may re-apply this RemoteViews on top of the previous hierarchy
     * (same layout id), which would otherwise stack old rows under new ones.
     */
    private fun bindStops(
        context: Context,
        views: RemoteViews,
        rows: List<StopRowData>,
        descriptionParts: MutableList<String>,
    ) {
        views.removeAllViews(R.id.stops_container)
        if (rows.isEmpty()) {
            views.setViewVisibility(R.id.stops_container, View.GONE)
            return
        }
        views.setViewVisibility(R.id.stops_container, View.VISIBLE)
        for (row in rows) {
            val rowViews = RemoteViews(context.packageName, R.layout.bus_widget_stop_row)
            rowViews.setTextViewText(R.id.stop_row_name, row.name)
            rowViews.setTextViewText(R.id.stop_row_time, row.time)
            views.addView(R.id.stops_container, rowViews)
            descriptionParts.add("${row.name} ${row.time}")
        }
    }

    /**
     * The bus row is a different element from the stop rows, not a restyled
     * one: its own full-width chip with a bus icon, an uppercase bold label and
     * bold time. Gold for the Next Bus (same hue as the NEXT BUS badge),
     * neutral for the Following Bus, so no one reads it as another stop.
     */
    private fun bindBusRow(
        context: Context,
        views: RemoteViews,
        row: BusRowData?,
        descriptionParts: MutableList<String>,
    ) {
        if (row == null) {
            views.setViewVisibility(R.id.bus_row, View.GONE)
            return
        }
        val background = if (row.isNextBus) R.drawable.bus_widget_next_bus_row else R.drawable.bus_widget_following_bus_row
        val fg = ContextCompat.getColor(
            context,
            if (row.isNextBus) R.color.bus_widget_next_bus_row_fg else R.color.bus_widget_badge_muted_fg,
        )
        views.setViewVisibility(R.id.bus_row, View.VISIBLE)
        views.setInt(R.id.bus_row, "setBackgroundResource", background)
        views.setInt(R.id.bus_row_icon, "setColorFilter", fg)
        views.setTextViewText(R.id.bus_row_label, row.label.uppercase())
        views.setTextViewText(R.id.bus_row_time, row.time)
        views.setTextColor(R.id.bus_row_label, fg)
        views.setTextColor(R.id.bus_row_time, fg)
        descriptionParts.add("${row.label} ${row.time}")
    }

    /**
     * The single renderer for every route: the next stop with a live countdown,
     * then as many of the following stops as the widget's current size can hold,
     * then the next bus. The split is decided by [BusWidgetCapacity.plan], so the
     * card always answers "what's next" and degrades from the bottom up.
     *
     * Returns the epoch the card changes next, for tick scheduling.
     */
    private fun bindStopsSection(
        context: Context,
        views: RemoteViews,
        data: SharedPreferences,
        departures: List<Long>,
        stops: List<Stop>,
        descriptionParts: MutableList<String>,
        size: WidgetSize?,
        routeName: String,
        updatedText: String,
    ): Long? {
        fun s(key: String) = data.getString(key, "") ?: ""

        val now = System.currentTimeMillis()
        val currentBusBadge = usableLabel(s(KEY_CURRENT_BUS_BADGE_LABEL))
            .ifEmpty { usableLabel(s("widget_badge_label")) }
        val nextBusBadge = usableLabel(s(KEY_NEXT_BUS_BADGE_LABEL))
            .ifEmpty { usableLabel(s("widget_badge_label")) }

        // Friday prayer break: nothing runs, so say so instead of counting down.
        val fridayStart = s(KEY_FRIDAY_BREAK_START_EPOCH_MS).toLongOrNull()
        val fridayEnd = s(KEY_FRIDAY_BREAK_END_EPOCH_MS).toLongOrNull()
        if (fridayStart != null && fridayEnd != null && now in fridayStart until fridayEnd) {
            setTicking(data, false)
            showStatus(
                context, views,
                message = s(KEY_FRIDAY_BREAK_MESSAGE),
                badgeText = usableLabel(s("widget_badge_paused")).ifEmpty { "PAUSED" },
                badgeTone = "alert",
                descriptionParts = descriptionParts,
            )
            return fridayEnd
        }

        val tripDurationMs = (stops.maxOfOrNull { it.offsetMinutes } ?: 0) * 60_000L

        // The bus currently on the road, if any (it stays "live" briefly after its last stop).
        val activeDeparture = departures.lastOrNull { dep ->
            dep <= now && now < dep + tripDurationMs + STOP_DWELL_MS
        }

        // Which departure the card is about, and which of its stops are still ahead.
        val baseEpoch: Long
        val isCurrentBus: Boolean
        if (activeDeparture != null) {
            baseEpoch = activeDeparture
            isCurrentBus = true
        } else {
            val upcoming = departures.firstOrNull { it > now }
            if (upcoming == null) {
                setTicking(data, false)
                showStatus(
                    context, views,
                    message = s(KEY_SERVICE_ENDED_MESSAGE),
                    badgeText = usableLabel(s("widget_badge_ended")).ifEmpty { "ENDED" },
                    badgeTone = "muted",
                    descriptionParts = descriptionParts,
                )
                return null
            }
            val isBeforeFirstBus = upcoming == departures.first()
            if (isBeforeFirstBus && upcoming - now > SERVICE_START_COUNTDOWN_MS) {
                // Hours before the first bus: a sentence reads better than a long countdown.
                // Nothing changes until the countdown window opens, so sleep until then
                // instead of waking every minute.
                setTicking(data, false)
                showStatus(
                    context, views,
                    message = s(KEY_SERVICE_STARTS_MESSAGE)
                        .ifEmpty { formatTime12h(upcoming) },
                    badgeText = nextBusBadge,
                    badgeTone = "primary",
                    descriptionParts = descriptionParts,
                )
                return upcoming - SERVICE_START_COUNTDOWN_MS
            }
            baseEpoch = upcoming
            isCurrentBus = false
        }

        val ahead = stops.filter { baseEpoch + it.offsetMinutes * 60_000L + STOP_DWELL_MS > now }
        val next = ahead.firstOrNull()
        if (next == null) {
            // Defensive: nothing left on this trip; let Dart recompute.
            views.setViewVisibility(R.id.stops_section, View.GONE)
            return null
        }

        setTicking(data, true)
        views.setViewVisibility(R.id.status_message, View.GONE)
        views.setViewVisibility(R.id.stops_section, View.VISIBLE)

        // Header: which bus this is.
        val badgeText = (if (isCurrentBus) currentBusBadge else nextBusBadge).uppercase()
        views.setTextViewText(R.id.badge_label, badgeText)
        applyBadge(context, views, if (isCurrentBus) "secondary" else "primary")
        if (descriptionParts.size > 1) descriptionParts[1] = badgeText

        // Headline: countdown to the next stop. The first stop is a departure.
        val nextEpoch = baseEpoch + next.offsetMinutes * 60_000L
        val isDeparture = next == stops.first()
        val etaLine = bindCountdown(
            views = views,
            data = data,
            targetEpochMs = nextEpoch,
            inTemplate = s(if (isDeparture) "widget_depart_eta_in_template" else "widget_arrive_eta_in_template"),
            nowTemplate = s(if (isDeparture) "widget_depart_eta_now_template" else "widget_arrive_eta_now_template"),
        )
        views.setViewVisibility(R.id.eta_row, View.VISIBLE)
        val stopCaption = s(if (isDeparture) KEY_DEPARTING_FROM_LABEL else KEY_NEXT_STOP_LABEL)
        views.setTextViewText(R.id.eta_stop_caption, stopCaption.uppercase())
        views.setViewVisibility(R.id.eta_stop_caption, if (stopCaption.isEmpty()) View.GONE else View.VISIBLE)
        views.setTextViewText(R.id.eta_stop_name, next.name)
        descriptionParts.add("$stopCaption ${next.name}. $etaLine")

        // Every stop after the headline stop is a candidate; the plan below
        // decides how many are drawn.
        val candidateRows = ahead.drop(1)
            .map { StopRowData(it.name, formatTime12h(baseEpoch + it.offsetMinutes * 60_000L)) }

        // The bus after the one this card is about. With a bus on the road that is
        // the genuine "Next Bus"; when the card already shows the next bus it is the
        // one after it, so it must not be labelled "Next Bus".
        val followingBus = departures.firstOrNull { it > baseEpoch }
        val busLabel = if (isCurrentBus) nextBusBadge else s(KEY_FOLLOWING_BUS_LABEL)
        val busCandidate = if (followingBus != null && busLabel.isNotEmpty()) {
            BusRowData(busLabel, formatTime12h(followingBus), isNextBus = isCurrentBus)
        } else {
            null
        }

        val plan = BusWidgetCapacity.plan(
            widthDp = size?.widthDp ?: 0f,
            heightDp = size?.heightDp ?: 0f,
            fontScale = context.resources.configuration.fontScale,
            content = BusWidgetCapacity.Content(
                routeName = routeName,
                updatedText = updatedText,
                badgeText = badgeText,
                captionText = stopCaption,
                headlineStop = next.name,
                rows = candidateRows.map { it.name to it.time },
                hasBusRow = busCandidate != null,
            ),
        )
        if (Log.isLoggable(TAG, Log.DEBUG)) {
            Log.d(
                TAG,
                "stops plan: size=${size?.widthDp}x${size?.heightDp}dp " +
                    "fontScale=${context.resources.configuration.fontScale} " +
                    "rows=${plan.stopRows}/${candidateRows.size} bus=${plan.showBusRow} " +
                    "spare=${plan.spareDp}dp",
            )
        }

        bindStops(context, views, candidateRows.take(plan.stopRows), descriptionParts)
        bindBusRow(context, views, if (plan.showBusRow) busCandidate else null, descriptionParts)

        return nextEpoch
    }

    private fun bindEmptyState(
        context: Context,
        views: RemoteViews,
        data: SharedPreferences,
    ) {
        views.setViewVisibility(R.id.content_group, View.GONE)
        views.setViewVisibility(R.id.empty_group, View.VISIBLE)

        // Before the app has ever written a snapshot (widget added straight from the
        // picker) these keys are missing: fall back to short localized strings.
        val title = (data.getString("widget_empty_title", "") ?: "")
            .takeUnless { it.isEmpty() || looksLikeRawKey(it) }
            ?: context.getString(R.string.bus_widget_empty_title)
        val body = (data.getString("widget_empty_body", "") ?: "")
            .takeUnless { it.isEmpty() || looksLikeRawKey(it) }
            ?: context.getString(R.string.bus_widget_empty_body)

        views.setTextViewText(R.id.empty_title, title)
        views.setTextViewText(R.id.empty_body, body)
        views.setContentDescription(R.id.empty_group, "$title. $body")
    }
}