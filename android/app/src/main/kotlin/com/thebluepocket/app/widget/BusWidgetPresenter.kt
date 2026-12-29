package com.thebluepocket.app.widget

import android.content.Context
import android.content.SharedPreferences
import com.thebluepocket.app.R
import com.thebluepocket.app.widget.BusWidgetFormat.fillTemplate
import com.thebluepocket.app.widget.BusWidgetFormat.formatDuration
import com.thebluepocket.app.widget.BusWidgetFormat.formatTime12h
import com.thebluepocket.app.widget.BusWidgetFormat.isSameLocalDay
import com.thebluepocket.app.widget.BusWidgetFormat.looksLikeRawKey
import com.thebluepocket.app.widget.BusWidgetFormat.usableLabel
import java.util.Locale

/**
 * Turns the snapshot Dart stored into a [Presentation] and keeps the minute-tick flag current.
 *
 * Language policy: live and empty widget copy follows the in-app language published by Dart.
 * Gallery metadata/previews and pre-snapshot/post-reset fallbacks follow the OS/per-app language.
 */
internal object BusWidgetPresenter {
    private data class Countdown(val line: String, val short: String)

    private fun parseDepartures(raw: String): List<Long> {
        if (raw.isEmpty()) return emptyList()
        return raw.split(',').mapNotNull { it.trim().toLongOrNull() }.sorted()
    }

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
        val nowShort = (data.getString(BusWidgetKeys.NOW_SHORT, "") ?: "")
            .takeUnless { it.isEmpty() || looksLikeRawKey(it) }
            ?: context.getString(R.string.bus_widget_now_short)
        if (diffMs <= 0 || (etaMinutes <= 1 && nowTemplate.isNotEmpty())) {
            return Countdown(
                fillTemplate(nowTemplate, mapOf("time" to time)),
                nowShort,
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
    fun resolve(context: Context, data: SharedPreferences): Presentation {
        fun s(key: String) = data.getString(key, "") ?: ""
        val now = System.currentTimeMillis()

        val routeName = s("widget_route_name")
        val statusMessage = s(BusWidgetKeys.STATUS_MESSAGE)
        // The pill must be a short label. Snapshots written by older builds put the
        // whole "no buses today" sentence in it (and again in the message below),
        // and snapshots can carry an untranslated key (e.g. "widget_badge_no_service"):
        // show the natively localised short label in both cases.
        val noServiceLabel = s(BusWidgetKeys.BADGE_NO_SERVICE)
            .takeUnless { it.isEmpty() || looksLikeRawKey(it) }
            ?: context.getString(R.string.bus_widget_badge_no_service)
        val rawBadge = s("widget_badge_label")
        val snapshotBadge = when {
            statusMessage.isNotEmpty() && rawBadge.equals(statusMessage, ignoreCase = true) -> noServiceLabel
            looksLikeRawKey(rawBadge) -> noServiceLabel
            else -> rawBadge
        }
        val snapshotTone = s("widget_badge_tone").ifEmpty { "primary" }
        val refreshLabel = usableLabel(s("widget_refresh_label"))
            .ifEmpty { context.getString(R.string.bus_widget_refresh_description) }

        // Timetable data is deterministic within a day, and weekly schedule rules
        // let Android roll over at UTC+8 midnight natively without waking Dart.
        val stops = parseStops(s(BusWidgetKeys.STOPS_RAW))
        val weeklySchedule = BusWidgetWeeklySchedule.parse(s(BusWidgetKeys.WEEKLY_SCHEDULE_JSON))
        val lastRefresh = s(BusWidgetKeys.LAST_REFRESH_EPOCH_MS).toLongOrNull() ?: 0L
        val isStale = if (weeklySchedule == null) {
            lastRefresh > 0L && (now < lastRefresh || !isSameLocalDay(lastRefresh, now))
        } else {
            false
        }
        val staleSuffix = s(BusWidgetKeys.STALE_SUFFIX)
            .takeUnless { it.isEmpty() || looksLikeRawKey(it) }
            ?: context.getString(R.string.bus_widget_stale_suffix)
        val updatedAt = s("widget_updated_at")
        val updatedText = if (isStale) updatedAt + staleSuffix else updatedAt

        fun presentation(
            body: Body,
            badge: String = snapshotBadge,
            tone: String = snapshotTone,
            target: Long? = null,
        ) = Presentation(
            routeName,
            badge.uppercase(Locale.ROOT),
            tone,
            updatedText,
            staleSuffix,
            isStale,
            refreshLabel,
            body,
            target,
        )

        val todayStart = BusWidgetFormat.campusDayStartMs(now)
        val nextMidnightMs = if (weeklySchedule != null) BusWidgetFormat.nextCampusMidnightMs(now) else null
        val synthesized = if (weeklySchedule != null && stops.isNotEmpty()) {
            weeklySchedule.synthesize(now, stops)
        } else {
            null
        }
        val departures = synthesized?.departures ?: parseDepartures(s(BusWidgetKeys.DEPARTURES_RAW))
        val lastTodayDepartureMs = synthesized?.lastTodayDepartureMs
            ?: departures.lastOrNull { it >= todayStart }
            ?: departures.lastOrNull()
        val fridayBreakStartMs = synthesized?.fridayBreakStartMs
            ?: s(BusWidgetKeys.FRIDAY_BREAK_START_EPOCH_MS).toLongOrNull()
        val fridayBreakEndMs = synthesized?.fridayBreakEndMs
            ?: s(BusWidgetKeys.FRIDAY_BREAK_END_EPOCH_MS).toLongOrNull()

        if (stops.isEmpty()) {
            setTicking(data, false)
            if (statusMessage.isEmpty()) {
                BusWidgetRefresh.requestImmediateSelfHeal(context, data)
                return presentation(Body.Blank)
            }
            return presentation(Body.Status(statusMessage))
        }
        if (departures.isEmpty()) {
            setTicking(data, false)
            if (weeklySchedule != null) {
                return presentation(
                    Body.Status(s(BusWidgetKeys.NO_SERVICE_MESSAGE).ifEmpty { statusMessage }),
                    badge = noServiceLabel,
                    tone = "muted",
                    target = nextMidnightMs,
                )
            }
            if (statusMessage.isEmpty()) {
                BusWidgetRefresh.requestImmediateSelfHeal(context, data)
                return presentation(Body.Blank)
            }
            return presentation(Body.Status(statusMessage))
        }

        val currentBusBadge = usableLabel(s(BusWidgetKeys.CURRENT_BUS_BADGE_LABEL)).ifEmpty { usableLabel(rawBadge) }
        val nextBusBadge = usableLabel(s(BusWidgetKeys.NEXT_BUS_BADGE_LABEL)).ifEmpty { usableLabel(rawBadge) }

        val card = BusWidgetCardResolver.resolve(
            nowMs = now,
            departures = departures,
            stops = stops,
            fridayBreakStartMs = fridayBreakStartMs,
            fridayBreakEndMs = fridayBreakEndMs,
            campusDayStartMs = todayStart,
        )
        return when (card) {
            is BusWidgetCard.Paused -> {
                setTicking(data, false)
                presentation(
                    Body.Status(s(BusWidgetKeys.FRIDAY_BREAK_MESSAGE)),
                    badge = usableLabel(s("widget_badge_paused"))
                        .ifEmpty { context.getString(R.string.bus_widget_badge_paused) },
                    tone = "alert",
                    target = card.resumesAtMs,
                )
            }
            is BusWidgetCard.NoService -> {
                setTicking(data, false)
                presentation(
                    Body.Status(s(BusWidgetKeys.NO_SERVICE_MESSAGE).ifEmpty { statusMessage }),
                    badge = noServiceLabel,
                    tone = "muted",
                    target = nextMidnightMs,
                )
            }
            is BusWidgetCard.Ended -> {
                setTicking(data, false)
                val endedTemplate = s(BusWidgetKeys.SERVICE_ENDED_TEMPLATE)
                val endedMsg = if (lastTodayDepartureMs != null && endedTemplate.isNotEmpty()) {
                    fillTemplate(endedTemplate, mapOf("time" to formatTime12h(lastTodayDepartureMs)))
                } else {
                    s(BusWidgetKeys.SERVICE_ENDED_MESSAGE)
                }
                presentation(
                    Body.Status(endedMsg),
                    badge = usableLabel(s("widget_badge_ended"))
                        .ifEmpty { context.getString(R.string.bus_widget_badge_ended) },
                    tone = "muted",
                    target = nextMidnightMs,
                )
            }
            is BusWidgetCard.StartsLater -> {
                // Hours before the first bus: a sentence reads better than a long
                // countdown. Nothing changes until the countdown window opens, so
                // sleep until then instead of waking every minute.
                setTicking(data, false)
                val startsTemplate = s(BusWidgetKeys.SERVICE_STARTS_TEMPLATE)
                val firstTime = formatTime12h(card.firstDepartureMs)
                val startsMsg = when {
                    startsTemplate.isNotEmpty() -> fillTemplate(startsTemplate, mapOf("time" to firstTime))
                    s(BusWidgetKeys.SERVICE_STARTS_MESSAGE).isNotEmpty() -> s(BusWidgetKeys.SERVICE_STARTS_MESSAGE)
                    else -> firstTime
                }
                presentation(
                    Body.Status(startsMsg),
                    badge = nextBusBadge,
                    tone = "primary",
                    target = card.countdownOpensAtMs,
                )
            }
            is BusWidgetCard.Exhausted -> {
                setTicking(data, false)
                presentation(Body.Blank)
            }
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
                val busLabel = if (card.isCurrentBus) nextBusBadge else s(BusWidgetKeys.FOLLOWING_BUS_LABEL)
                val followingBus = card.followingBusMs
                val bus = if (followingBus != null && busLabel.isNotEmpty()) {
                    BusRowData(busLabel, formatTime12h(followingBus), isNextBus = card.isCurrentBus)
                } else {
                    null
                }
                presentation(
                    Body.Live(
                        caption = s(if (card.isDeparture) BusWidgetKeys.DEPARTING_FROM_LABEL else BusWidgetKeys.NEXT_STOP_LABEL),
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

    /**
     * Tells [BusWidgetTickAlarm] whether the card needs per-minute repaints. Dart only knows
     * this as of its last snapshot; the native side knows it at every render (e.g. the last
     * bus has gone, or the first one is hours away), so it keeps the flag current. Dart
     * rewrites it on every snapshot, so the two never drift for long.
     */
    fun setTicking(data: SharedPreferences, active: Boolean) {
        val value = active.toString()
        if (data.getString(BusWidgetKeys.SERVICE_ACTIVE, "true") != value) {
            data.edit().putString(BusWidgetKeys.SERVICE_ACTIVE, value).apply()
        }
    }

}
