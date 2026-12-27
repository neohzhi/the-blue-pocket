package com.thebluepocket.app.widget

import android.content.SharedPreferences
import java.util.Calendar
import java.util.Locale
import java.util.TimeZone

/** Text and date helpers shared by the presenter and the refresh logic. */
internal object BusWidgetFormat {
    /** Fixed UTC+8 matching Dart's `kCampusUtcOffset` (Malaysia has no DST). */
    private val CAMPUS_TIME_ZONE: TimeZone = TimeZone.getTimeZone("GMT+08:00")

    /** A translation key that leaked through untranslated: lowercase snake_case, no spaces. */
    private val RAW_KEY_REGEX = Regex("^[a-z][a-z0-9]*(_[a-z0-9]+)+$")

    /** True when [value] looks like an i18n key rather than human-readable text. */
    fun looksLikeRawKey(value: String): Boolean = RAW_KEY_REGEX.matches(value.trim())

    /** [value] if it is displayable text, otherwise "" so callers can fall back. */
    fun usableLabel(value: String): String = if (looksLikeRawKey(value)) "" else value

    fun fillTemplate(template: String, params: Map<String, String>): String {
        var result = template
        for ((key, value) in params) result = result.replace("{$key}", value)
        return result
    }

    /** Formats time using the same 12-hour campus-time (UTC+8) format as Dart. */
    fun formatTime12h(epochMillis: Long): String {
        val cal = Calendar.getInstance(CAMPUS_TIME_ZONE).apply { timeInMillis = epochMillis }
        val hour24 = cal.get(Calendar.HOUR_OF_DAY)
        val minute = cal.get(Calendar.MINUTE)
        val hour12 = if (hour24 % 12 == 0) 12 else hour24 % 12
        val period = if (hour24 < 12) "AM" else "PM"
        return String.format(Locale.US, "%d:%02d %s", hour12, minute, period)
    }

    fun formatDuration(minutes: Int, data: SharedPreferences): String {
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

    fun isSameLocalDay(a: Long, b: Long): Boolean {
        val ca = Calendar.getInstance(CAMPUS_TIME_ZONE).apply { timeInMillis = a }
        val cb = Calendar.getInstance(CAMPUS_TIME_ZONE).apply { timeInMillis = b }
        return ca.get(Calendar.YEAR) == cb.get(Calendar.YEAR) &&
            ca.get(Calendar.DAY_OF_YEAR) == cb.get(Calendar.DAY_OF_YEAR)
    }

    /** Epoch ms of 00:00:00.000 UTC+8 on [epochMillis]'s campus calendar day. */
    fun campusDayStartMs(epochMillis: Long): Long =
        Calendar.getInstance(CAMPUS_TIME_ZONE).apply {
            timeInMillis = epochMillis
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }.timeInMillis

    /** ISO weekday (Monday = 1 .. Sunday = 7) in campus time (UTC+8). */
    fun isoWeekday(epochMillis: Long): Int {
        val dow = Calendar.getInstance(CAMPUS_TIME_ZONE).apply {
            timeInMillis = epochMillis
        }.get(Calendar.DAY_OF_WEEK)
        return if (dow == Calendar.SUNDAY) 7 else dow - 1
    }

    /** Epoch ms of the next 00:00:00.000 UTC+8 midnight after [epochMillis]. */
    fun nextCampusMidnightMs(epochMillis: Long): Long =
        campusDayStartMs(epochMillis) + 86_400_000L

}
