import Foundation

/// Pure port of BusWidgetProvider.kt's `bindContentState` and
/// `bindStopsSection`. Computes what to render from the same App Group data
/// Flutter writes (today's departures + the stop list), with no app wake-up
/// and no background execution: just reading `UserDefaults` at render time.
///
/// Every route is handled identically. There is no loop/shuttle split: the
/// card shows the next stop with a countdown, then the stops after it.
///
/// Where Kotlin's `scheduleTickAlarm` re-arms an OS alarm to repaint,
/// `nextTarget` on the returned `BusWidgetContent` tells BusWidgetProvider
/// where to put the next timeline entry.
enum BusWidgetStateEngine {
    /// A stop stays "next" this long after the bus is due, so "Arriving now" is visible.
    private static let stopDwell: TimeInterval = 60

    /// Before the first bus of the day, only count down once it is this close.
    private static let serviceStartCountdown: TimeInterval = 45 * 60

    /// Stored text, or `fallback` when missing / an untranslated key leaked
    /// through. Mirrors the `takeUnless { isEmpty || looksLikeRawKey }` fallbacks.
    private static func textOrFallback(_ value: String, _ fallback: String) -> String {
        (value.isEmpty || BusWidgetFormatting.looksLikeRawKey(value)) ? fallback : value
    }

    static func computeContent(now: Date, store: BusWidgetStore) -> BusWidgetContent {
        // Before the app has ever written a snapshot these keys are missing:
        // fall back to short localized strings, like bindEmptyState.
        func emptyContent() -> BusWidgetContent {
            .empty(
                title: textOrFallback(store.string(BusWidgetKeys.emptyTitle), BusWidgetStrings.emptyTitle),
                body: textOrFallback(store.string(BusWidgetKeys.emptyBody), BusWidgetStrings.emptyBody)
            )
        }

        guard store.bool(BusWidgetKeys.hasPin) else { return emptyContent() }

        let routeId = store.string(BusWidgetKeys.routeId)
        let routeName = store.string(BusWidgetKeys.routeName)
        let statusMessage = store.string(BusWidgetKeys.statusMessage)
        let noServiceLabel = textOrFallback(
            store.string(BusWidgetKeys.badgeNoService), BusWidgetStrings.noService
        )

        // The pill must be a short label. Snapshots written by older builds put
        // the whole "no buses today" sentence in it, and snapshots can carry an
        // untranslated key: show the short "No service" label in both cases.
        let rawBadge = store.string(BusWidgetKeys.badgeLabel)
        let badgeLabel: String
        if !statusMessage.isEmpty, rawBadge.caseInsensitiveCompare(statusMessage) == .orderedSame {
            badgeLabel = noServiceLabel
        } else if BusWidgetFormatting.looksLikeRawKey(rawBadge) {
            badgeLabel = noServiceLabel
        } else {
            badgeLabel = rawBadge
        }
        let badgeTone = BadgeTone(rawValue: store.string(BusWidgetKeys.badgeTone)) ?? .primary
        let refreshLabel = store.string(BusWidgetKeys.refreshLabel).isEmpty
            ? "Refresh" : store.string(BusWidgetKeys.refreshLabel)

        let updatedAt = store.string(BusWidgetKeys.updatedAt)
        let lastRefresh = store.date(BusWidgetKeys.lastRefreshEpochMs)
        // Timetable data is deterministic within a day, so a same-day snapshot
        // is accurate. Flag it only once the date has rolled over without the
        // app refreshing it.
        let isStale = lastRefresh.map { !Calendar.current.isDate($0, inSameDayAs: now) } ?? false
        let updatedAtText = isStale ? updatedAt + BusWidgetStrings.staleSuffix : updatedAt

        let departures = BusWidgetFormatting.parseDepartures(store.string(BusWidgetKeys.departuresRaw))
        let stops = BusWidgetFormatting.parseStops(store.string(BusWidgetKeys.stopsRaw))

        // Mutable header state, overridden as the live state is worked out.
        var header = (label: badgeLabel, tone: badgeTone)

        func content(_ body: BusWidgetBody, _ nextTarget: Date?) -> BusWidgetContent {
            BusWidgetContent(
                routeId: routeId, routeName: routeName,
                badgeLabel: header.label.uppercased(), badgeTone: header.tone,
                updatedAtText: updatedAtText, refreshLabel: refreshLabel,
                body: body, nextTarget: nextTarget
            )
        }

        // No service today, or a snapshot written before departures/stops were
        // stored. Show Dart's sentence; with none, the empty state asks the
        // user to open the app (iOS cannot self-heal the snapshot).
        guard !departures.isEmpty, !stops.isEmpty else {
            if !statusMessage.isEmpty {
                return content(.status(message: statusMessage), nil)
            }
            return emptyContent()
        }

        let currentBusBadge: String = {
            let v = BusWidgetFormatting.usableLabel(store.string(BusWidgetKeys.currentBusBadgeLabel))
            return v.isEmpty ? BusWidgetFormatting.usableLabel(rawBadge) : v
        }()
        let nextBusBadge: String = {
            let v = BusWidgetFormatting.usableLabel(store.string(BusWidgetKeys.nextBusBadgeLabel))
            return v.isEmpty ? BusWidgetFormatting.usableLabel(rawBadge) : v
        }()

        // 1. Friday prayer break: nothing runs, so say so instead of counting down.
        if let start = store.date(BusWidgetKeys.fridayBreakStartEpoch),
           let end = store.date(BusWidgetKeys.fridayBreakEndEpoch),
           now >= start, now < end {
            let paused = BusWidgetFormatting.usableLabel(store.string(BusWidgetKeys.badgePaused))
            header.label = paused.isEmpty ? "PAUSED" : paused
            header.tone = .alert
            return content(.status(message: store.string(BusWidgetKeys.fridayBreakMessage)), end)
        }

        let tripDuration = TimeInterval((stops.map(\.offsetMinutes).max() ?? 0) * 60)

        // 2. Which departure the card is about: the bus on the road (it stays
        //    "live" briefly after its last stop), else the next one.
        let baseDeparture: Date
        let isCurrentBus: Bool
        if let active = departures.last(where: { $0 <= now && now < $0.addingTimeInterval(tripDuration + stopDwell) }) {
            baseDeparture = active
            isCurrentBus = true
        } else {
            guard let upcoming = departures.first(where: { $0 > now }) else {
                let ended = BusWidgetFormatting.usableLabel(store.string(BusWidgetKeys.badgeEnded))
                header.label = ended.isEmpty ? "ENDED" : ended
                header.tone = .muted
                return content(.status(message: store.string(BusWidgetKeys.serviceEndedMessage)), nil)
            }
            if upcoming == departures.first, upcoming.timeIntervalSince(now) > serviceStartCountdown {
                // Hours before the first bus: a sentence reads better than a long
                // countdown. Nothing changes until the countdown window opens, so
                // the next entry goes there (Android sleeps until then too).
                header.label = nextBusBadge
                header.tone = .primary
                let message = store.string(BusWidgetKeys.serviceStartsMessage).isEmpty
                    ? BusWidgetFormatting.formatTime12h(upcoming)
                    : store.string(BusWidgetKeys.serviceStartsMessage)
                return content(.status(message: message), upcoming.addingTimeInterval(-serviceStartCountdown))
            }
            baseDeparture = upcoming
            isCurrentBus = false
        }

        func stopDate(_ stop: RouteStop) -> Date {
            baseDeparture.addingTimeInterval(TimeInterval(stop.offsetMinutes * 60))
        }

        let ahead = stops.filter { stopDate($0).addingTimeInterval(stopDwell) > now }
        guard let next = ahead.first else {
            // Defensive: nothing left on this trip; Dart recomputes on next refresh.
            return content(.status(message: ""), nil)
        }

        // Header: which bus this is.
        header.label = isCurrentBus ? currentBusBadge : nextBusBadge
        header.tone = isCurrentBus ? .secondary : .primary

        // Headline: countdown to the next stop. The first stop is a departure.
        let target = stopDate(next)
        let isDeparture = next == stops.first
        let headline = BusWidgetFormatting.countdownText(
            target: target, now: now,
            inTemplate: store.string(isDeparture ? BusWidgetKeys.departEtaInTemplate : BusWidgetKeys.arriveEtaInTemplate),
            nowTemplate: store.string(isDeparture ? BusWidgetKeys.departEtaNowTemplate : BusWidgetKeys.arriveEtaNowTemplate),
            store: store
        )
        let shortETA = BusWidgetFormatting.shortCountdownText(
            target: target, now: now,
            nowTemplate: store.string(isDeparture ? BusWidgetKeys.departEtaNowTemplate : BusWidgetKeys.arriveEtaNowTemplate),
            store: store
        )
        let caption = store.string(isDeparture ? BusWidgetKeys.departingFromLabel : BusWidgetKeys.nextStopLabel)

        // Every stop after the headline stop is a candidate; BusWidgetView
        // decides how many are drawn from the room it is actually given.
        let candidateRows = ahead.dropFirst().map {
            StopRow(name: $0.name, time: BusWidgetFormatting.formatTime12h(stopDate($0)))
        }

        // The bus after the one this card is about. With a bus on the road that is
        // the genuine "Next Bus"; when the card already shows the next bus it is
        // the one after it, so it must not be labelled "Next Bus".
        var busRow: BusRow?
        let busLabel = isCurrentBus ? nextBusBadge : store.string(BusWidgetKeys.followingBusLabel)
        if !busLabel.isEmpty, let followingBus = departures.first(where: { $0 > baseDeparture }) {
            busRow = BusRow(
                label: busLabel,
                time: BusWidgetFormatting.formatTime12h(followingBus),
                isNextBus: isCurrentBus
            )
        }

        return content(
            .stops(
                caption: caption.uppercased(), stopName: next.name, headline: headline,
                shortETA: shortETA, rows: Array(candidateRows), busRow: busRow
            ),
            target
        )
    }
}
