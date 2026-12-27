package com.thebluepocket.app.widget

import org.junit.Assert.assertEquals
import org.junit.Test

/** JVM tests for [BusWidgetTickPlanner]: when an alarm may exist at all. */
class BusWidgetTickPlannerTest {
    private val min = 60_000L
    private val now = 1_000 * min + 20_000L // 20 s into a minute

    private fun plan(
        hasWidgets: Boolean = true,
        ticking: Boolean = true,
        target: Long? = null,
    ) = BusWidgetTickPlanner.plan(hasWidgets, ticking, target, now)

    @Test fun noWidgetPlacedMeansNoAlarmEvenWhileTicking() {
        assertEquals(BusWidgetTickPlanner.Plan.Stop, plan(hasWidgets = false, ticking = true, target = now + min))
    }

    @Test fun liveCountdownWakesAtTheNextMinuteBoundary() {
        assertEquals(BusWidgetTickPlanner.Plan.Wake(40_000L), plan())
    }

    @Test fun liveCountdownWakesEarlierForAnArrivalBeforeTheBoundary() {
        assertEquals(BusWidgetTickPlanner.Plan.Wake(15_000L), plan(target = now + 15_000L))
    }

    @Test fun liveCountdownIgnoresAnArrivalAfterTheBoundary() {
        assertEquals(BusWidgetTickPlanner.Plan.Wake(40_000L), plan(target = now + 5 * min))
    }

    @Test fun liveCountdownNeverWakesInUnderASecond() {
        assertEquals(BusWidgetTickPlanner.Plan.Wake(1_000L), plan(target = now + 10L))
    }

    @Test fun notTickingSleepsUntilTheKnownChangePoint() {
        assertEquals(BusWidgetTickPlanner.Plan.Wake(45 * min), plan(ticking = false, target = now + 45 * min))
    }

    @Test fun notTickingNeverSleepsMoreThanSixHoursAtOnce() {
        assertEquals(
            BusWidgetTickPlanner.Plan.Wake(BusWidgetTickPlanner.MAX_SLEEP_MS),
            plan(ticking = false, target = now + 20 * 60 * min),
        )
    }

    @Test fun notTickingWithNothingToWaitForMeansNoAlarm() {
        assertEquals(BusWidgetTickPlanner.Plan.Stop, plan(ticking = false, target = null))
    }

    @Test fun notTickingWithAPastTargetMeansNoAlarm() {
        assertEquals(BusWidgetTickPlanner.Plan.Stop, plan(ticking = false, target = now - min))
    }

    @Test fun notTickingWithRetryTargetSchedulesWakeInsteadOfStopping() {
        assertEquals(BusWidgetTickPlanner.Plan.Wake(5_000L), plan(ticking = false, target = now + 5_000L))
        assertEquals(BusWidgetTickPlanner.Plan.Wake(60_000L), plan(ticking = false, target = now + 60_000L))
    }
}
