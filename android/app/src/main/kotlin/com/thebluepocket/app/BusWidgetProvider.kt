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
import android.util.TypedValue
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

        private const val KEY_FRIDAY_BREAK_START_EPOCH_MS = "widget_friday_break_start_epoch_ms"
        private const val KEY_FRIDAY_BREAK_END_EPOCH_MS = "widget_friday_break_end_epoch_ms"
        private const val KEY_FRIDAY_BREAK_MESSAGE = "widget_friday_break_message"
        private const val KEY_SERVICE_STARTS_MESSAGE = "widget_service_starts_message"
        private const val KEY_SERVICE_ENDED_MESSAGE = "widget_service_ended_message"

        /** "true"/"false" from Dart. Separate from [KEY_STATUS_MESSAGE], which is display text and must not drive scheduling. Missing means active. */
        /** Text size of a status badge shown as the strip's value (the countdown uses the layout's 18sp). */
        private const val STRIP_BADGE_SP = 12f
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
     *
     * The state is resolved once ([resolvePresentation]); the widget's size then
     * picks which layout draws it ([BusWidgetSizeSelector]), so every size shows
     * the same facts at the level of detail that fits.
     */
    private fun renderWidget(
        context: Context,
        appWidgetManager: AppWidgetManager,
        widgetId: Int,
        widgetData: SharedPreferences,
        options: Bundle? = null,
    ): Long? {
        val hasPin = widgetData.getString("widget_has_pin", "false") == "true"
        val size = readWidgetSize(context, options ?: appWidgetManager.getAppWidgetOptions(widgetId))
        val fontScale = context.resources.configuration.fontScale
        val launch = openAppIntent(context, widgetData, hasPin)

        val views: RemoteViews
        var target: Long? = null
        if (hasPin) {
            val presentation = resolvePresentation(context, widgetData)
            target = presentation.nextTargetMs
            views = bindPinned(context, presentation, size, fontScale, launch)
        } else {
            views = bindEmpty(context, widgetData, size, fontScale, launch)
        }
        appWidgetManager.updateAppWidget(widgetId, views)
        return target
    }

    /** Tapping the widget opens the Transit tab on the pinned route. */
    private fun openAppIntent(context: Context, data: SharedPreferences, hasPin: Boolean): PendingIntent {
        val routeId = data.getString("widget_route_id", "") ?: ""
        val launchUri = if (hasPin && routeId.isNotEmpty()) {
            Uri.parse("thebluepocket://openTransit").buildUpon()
                .appendQueryParameter("routeId", routeId)
                .build()
        } else {
            Uri.parse("thebluepocket://openTransit")
        }
        val launchIntent = Intent(context, MainActivity::class.java).apply {
            action = HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION
            this.data = launchUri
        }
        // Keep PendingIntent request codes distinct for different routes.
        return PendingIntent.getActivity(context, routeId.hashCode(), launchIntent, immutableUpdateFlags())
    }

    private fun immutableUpdateFlags(): Int =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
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

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        // "Alarms & reminders" was granted or taken away (the system drops the exact alarms when
        // it is revoked). Arm the tick again so it is exact, or inexact, from now on.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            intent.action == AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED
        ) {
            scheduleTickAlarm(context)
        }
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
                    // Nothing to wait for: back off to save battery. Nothing on screen changes
                    // in the meantime, so being late costs nothing and exact timing isn't used.
                    setTickAlarm(alarmManager, context, SystemClock.elapsedRealtime() + 30 * 60_000L, exact = false)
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

    /**
     * Fires at [triggerElapsed], exactly when [exact] and the system allows it (always before
     * Android 12; after, the person grants "Alarms & reminders"). An inexact alarm may be batched
     * or held back for 10+ minutes, which leaves the countdown and the next stop out of date.
     *
     * ELAPSED_REALTIME, not _WAKEUP: it never wakes the device, so a minute tick costs nothing
     * while the screen is off, and an overdue one is delivered as soon as the device is awake.
     */
    private fun setTickAlarm(
        alarmManager: AlarmManager,
        context: Context,
        triggerElapsed: Long,
        exact: Boolean = true,
    ) {
        val pendingIntent = tickPendingIntent(context)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            alarmManager.set(AlarmManager.ELAPSED_REALTIME, triggerElapsed, pendingIntent)
            return
        }
        if (exact && canScheduleExact(alarmManager)) {
            try {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME, triggerElapsed, pendingIntent)
                return
            } catch (e: SecurityException) {
                // Revoked between the check and the call; fall back to a late tick over no tick.
                Log.w(TAG, "setTickAlarm: exact alarm refused, using an inexact one", e)
            }
        }
        alarmManager.setAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME, triggerElapsed, pendingIntent)
    }

    private fun canScheduleExact(alarmManager: AlarmManager): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarmManager.canScheduleExactAlarms()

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
        return PendingIntent.getBroadcast(context, TICK_REQUEST_CODE, intent, immutableUpdateFlags())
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

    // ---- Presentation: what to show, independent of how big the widget is ----

    private data class StopRowData(val name: String, val time: String)

    /** The bus that follows the one on the card, shown as its own highlighted row. */
    private data class BusRowData(val label: String, val time: String, val isNextBus: Boolean)

    private sealed interface Body {
        /** A full sentence replaces the stop list (no service / ended / starts later / Friday break). */
        data class Status(val message: String) : Body

        /** The live card: countdown to the next stop, then the stops after it and the next bus. */
        data class Live(
            val caption: String,
            val stopName: String,
            /** "10:45 AM · Arriving in 4 min". */
            val etaLine: String,
            /** "4 min" / "Now": the countdown alone, for layouts too small for [etaLine]. */
            val shortEta: String,
            val rows: List<StopRowData>,
            val bus: BusRowData?,
        ) : Body

        /** Header only: nothing left to say (defensive) or no snapshot yet. */
        object Blank : Body
    }

    private data class Presentation(
        val routeName: String,
        val badgeText: String,
        val badgeTone: String,
        val updatedText: String,
        val isStale: Boolean,
        val refreshLabel: String,
        val body: Body,
        val nextTargetMs: Long?,
    ) {
        /** What [BusWidgetCapacity] needs to size the FULL layout; a status sentence stands in for the headline. */
        fun capacityContent(): BusWidgetCapacity.Content = when (body) {
            is Body.Live -> BusWidgetCapacity.Content(
                routeName, updatedText, badgeText, body.caption, body.stopName,
                body.rows.map { it.name to it.time }, body.bus != null,
            )
            is Body.Status -> BusWidgetCapacity.Content(
                routeName, updatedText, badgeText, "", body.message, emptyList(), false,
            )
            is Body.Blank -> BusWidgetCapacity.Content(
                routeName, updatedText, badgeText, "", "", emptyList(), false,
            )
        }

        /** TalkBack text for what is actually drawn. */
        fun describe(shownRows: List<StopRowData>, shownBus: BusRowData?): String {
            val parts = mutableListOf(routeName, badgeText)
            when (body) {
                is Body.Status -> if (body.message.isNotEmpty()) parts.add(body.message)
                is Body.Live -> {
                    parts.add("${body.caption} ${body.stopName}. ${body.etaLine}")
                    shownRows.forEach { parts.add("${it.name} ${it.time}") }
                    if (shownBus != null) parts.add("${shownBus.label} ${shownBus.time}")
                }
                is Body.Blank -> Unit
            }
            parts.add(updatedText)
            return parts.joinToString(". ")
        }
    }

    private data class Countdown(val line: String, val short: String)

    private fun countdown(
        context: Context,
        data: SharedPreferences,
        targetEpochMs: Long,
        nowMs: Long,
        inTemplate: String,
        nowTemplate: String,
    ): Countdown {
        val diffMs = targetEpochMs - nowMs
        val time = formatTime12h(targetEpochMs)
        val etaMinutes = ((diffMs + 59_999L) / 60_000L).toInt()
        if (diffMs <= 0 || (etaMinutes <= 1 && nowTemplate.isNotEmpty())) {
            return Countdown(
                fillTemplate(nowTemplate, mapOf("time" to time)),
                context.getString(R.string.bus_widget_now_short),
            )
        }
        val duration = formatDuration(etaMinutes, data)
        return Countdown(fillTemplate(inTemplate, mapOf("time" to time, "duration" to duration)), duration)
    }

    /**
     * Turns the stored snapshot into one [Presentation]. Also keeps the tick
     * flag current ([setTicking]) and asks Dart for a fresh snapshot when the
     * stored one is unusable, exactly as the render path always has.
     */
    private fun resolvePresentation(context: Context, data: SharedPreferences): Presentation {
        fun s(key: String) = data.getString(key, "") ?: ""
        val now = System.currentTimeMillis()

        val routeName = s("widget_route_name")
        val statusMessage = s(KEY_STATUS_MESSAGE)
        // The pill must be a short label. Snapshots written by older builds put the
        // whole "no buses today" sentence in it (and again in the message below),
        // and snapshots can carry an untranslated key (e.g. "widget_badge_no_service"):
        // show the natively localised short label in both cases.
        val noServiceLabel = s(KEY_BADGE_NO_SERVICE)
            .takeUnless { it.isEmpty() || looksLikeRawKey(it) }
            ?: context.getString(R.string.bus_widget_badge_no_service)
        val rawBadge = s("widget_badge_label")
        val snapshotBadge = when {
            statusMessage.isNotEmpty() && rawBadge.equals(statusMessage, ignoreCase = true) -> noServiceLabel
            looksLikeRawKey(rawBadge) -> noServiceLabel
            else -> rawBadge
        }
        val snapshotTone = s("widget_badge_tone").ifEmpty { "primary" }
        val refreshLabel = s("widget_refresh_label").ifEmpty { "Refresh" }

        // Timetable data is deterministic within a day, so a same-day snapshot is
        // accurate. Only flag it as outdated once the date has rolled over
        // without a successful refresh.
        val lastRefresh = s(KEY_LAST_REFRESH_EPOCH_MS).toLongOrNull() ?: 0L
        val isStale = lastRefresh > 0L && !isSameLocalDay(lastRefresh, now)
        val updatedAt = s("widget_updated_at")
        val updatedText = if (isStale) updatedAt + context.getString(R.string.bus_widget_stale_suffix) else updatedAt

        fun presentation(
            body: Body,
            badge: String = snapshotBadge,
            tone: String = snapshotTone,
            target: Long? = null,
        ) = Presentation(routeName, badge.uppercase(), tone, updatedText, isStale, refreshLabel, body, target)

        val departures = parseDepartures(s(KEY_DEPARTURES_RAW))
        val stops = parseStops(s(KEY_STOPS_RAW))
        if (departures.isEmpty() || stops.isEmpty()) {
            // No service today, or a snapshot written before departures/stops were
            // stored: show Dart's sentence, or ask for a fresh snapshot.
            if (statusMessage.isEmpty()) {
                requestImmediateSelfHeal(context, data)
                return presentation(Body.Blank)
            }
            return presentation(Body.Status(statusMessage))
        }

        val currentBusBadge = usableLabel(s(KEY_CURRENT_BUS_BADGE_LABEL)).ifEmpty { usableLabel(rawBadge) }
        val nextBusBadge = usableLabel(s(KEY_NEXT_BUS_BADGE_LABEL)).ifEmpty { usableLabel(rawBadge) }

        val card = BusWidgetCardResolver.resolve(
            nowMs = now,
            departures = departures,
            stops = stops,
            fridayBreakStartMs = s(KEY_FRIDAY_BREAK_START_EPOCH_MS).toLongOrNull(),
            fridayBreakEndMs = s(KEY_FRIDAY_BREAK_END_EPOCH_MS).toLongOrNull(),
        )
        return when (card) {
            is BusWidgetCard.Paused -> {
                setTicking(data, false)
                presentation(
                    Body.Status(s(KEY_FRIDAY_BREAK_MESSAGE)),
                    badge = usableLabel(s("widget_badge_paused")).ifEmpty { "PAUSED" },
                    tone = "alert",
                    target = card.resumesAtMs,
                )
            }
            is BusWidgetCard.Ended -> {
                setTicking(data, false)
                presentation(
                    Body.Status(s(KEY_SERVICE_ENDED_MESSAGE)),
                    badge = usableLabel(s("widget_badge_ended")).ifEmpty { "ENDED" },
                    tone = "muted",
                )
            }
            is BusWidgetCard.StartsLater -> {
                // Hours before the first bus: a sentence reads better than a long
                // countdown. Nothing changes until the countdown window opens, so
                // sleep until then instead of waking every minute.
                setTicking(data, false)
                presentation(
                    Body.Status(s(KEY_SERVICE_STARTS_MESSAGE).ifEmpty { formatTime12h(card.firstDepartureMs) }),
                    badge = nextBusBadge,
                    tone = "primary",
                    target = card.countdownOpensAtMs,
                )
            }
            is BusWidgetCard.Exhausted -> presentation(Body.Blank)
            is BusWidgetCard.Live -> {
                setTicking(data, true)
                val cd = countdown(
                    context, data, card.nextEpochMs, now,
                    inTemplate = s(if (card.isDeparture) "widget_depart_eta_in_template" else "widget_arrive_eta_in_template"),
                    nowTemplate = s(if (card.isDeparture) "widget_depart_eta_now_template" else "widget_arrive_eta_now_template"),
                )
                val rows = card.following.map {
                    StopRowData(it.name, formatTime12h(card.baseEpochMs + it.offsetMinutes * 60_000L))
                }
                // The bus after the one this card is about. With a bus on the road that is
                // the genuine "Next Bus"; when the card already shows the next bus it is the
                // one after it, so it must not be labelled "Next Bus".
                val busLabel = if (card.isCurrentBus) nextBusBadge else s(KEY_FOLLOWING_BUS_LABEL)
                val followingBus = card.followingBusMs
                val bus = if (followingBus != null && busLabel.isNotEmpty()) {
                    BusRowData(busLabel, formatTime12h(followingBus), isNextBus = card.isCurrentBus)
                } else {
                    null
                }
                presentation(
                    Body.Live(
                        caption = s(if (card.isDeparture) KEY_DEPARTING_FROM_LABEL else KEY_NEXT_STOP_LABEL),
                        stopName = card.next.name,
                        etaLine = cd.line,
                        shortEta = cd.short,
                        rows = rows,
                        bus = bus,
                    ),
                    badge = if (card.isCurrentBus) currentBusBadge else nextBusBadge,
                    tone = if (card.isCurrentBus) "secondary" else "primary",
                    target = card.nextEpochMs,
                )
            }
        }
    }

    /** Parses the control-character format used for the raw stop list. */
    private fun parseStops(raw: String): List<RouteStop> {
        if (raw.isEmpty()) return emptyList()
        return raw.split('\u001E').mapNotNull { record ->
            val parts = record.split('\u001F')
            val offset = parts.getOrNull(0)?.toIntOrNull()
            val name = parts.getOrNull(1)
            if (offset != null && name != null) RouteStop(offset, name) else null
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

    // ---- Binding: one presentation, three layouts ----------------------------

    private fun bindPinned(
        context: Context,
        p: Presentation,
        size: WidgetSize?,
        fontScale: Float,
        launch: PendingIntent,
    ): RemoteViews {
        val w = size?.widthDp ?: 0f
        val h = size?.heightDp ?: 0f
        val sizeClass = BusWidgetSizeSelector.select(w, h, fontScale, p.capacityContent())
        if (Log.isLoggable(TAG, Log.DEBUG)) Log.d(TAG, "layout=$sizeClass size=${w}x${h}dp fontScale=$fontScale")
        return when (sizeClass) {
            BusWidgetSizeClass.FULL -> bindFull(context, p, w, h, fontScale, launch)
            BusWidgetSizeClass.STRIP -> bindStrip(context, p, w, h, fontScale, launch)
            BusWidgetSizeClass.TILE -> bindTile(context, p, h, fontScale, launch)
        }
    }

    private fun bindFull(
        context: Context,
        p: Presentation,
        widthDp: Float,
        heightDp: Float,
        fontScale: Float,
        launch: PendingIntent,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.bus_widget)
        views.setViewVisibility(R.id.content_group, View.VISIBLE)
        views.setViewVisibility(R.id.empty_group, View.GONE)
        views.setTextViewText(R.id.route_name, p.routeName)
        views.setTextViewText(R.id.updated_at, p.updatedText)
        views.setTextViewText(R.id.badge_label, p.badgeText)
        applyBadge(context, views, p.badgeTone)

        var shownRows: List<StopRowData> = emptyList()
        var shownBus: BusRowData? = null
        when (val body = p.body) {
            is Body.Status -> {
                views.setViewVisibility(R.id.stops_section, View.GONE)
                views.setViewVisibility(R.id.status_message, if (body.message.isEmpty()) View.GONE else View.VISIBLE)
                views.setTextViewText(R.id.status_message, body.message)
            }
            is Body.Blank -> {
                views.setViewVisibility(R.id.stops_section, View.GONE)
                views.setViewVisibility(R.id.status_message, View.GONE)
            }
            is Body.Live -> {
                views.setViewVisibility(R.id.status_message, View.GONE)
                views.setViewVisibility(R.id.stops_section, View.VISIBLE)
                views.setViewVisibility(R.id.eta_row, View.VISIBLE)
                views.setViewVisibility(R.id.eta_line, View.VISIBLE)
                views.setTextViewText(R.id.eta_stop_caption, body.caption.uppercase())
                views.setViewVisibility(R.id.eta_stop_caption, if (body.caption.isEmpty()) View.GONE else View.VISIBLE)
                views.setTextViewText(R.id.eta_stop_name, body.stopName)
                views.setTextViewText(R.id.eta_line, body.etaLine)

                // The planner decides how many following stops (and the bus chip) fit.
                val plan = BusWidgetCapacity.plan(widthDp, heightDp, fontScale, p.capacityContent())
                if (Log.isLoggable(TAG, Log.DEBUG)) {
                    Log.d(TAG, "stops plan: rows=${plan.stopRows}/${body.rows.size} bus=${plan.showBusRow} spare=${plan.spareDp}dp")
                }
                shownRows = body.rows.take(plan.stopRows)
                shownBus = if (plan.showBusRow) body.bus else null
                bindStops(context, views, shownRows)
                bindBusRow(context, views, shownBus)
            }
        }
        views.setContentDescription(R.id.content_group, p.describe(shownRows, shownBus))
        wireRefresh(context, views, p.refreshLabel)
        views.setOnClickPendingIntent(R.id.content_group, launch)
        return views
    }

    /** The text a compact layout shows, derived from the same presentation as FULL. */
    private data class CompactText(
        val title: String,
        /** Strip: second line under the title. Tile: the route row. */
        val subtitle: String,
        val value: String,
        /** A longer sentence may use two lines for the title. */
        val longTitle: Boolean,
    )

    private fun compactText(context: Context, p: Presentation): CompactText {
        // "May be outdated" without the leading separator, for the one line a compact layout has.
        val stale = context.getString(R.string.bus_widget_stale_suffix).trim().removePrefix("·").trim()
        return when (val body = p.body) {
            is Body.Live -> CompactText(
                title = body.stopName,
                subtitle = if (p.isStale) "${p.routeName} · $stale" else "${p.routeName} · ${p.badgeText}",
                value = body.shortEta.ifEmpty { body.etaLine },
                longTitle = false,
            )
            is Body.Status -> CompactText(
                title = body.message.ifEmpty { p.routeName },
                subtitle = if (p.isStale) "${p.routeName} · $stale" else p.routeName,
                value = p.badgeText,
                longTitle = true,
            )
            is Body.Blank -> CompactText(p.routeName, if (p.isStale) stale else "", p.badgeText, longTitle = false)
        }
    }

    private fun bindStrip(
        context: Context,
        p: Presentation,
        widthDp: Float,
        heightDp: Float,
        fontScale: Float,
        launch: PendingIntent,
    ): RemoteViews {
        val c = compactText(context, p)
        val plan = BusWidgetSizeSelector.stripPlan(widthDp, heightDp, fontScale, c.title, c.subtitle, c.value)
        val views = RemoteViews(context.packageName, R.layout.bus_widget_strip)
        views.setTextViewText(R.id.compact_title, c.title)
        views.setInt(R.id.compact_title, "setMaxLines", plan.titleLines)
        views.setInt(R.id.compact_subtitle, "setMaxLines", plan.subtitleLines)
        val showSubtitle = plan.showSubtitle && c.subtitle.isNotEmpty()
        views.setViewVisibility(R.id.compact_subtitle, if (showSubtitle) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.compact_subtitle, c.subtitle)
        bindCompactValue(context, views, c.value, p.isStale)
        // A status badge ("NEXT BUS", "ENDED") is a label, not a countdown: keep it small
        // so the title gets the width.
        if (c.longTitle) views.setTextViewTextSize(R.id.compact_value, TypedValue.COMPLEX_UNIT_SP, STRIP_BADGE_SP)
        views.setContentDescription(R.id.compact_group, p.describe(emptyList(), null))
        views.setOnClickPendingIntent(R.id.compact_group, launch)
        return views
    }

    private fun bindTile(
        context: Context,
        p: Presentation,
        heightDp: Float,
        fontScale: Float,
        launch: PendingIntent,
    ): RemoteViews {
        val c = compactText(context, p)
        val plan = BusWidgetSizeSelector.tilePlan(heightDp, fontScale)
        val views = RemoteViews(context.packageName, R.layout.bus_widget_tile)
        views.setViewVisibility(R.id.compact_header, if (plan.showHeader && c.subtitle.isNotEmpty()) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.compact_subtitle, c.subtitle)
        bindCompactValue(context, views, c.value, p.isStale)
        views.setViewVisibility(R.id.compact_title, if (plan.showTitle) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.compact_title, c.title)
        views.setInt(R.id.compact_title, "setMaxLines", plan.titleLines.coerceAtLeast(1))
        views.setContentDescription(R.id.compact_group, p.describe(emptyList(), null))
        views.setOnClickPendingIntent(R.id.compact_group, launch)
        return views
    }

    /** The countdown / badge. Dimmed when the snapshot is from a previous day, so it never reads as confident. */
    private fun bindCompactValue(context: Context, views: RemoteViews, value: String, isStale: Boolean) {
        views.setViewVisibility(R.id.compact_value, if (value.isEmpty()) View.GONE else View.VISIBLE)
        views.setTextViewText(R.id.compact_value, value)
        val color = if (isStale) R.color.bus_widget_text_secondary else R.color.bus_widget_text_primary
        views.setTextColor(R.id.compact_value, ContextCompat.getColor(context, color))
    }

    private fun wireRefresh(context: Context, views: RemoteViews, refreshLabel: String) {
        try {
            val refreshIntent = HomeWidgetBackgroundIntent.getBroadcast(
                context,
                Uri.parse("thebluepocket://refreshWidget"),
            )
            views.setOnClickPendingIntent(R.id.refresh_button, refreshIntent)
        } catch (e: Exception) {
            Log.e(TAG, "wireRefresh: failed to wire refresh button", e)
        }
        views.setContentDescription(R.id.refresh_button, refreshLabel)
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
     * The following stops: one quiet "stop name ...... time" row each, added
     * into the container at runtime. The container is cleared first because the
     * host may re-apply this RemoteViews on top of the previous hierarchy
     * (same layout id), which would otherwise stack old rows under new ones.
     */
    private fun bindStops(context: Context, views: RemoteViews, rows: List<StopRowData>) {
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
        }
    }

    /**
     * The bus row is a different element from the stop rows, not a restyled
     * one: its own full-width chip with a bus icon, an uppercase bold label and
     * bold time. Gold for the Next Bus (same hue as the NEXT BUS badge),
     * neutral for the Following Bus, so no one reads it as another stop.
     */
    private fun bindBusRow(context: Context, views: RemoteViews, row: BusRowData?) {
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
    }

    private fun bindEmpty(
        context: Context,
        data: SharedPreferences,
        size: WidgetSize?,
        fontScale: Float,
        launch: PendingIntent,
    ): RemoteViews {
        // Before the app has ever written a snapshot (widget added straight from the
        // picker) these keys are missing: fall back to short localized strings.
        val title = (data.getString("widget_empty_title", "") ?: "")
            .takeUnless { it.isEmpty() || looksLikeRawKey(it) }
            ?: context.getString(R.string.bus_widget_empty_title)
        val body = (data.getString("widget_empty_body", "") ?: "")
            .takeUnless { it.isEmpty() || looksLikeRawKey(it) }
            ?: context.getString(R.string.bus_widget_empty_body)
        val description = "$title. $body"

        val w = size?.widthDp ?: 0f
        val h = size?.heightDp ?: 0f
        return when (BusWidgetSizeSelector.select(w, h, fontScale, null)) {
            BusWidgetSizeClass.FULL -> {
                val views = RemoteViews(context.packageName, R.layout.bus_widget)
                views.setViewVisibility(R.id.content_group, View.GONE)
                views.setViewVisibility(R.id.empty_group, View.VISIBLE)
                views.setTextViewText(R.id.empty_title, title)
                views.setTextViewText(R.id.empty_body, body)
                views.setContentDescription(R.id.empty_group, description)
                views.setOnClickPendingIntent(R.id.empty_group, launch)
                views
            }
            BusWidgetSizeClass.STRIP -> {
                val plan = BusWidgetSizeSelector.stripPlan(w, h, fontScale, title, body, null)
                val views = RemoteViews(context.packageName, R.layout.bus_widget_strip)
                views.setTextViewText(R.id.compact_title, title)
                views.setInt(R.id.compact_title, "setMaxLines", plan.titleLines)
                views.setInt(R.id.compact_subtitle, "setMaxLines", plan.subtitleLines)
                views.setViewVisibility(R.id.compact_subtitle, if (plan.showSubtitle) View.VISIBLE else View.GONE)
                views.setTextViewText(R.id.compact_subtitle, body)
                views.setViewVisibility(R.id.compact_value, View.GONE)
                views.setContentDescription(R.id.compact_group, description)
                views.setOnClickPendingIntent(R.id.compact_group, launch)
                views
            }
            BusWidgetSizeClass.TILE -> {
                val views = RemoteViews(context.packageName, R.layout.bus_widget_tile)
                views.setViewVisibility(R.id.compact_header, View.GONE)
                views.setViewVisibility(R.id.compact_value, View.GONE)
                views.setViewVisibility(R.id.compact_title, View.VISIBLE)
                views.setTextViewText(R.id.compact_title, title)
                views.setInt(R.id.compact_title, "setMaxLines", 3)
                views.setContentDescription(R.id.compact_group, description)
                views.setOnClickPendingIntent(R.id.compact_group, launch)
                views
            }
        }
    }
}
