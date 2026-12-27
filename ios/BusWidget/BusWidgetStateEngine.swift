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
        let weeklySchedule = BusWidgetFormatting.parseWeeklySchedule(store.string(BusWidgetKeys.weeklyScheduleJson))
        // When static weekly schedule rules are stored, the widget rolls over
        // accurately at campus midnight without needing Dart, so suppress the
        // day-rollover stale badge. Legacy snapshots keep the old check.
        let isStale = weeklySchedule == nil
            ? (lastRefresh.map { !BusWidgetFormatting.campusCalendar.isDate($0, inSameDayAs: now) } ?? false)
            : false
        let staleSuffix = textOrFallback(store.string(BusWidgetKeys.staleSuffix), BusWidgetStrings.staleSuffix)
        let updatedAtText = isStale ? updatedAt + staleSuffix : updatedAt

        let stops = BusWidgetFormatting.parseStops(store.string(BusWidgetKeys.stopsRaw))
        let todayStart = BusWidgetFormatting.campusDayStart(for: now)

        let departures: [Date]
        let firstTodayDeparture: Date?
        let lastTodayDeparture: Date?
        let fridayBreakStart: Date?
        let fridayBreakEnd: Date?

        if let weekly = weeklySchedule {
            let yesterdayStart = BusWidgetFormatting.campusCalendar.date(byAdding: .day, value: -1, to: todayStart)
                ?? todayStart.addingTimeInterval(-86_400)
            let todayWeekday = BusWidgetFormatting.isoWeekday(for: now)
            let yesterdayWeekday = BusWidgetFormatting.isoWeekday(for: yesterdayStart)
            let tripDurationMin = stops.map(\.offsetMinutes).max() ?? 0
            let yesterdayMins = weekly.days[String(yesterdayWeekday)] ?? []
            let todayMins = weekly.days[String(todayWeekday)] ?? []

            let carryover = yesterdayMins
                .filter { $0 + tripDurationMin >= 1440 }
                .map { yesterdayStart.addingTimeInterval(TimeInterval($0 * 60)) }
            let today = todayMins
                .map { todayStart.addingTimeInterval(TimeInterval($0 * 60)) }
                .sorted()

            departures = (carryover + today).sorted()
            firstTodayDeparture = today.first
            lastTodayDeparture = today.last
            if weekly.fridayBreak && todayWeekday == 5 {
                fridayBreakStart = todayStart.addingTimeInterval(TimeInterval(weekly.fridayBreakStartMin * 60))
                fridayBreakEnd = todayStart.addingTimeInterval(TimeInterval(weekly.fridayBreakEndMin * 60))
            } else {
                fridayBreakStart = nil
                fridayBreakEnd = nil
            }
        } else {
            let parsed = BusWidgetFormatting.parseDepartures(store.string(BusWidgetKeys.departuresRaw))
            let today = parsed.filter { $0 >= todayStart }
            departures = parsed
            firstTodayDeparture = today.first
            lastTodayDeparture = today.last ?? parsed.last
            fridayBreakStart = store.date(BusWidgetKeys.fridayBreakStartEpoch)
            fridayBreakEnd = store.date(BusWidgetKeys.fridayBreakEndEpoch)
        }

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

        let noServiceMsg = store.string(BusWidgetKeys.noServiceMessage).isEmpty
            ? statusMessage
            : store.string(BusWidgetKeys.noServiceMessage)

        guard !stops.isEmpty else {
            if !statusMessage.isEmpty {
                return content(.status(message: statusMessage), nil)
            }
            return emptyContent()
        }

        // No departures at all (including carryovers): show "No service" when
        // weekly rules confirm it, otherwise preserve legacy status/empty fallback.
        if departures.isEmpty {
            if weeklySchedule != nil {
                header.label = noServiceLabel
                header.tone = .muted
                return content(.status(message: noServiceMsg), nil)
            }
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

        let tripDuration = TimeInterval((stops.map(\.offsetMinutes).max() ?? 0) * 60)

        // 1. A bus already on the road (including yesterday's overnight carryover
        //    and pre-break trips finishing mid-break) stays live until dwell ends.
        let baseDeparture: Date
        let isCurrentBus: Bool
        if let active = departures.last(where: { $0 <= now && now < $0.addingTimeInterval(tripDuration + stopDwell) }) {
            baseDeparture = active
            isCurrentBus = true
        } else if let start = fridayBreakStart,
                  let end = fridayBreakEnd,
                  now >= start, now < end {
            // 2. Friday prayer break: nothing runs, so say so instead of counting down.
            let paused = BusWidgetFormatting.usableLabel(store.string(BusWidgetKeys.badgePaused))
            header.label = paused.isEmpty ? "PAUSED" : paused
            header.tone = .alert
            return content(.status(message: store.string(BusWidgetKeys.fridayBreakMessage)), end)
        } else {
            // 3. After any carryover ends on a day with no service (e.g. Saturday),
            //    report "No service" instead of "Ended".
            guard let firstToday = firstTodayDeparture else {
                header.label = noServiceLabel
                header.tone = .muted
                return content(.status(message: noServiceMsg), nil)
            }
            guard let upcoming = departures.first(where: { $0 > now }) else {
                let ended = BusWidgetFormatting.usableLabel(store.string(BusWidgetKeys.badgeEnded))
                header.label = ended.isEmpty ? "ENDED" : ended
                header.tone = .muted
                let endedTemplate = store.string(BusWidgetKeys.serviceEndedTemplate)
                let endedMsg: String
                if let lastToday = lastTodayDeparture, !endedTemplate.isEmpty {
                    endedMsg = BusWidgetFormatting.fillTemplate(
                        endedTemplate,
                        ["time": BusWidgetFormatting.formatTime12h(lastToday)]
                    )
                } else {
                    endedMsg = store.string(BusWidgetKeys.serviceEndedMessage)
                }
                return content(.status(message: endedMsg), nil)
            }
            if upcoming == firstToday, upcoming.timeIntervalSince(now) > serviceStartCountdown {
                // Hours before the first bus of today: a sentence reads better than
                // a long countdown. Nothing changes until the countdown window opens.
                header.label = nextBusBadge
                header.tone = .primary
                let startsTemplate = store.string(BusWidgetKeys.serviceStartsTemplate)
                let fallbackTime = BusWidgetFormatting.formatTime12h(upcoming)
                let message: String
                if !startsTemplate.isEmpty {
                    message = BusWidgetFormatting.fillTemplate(startsTemplate, ["time": fallbackTime])
                } else if !store.string(BusWidgetKeys.serviceStartsMessage).isEmpty {
                    message = store.string(BusWidgetKeys.serviceStartsMessage)
                } else {
                    message = fallbackTime
                }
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
