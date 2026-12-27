package com.thebluepocket.app.widget

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.Calendar
import java.util.TimeZone

/** Pure JVM tests for [BusWidgetWeeklySchedule]: native UTC+8 midnight rollover. */
class BusWidgetWeeklyScheduleTest {
    private val campusTz = TimeZone.getTimeZone("GMT+08:00")
    private val min = 60_000L

    private fun campusMs(year: Int, month1: Int, day: Int, hour: Int, minute: Int): Long =
        Calendar.getInstance(campusTz).apply {
            set(year, month1 - 1, day, hour, minute, 0)
            set(Calendar.MILLISECOND, 0)
        }.timeInMillis

    private val sampleJson = """
        {"days":{"1":[480,1380],"2":[540],"3":[540],"4":[540],"5":[480,1380],"6":[],"7":[]},"fridayBreak":true,"fridayBreakStartMin":750,"fridayBreakEndMin":870}
    """.trimIndent()

    @Test fun parsesValidWeeklyScheduleJson() {
        val parsed = BusWidgetWeeklySchedule.parse(sampleJson)
        assertNotNull(parsed)
        assertEquals(listOf(480, 1380), parsed!!.days[1])
        assertEquals(emptyList<Int>(), parsed.days[6])
        assertTrue(parsed.fridayBreak)
        assertEquals(750, parsed.fridayBreakStartMin)
        assertEquals(870, parsed.fridayBreakEndMin)
    }

    @Test fun returnsNullForBlankOrMalformedJson() {
        assertNull(BusWidgetWeeklySchedule.parse(""))
        assertNull(BusWidgetWeeklySchedule.parse("{}"))
        assertNull(BusWidgetWeeklySchedule.parse("not-json"))
    }

    @Test fun sundayToMondayRolloverProducesMondayDepartures() {
        // 2026-12-07 is Monday in UTC+8.
        val mondayMorning = campusMs(2026, 12, 7, 1, 0)
        val mondayStart = campusMs(2026, 12, 7, 0, 0)
        val schedule = BusWidgetWeeklySchedule.parse(sampleJson)!!
        val stops = listOf(RouteStop(0, "Campus"), RouteStop(20, "Hostel"))

        val day = schedule.synthesize(mondayMorning, stops)
        assertEquals(listOf(mondayStart + 480 * min, mondayStart + 1380 * min), day.departures)
        assertEquals(mondayStart + 480 * min, day.firstTodayDepartureMs)
        assertEquals(mondayStart + 1380 * min, day.lastTodayDepartureMs)
        assertNull(day.fridayBreakStartMs)
        assertNull(day.fridayBreakEndMs)
    }

    @Test fun fridayBreakWindowOnlySynthesizedOnFriday() {
        val friday = campusMs(2026, 12, 11, 10, 0) // Friday
        val fridayStart = campusMs(2026, 12, 11, 0, 0)
        val schedule = BusWidgetWeeklySchedule.parse(sampleJson)!!
        val stops = listOf(RouteStop(0, "Campus"), RouteStop(20, "Hostel"))

        val day = schedule.synthesize(friday, stops)
        assertEquals(fridayStart + 750 * min, day.fridayBreakStartMs)
        assertEquals(fridayStart + 870 * min, day.fridayBreakEndMs)
    }

    @Test fun fridayOvernightCarryoverSurvivesIntoSaturdayNoService() {
        val saturdayEarly = campusMs(2026, 12, 12, 0, 5) // Saturday
        val fridayStart = campusMs(2026, 12, 11, 0, 0)
        val schedule = BusWidgetWeeklySchedule.parse(sampleJson)!!
        val stops = listOf(RouteStop(0, "Campus"), RouteStop(80, "Uniciti"))

        val day = schedule.synthesize(saturdayEarly, stops)
        assertEquals(listOf(fridayStart + 1380 * min), day.departures)
        assertNull(day.firstTodayDepartureMs)
        assertNull(day.lastTodayDepartureMs)
    }
}
