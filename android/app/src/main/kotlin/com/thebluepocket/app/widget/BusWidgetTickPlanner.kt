package com.thebluepocket.app.widget

/**
 * When the widget next needs an alarm to redraw it, decided from what it shows.
 * Pure Kotlin (no Android classes) so the rules are unit-tested on the JVM.
 *
 * The aim is that an alarm exists only while something on screen changes with time: no widget
 * placed, nothing pinned, no bus running or due soon, or the day over all mean no alarm at all.
 * Anything that changes the picture without time passing (the app writing a new snapshot, the
 * refresh button, a resize, the system's own periodic update) redraws it and plans again.
 */
internal object BusWidgetTickPlanner {
    sealed interface Plan {
        /** Cancel the alarm: nothing on screen changes by itself. */
        object Stop : Plan

        /** Redraw after [delayMs]. */
        data class Wake(val delayMs: Long) : Plan
    }

    /** Longest single sleep toward a known change point, so a bad target can't leave it dormant. */
    const val MAX_SLEEP_MS = 6 * 60 * 60_000L

    private const val MINUTE_MS = 60_000L
    private const val MIN_DELAY_MS = 1_000L

    /**
     * @param hasWidgets whether any bus widget is placed.
     * @param ticking whether the card shows a live countdown that changes every minute.
     * @param nextTargetEpochMs when the card's content changes next on its own (a bus arrives,
     *   service starts, a break ends), or null when it never does.
     */
    fun plan(hasWidgets: Boolean, ticking: Boolean, nextTargetEpochMs: Long?, nowEpochMs: Long): Plan {
        if (!hasWidgets) return Plan.Stop
        val target = nextTargetEpochMs?.takeIf { it > nowEpochMs }
        if (!ticking) {
            // Sleep until the known change point; with none, only an outside redraw matters.
            return if (target == null) Plan.Stop else Plan.Wake((target - nowEpochMs).coerceAtMost(MAX_SLEEP_MS))
        }
        // Live countdown: the next minute boundary, or an earlier arrival.
        val nextMinute = (nowEpochMs / MINUTE_MS + 1) * MINUTE_MS
        val at = if (target != null && target < nextMinute) target else nextMinute
        return Plan.Wake((at - nowEpochMs).coerceIn(MIN_DELAY_MS, MINUTE_MS))
    }
}
