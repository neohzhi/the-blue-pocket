package com.thebluepocket.app.widget

/**
 * Pure-Kotlin parser and day-rollover synthesizer for the weekly schedule JSON
 * Dart writes (`widget_weekly_schedule_json`). Avoids `org.json` so JVM unit
 * tests run cleanly without Android stubs.
 *
 * Schema:
 * `{"days":{"1":[480,540],...,"7":[]},"fridayBreak":true,"fridayBreakStartMin":750,"fridayBreakEndMin":870}`
 */
internal data class BusWidgetWeeklySchedule(
    val days: Map<Int, List<Int>>,
    val fridayBreak: Boolean,
    val fridayBreakStartMin: Int,
    val fridayBreakEndMin: Int,
) {
    data class DaySchedule(
        val departures: List<Long>,
        val firstTodayDepartureMs: Long?,
        val lastTodayDepartureMs: Long?,
        val fridayBreakStartMs: Long?,
        val fridayBreakEndMs: Long?,
    )

    /** Synthesizes carryovers, today's departures, and Friday break window in UTC+8. */
    fun synthesize(nowMs: Long, stops: List<RouteStop>): DaySchedule {
        val todayStart = BusWidgetFormat.campusDayStartMs(nowMs)
        val yesterdayStart = todayStart - MS_PER_DAY
        val todayWeekday = BusWidgetFormat.isoWeekday(nowMs)
        val yesterdayWeekday = BusWidgetFormat.isoWeekday(yesterdayStart)
        val tripDurationMin = stops.maxOfOrNull { it.offsetMinutes } ?: 0

        val yesterdayMins = days[yesterdayWeekday].orEmpty()
        val todayMins = days[todayWeekday].orEmpty()

        val carryover = yesterdayMins
            .filter { it + tripDurationMin >= MINUTES_PER_DAY }
            .map { yesterdayStart + it * MS_PER_MINUTE }
        val today = todayMins
            .map { todayStart + it * MS_PER_MINUTE }
            .sorted()

        val hasBreak = fridayBreak && todayWeekday == 5 && fridayBreakEndMin > fridayBreakStartMin
        return DaySchedule(
            departures = (carryover + today).sorted(),
            firstTodayDepartureMs = today.firstOrNull(),
            lastTodayDepartureMs = today.lastOrNull(),
            fridayBreakStartMs = if (hasBreak) todayStart + fridayBreakStartMin * MS_PER_MINUTE else null,
            fridayBreakEndMs = if (hasBreak) todayStart + fridayBreakEndMin * MS_PER_MINUTE else null,
        )
    }

    companion object {
        private const val MS_PER_MINUTE = 60_000L
        private const val MS_PER_DAY = 86_400_000L
        private const val MINUTES_PER_DAY = 1440

        private val DAYS_BLOCK_REGEX = Regex("\"days\"\\s*:\\s*\\{([^}]*)\\}")
        private val DAY_ENTRY_REGEX = Regex("\"([1-7])\"\\s*:\\s*\\[([^]]*)\\]")
        private val NUMBER_REGEX = Regex("\\d+")
        private val FRIDAY_BREAK_REGEX = Regex("\"fridayBreak\"\\s*:\\s*(true|false)")
        private val FRIDAY_START_REGEX = Regex("\"fridayBreakStartMin\"\\s*:\\s*(\\d+)")
        private val FRIDAY_END_REGEX = Regex("\"fridayBreakEndMin\"\\s*:\\s*(\\d+)")

        fun parse(raw: String): BusWidgetWeeklySchedule? {
            if (raw.isBlank()) return null
            val daysMatch = DAYS_BLOCK_REGEX.find(raw) ?: return null
            val days = HashMap<Int, List<Int>>(7)
            for (entry in DAY_ENTRY_REGEX.findAll(daysMatch.groupValues[1])) {
                val weekday = entry.groupValues[1].toIntOrNull() ?: continue
                val mins = NUMBER_REGEX.findAll(entry.groupValues[2])
                    .mapNotNull { it.value.toIntOrNull() }
                    .toList()
                days[weekday] = mins
            }
            if (days.isEmpty()) return null
            val fridayBreak = FRIDAY_BREAK_REGEX.find(raw)?.groupValues?.get(1) == "true"
            val breakStart = FRIDAY_START_REGEX.find(raw)?.groupValues?.get(1)?.toIntOrNull() ?: 750
            val breakEnd = FRIDAY_END_REGEX.find(raw)?.groupValues?.get(1)?.toIntOrNull() ?: 870
            return BusWidgetWeeklySchedule(
                days = days,
                fridayBreak = fridayBreak,
                fridayBreakStartMin = breakStart,
                fridayBreakEndMin = breakEnd,
            )
        }
    }
}
