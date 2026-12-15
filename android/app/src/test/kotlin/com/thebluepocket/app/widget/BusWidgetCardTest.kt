package com.thebluepocket.app.widget

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** JVM tests for [BusWidgetCardResolver]: every state the widget can be in. */
class BusWidgetCardTest {
    private val min = 60_000L
    private val stops = listOf(
        RouteStop(0, "Library"), RouteStop(5, "Main Gate"), RouteStop(9, "Lake"), RouteStop(14, "Hostel"),
    )
    // Buses at t = 100, 130 and 160 minutes.
    private val deps = listOf(100 * min, 130 * min, 160 * min)

    private fun resolve(nowMin: Long, d: List<Long> = deps, s: List<RouteStop> = stops, fs: Long? = null, fe: Long? = null) =
        BusWidgetCardResolver.resolve(nowMin * min, d, s, fs?.times(min), fe?.times(min))

    @Test fun hoursBeforeFirstBusIsStartsLater() {
        val c = resolve(10) as BusWidgetCard.StartsLater
        assertEquals(100 * min, c.firstDepartureMs)
        assertEquals(55 * min, c.countdownOpensAtMs)
    }

    @Test fun insideTheCountdownWindowTheNextBusIsLiveAtItsFirstStop() {
        val c = resolve(60) as BusWidgetCard.Live
        assertFalse(c.isCurrentBus)
        assertTrue(c.isDeparture)
        assertEquals("Library", c.next.name)
        assertEquals(listOf("Main Gate", "Lake", "Hostel"), c.following.map { it.name })
        assertEquals(130 * min, c.followingBusMs)
    }

    @Test fun theWindowOnlyAppliesBeforeTheFirstBusOfTheDay() {
        // 20 minutes before the second bus, but bus 1 is still on the road or done: never StartsLater.
        assertTrue(resolve(110) is BusWidgetCard.Live)
        assertTrue(resolve(150) is BusWidgetCard.Live)
    }

    @Test fun aBusOnTheRoadIsCurrentAndSkipsStopsAlreadyPassed() {
        val c = resolve(107) as BusWidgetCard.Live
        assertTrue(c.isCurrentBus)
        assertFalse(c.isDeparture)
        assertEquals("Lake", c.next.name)
        assertEquals(109 * min, c.nextEpochMs)
        assertEquals(130 * min, c.followingBusMs)
    }

    @Test fun aStopStaysNextForTheDwellMinute() {
        assertEquals("Main Gate", (resolve(105) as BusWidgetCard.Live).next.name)
        assertEquals("Main Gate", ((BusWidgetCardResolver.resolve(105 * min + 59_000L, deps, stops, null, null)) as BusWidgetCard.Live).next.name)
        assertEquals("Lake", ((BusWidgetCardResolver.resolve(106 * min, deps, stops, null, null)) as BusWidgetCard.Live).next.name)
    }

    @Test fun lastStopOfTheLastBusStaysLiveThenEnds() {
        val last = resolve(160 + 14) as BusWidgetCard.Live
        assertEquals("Hostel", last.next.name)
        assertTrue(last.following.isEmpty())
        assertNull(last.followingBusMs)
        assertEquals(BusWidgetCard.Ended, resolve(160 + 16))
    }

    @Test fun afterTheLastBusIsEnded() {
        assertEquals(BusWidgetCard.Ended, resolve(500))
    }

    @Test fun fridayBreakWinsOverEverythingAndResumesAtItsEnd() {
        val c = resolve(107, fs = 100, fe = 120) as BusWidgetCard.Paused
        assertEquals(120 * min, c.resumesAtMs)
        assertTrue(resolve(120, fs = 100, fe = 120) is BusWidgetCard.Live) // end is exclusive
        assertTrue(resolve(99, fs = 100, fe = 120) !is BusWidgetCard.Paused)
    }

    @Test fun halfAFridayBreakIsIgnored() {
        assertTrue(resolve(107, fs = 100, fe = null) is BusWidgetCard.Live)
    }

    @Test fun emptyInputsNeverCrash() {
        assertEquals(BusWidgetCard.Ended, resolve(10, d = emptyList()))
        assertEquals(BusWidgetCard.Exhausted, resolve(10, s = emptyList()))
    }

    @Test fun unsortedDeparturesAreTheCallersProblemButNeverCrash() {
        assertTrue(resolve(60, d = deps.reversed()) is BusWidgetCard)
    }
}
