package com.thebluepocket.app.widget

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.TimeZone

/** JVM tests confirming campus-time (UTC+8) formatting regardless of device timezone. */
class BusWidgetFormatTest {
    private fun withDefaultTimeZone(id: String, block: () -> Unit) {
        val previous = TimeZone.getDefault()
        TimeZone.setDefault(TimeZone.getTimeZone(id))
        try {
            block()
        } finally {
            TimeZone.setDefault(previous)
        }
    }

    @Test fun formatTime12hAlwaysUsesCampusUtcPlus8() {
        // 2026-12-07 00:30:00 UTC == 2026-12-07 08:30:00 MYT (UTC+8).
        val epochMs = 1796603400000L
        withDefaultTimeZone("UTC") {
            assertEquals("8:30 AM", BusWidgetFormat.formatTime12h(epochMs))
        }
        withDefaultTimeZone("GMT+07:00") {
            assertEquals("8:30 AM", BusWidgetFormat.formatTime12h(epochMs))
        }
    }

    @Test fun isSameLocalDayUsesCampusMidnight() {
        // 2026-12-07 15:59:00 UTC == 2026-12-07 23:59:00 MYT
        // 2026-12-07 16:01:00 UTC == 2026-12-08 00:01:00 MYT
        val beforeCampusMidnight = 1796659140000L
        val afterCampusMidnight = 1796659260000L
        withDefaultTimeZone("UTC") {
            assertFalse(BusWidgetFormat.isSameLocalDay(beforeCampusMidnight, afterCampusMidnight))
            assertTrue(BusWidgetFormat.isSameLocalDay(afterCampusMidnight, afterCampusMidnight + 3_600_000L))
        }
    }

    @Test fun campusDayStartMsUsesCampusUtcPlus8Midnight() {
        // 2026-12-07 16:01:00 UTC == 2026-12-08 00:01:00 MYT
        // Expected start of campus day: 2026-12-08 00:00:00 MYT == 2026-12-07 16:00:00 UTC
        val afterCampusMidnight = 1796659260000L
        val expectedMidnight = 1796659200000L
        withDefaultTimeZone("UTC") {
            assertEquals(expectedMidnight, BusWidgetFormat.campusDayStartMs(afterCampusMidnight))
        }
        withDefaultTimeZone("America/New_York") {
            assertEquals(expectedMidnight, BusWidgetFormat.campusDayStartMs(afterCampusMidnight))
        }
    }
}
