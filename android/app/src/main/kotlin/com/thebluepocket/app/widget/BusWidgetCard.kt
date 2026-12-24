package com.thebluepocket.app.widget

/** One stop on a route: minutes after departure, and its display name. */
internal data class RouteStop(val offsetMinutes: Int, val name: String)

/**
 * What the widget is about right now, decided from today's departures and the
 * stop list alone. Pure Kotlin (no Android classes) so every branch is
 * unit-tested on the JVM; the provider only turns a card into pixels.
 */
internal sealed interface BusWidgetCard {
    /** Friday prayer break: nothing runs until [resumesAtMs]. */
    data class Paused(val resumesAtMs: Long) : BusWidgetCard

    /** Every bus of the day has finished. */
    object Ended : BusWidgetCard

    /** No buses are scheduled on the current campus day (even if a carryover just finished). */
    object NoService : BusWidgetCard

    /** Hours before the first bus; the countdown window opens at [countdownOpensAtMs]. */
    data class StartsLater(val firstDepartureMs: Long, val countdownOpensAtMs: Long) : BusWidgetCard

    /** A bus on the road or about to leave: the headline is the countdown to [next]. */
    data class Live(
        val baseEpochMs: Long,
        val isCurrentBus: Boolean,
        val next: RouteStop,
        /** True when [next] is the first stop, i.e. the bus is departing rather than arriving. */
        val isDeparture: Boolean,
        /** Stops after [next], in order. */
        val following: List<RouteStop>,
        /** The first departure after [baseEpochMs], if any. */
        val followingBusMs: Long?,
    ) : BusWidgetCard {
        val nextEpochMs: Long get() = baseEpochMs + next.offsetMinutes * 60_000L
    }

    /** Defensive: nothing left on this trip; Dart recomputes on its next refresh. */
    object Exhausted : BusWidgetCard
}

internal object BusWidgetCardResolver {
    /** A stop stays "next" this long after the bus is due, so "Arriving now" is visible. */
    const val STOP_DWELL_MS = 60_000L

    /** Before the first bus of the day, only count down once it is this close. */
    const val SERVICE_START_COUNTDOWN_MS = 45 * 60_000L

    fun resolve(
        nowMs: Long,
        departures: List<Long>,
        stops: List<RouteStop>,
        fridayBreakStartMs: Long?,
        fridayBreakEndMs: Long?,
        campusDayStartMs: Long = BusWidgetFormat.campusDayStartMs(nowMs),
    ): BusWidgetCard {
        if (departures.isEmpty()) return BusWidgetCard.Ended
        if (stops.isEmpty()) return BusWidgetCard.Exhausted

        val tripDurationMs = stops.maxOf { it.offsetMinutes } * 60_000L

        // The bus on the road, if any (it stays "live" briefly after its last stop).
        // Includes yesterday's overnight carryovers and pre-break trips finishing mid-break.
        val active = departures.lastOrNull { dep ->
            dep <= nowMs && nowMs < dep + tripDurationMs + STOP_DWELL_MS
        }
        val baseEpoch: Long
        val isCurrentBus: Boolean
        if (active != null) {
            baseEpoch = active
            isCurrentBus = true
        } else if (fridayBreakStartMs != null && fridayBreakEndMs != null &&
            nowMs in fridayBreakStartMs until fridayBreakEndMs
        ) {
            return BusWidgetCard.Paused(fridayBreakEndMs)
        } else {
            val firstTodayDeparture = departures.firstOrNull { it >= campusDayStartMs }
                ?: return BusWidgetCard.NoService
            val upcoming = departures.firstOrNull { it > nowMs } ?: return BusWidgetCard.Ended
            if (upcoming == firstTodayDeparture && upcoming - nowMs > SERVICE_START_COUNTDOWN_MS) {
                return BusWidgetCard.StartsLater(upcoming, upcoming - SERVICE_START_COUNTDOWN_MS)
            }
            baseEpoch = upcoming
            isCurrentBus = false
        }

        val ahead = stops.filter { baseEpoch + it.offsetMinutes * 60_000L + STOP_DWELL_MS > nowMs }
        val next = ahead.firstOrNull() ?: return BusWidgetCard.Exhausted
        return BusWidgetCard.Live(
            baseEpochMs = baseEpoch,
            isCurrentBus = isCurrentBus,
            next = next,
            isDeparture = next == stops.first(),
            following = ahead.drop(1),
            followingBusMs = departures.firstOrNull { it > baseEpoch },
        )
    }
}
