import WidgetKit
import SwiftUI

struct BusWidgetEntry: TimelineEntry {
    let date: Date
    let content: BusWidgetContent
}

/// Builds the timeline WidgetKit renders from. The counterpart of Android's
/// onUpdate + `scheduleTickAlarm`:
///
///  - While a countdown is live, one entry per minute (plus one exactly when a
///    stop is due), so the "Arriving in N min" text never freezes.
///  - Otherwise the timeline jumps straight to the next moment the card changes
///    (Friday break ends, countdown window opens), as Android sleeps until then.
///  - Nothing scheduled -> check again in 30 minutes (Android's idle backoff).
struct BusWidgetProvider: TimelineProvider {
    /// How far ahead one timeline reaches. Reloads are cheap but budgeted.
    private static let horizon: TimeInterval = 90 * 60
    private static let maxEntries = 90
    private static let idleBackoff: TimeInterval = 30 * 60
    private static let maxSleep: TimeInterval = 6 * 60 * 60
    private static let minReload: TimeInterval = 60

    func placeholder(in context: Context) -> BusWidgetEntry {
        BusWidgetEntry(date: Date(), content: BusWidgetContent.samplePreview)
    }

    func getSnapshot(in context: Context, completion: @escaping (BusWidgetEntry) -> Void) {
        // Gallery previews get the self-contained sample so they always look
        // right; a placed widget gets its real current state.
        if context.isPreview {
            completion(BusWidgetEntry(date: Date(), content: BusWidgetContent.samplePreview))
            return
        }
        let now = Date()
        completion(BusWidgetEntry(
            date: now,
            content: BusWidgetStateEngine.computeContent(now: now, store: BusWidgetStore())
        ))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BusWidgetEntry>) -> Void) {
        deliver(attempt: 0, completion: completion)
    }

    /// Flutter writes the snapshot key by key, so a reload that lands mid-write
    /// would read half old / half new data. Android skips painting while
    /// `widget_write_in_progress` is set; here we wait briefly and retry,
    /// then render anyway (the flag self-expires after 30 s).
    private func deliver(attempt: Int, completion: @escaping (Timeline<BusWidgetEntry>) -> Void) {
        let store = BusWidgetStore()
        if attempt < 6, store.isWriteInProgress(now: Date()) {
            DispatchQueue.global().asyncAfter(deadline: .now() + 0.5) {
                self.deliver(attempt: attempt + 1, completion: completion)
            }
            return
        }
        completion(Self.buildTimeline(now: Date(), store: store))
    }

    static func buildTimeline(now: Date, store: BusWidgetStore) -> Timeline<BusWidgetEntry> {
        let horizonEnd = now.addingTimeInterval(horizon)
        var entries: [BusWidgetEntry] = []
        var cursor = now
        var reloadAt = now.addingTimeInterval(idleBackoff)

        while true {
            let content = BusWidgetStateEngine.computeContent(now: cursor, store: store)
            entries.append(BusWidgetEntry(date: cursor, content: content))

            // When does this frame stop being right?
            let nextChange: Date?
            if content.isLive {
                let minuteMark = nextMinuteBoundary(after: cursor)
                if let target = content.nextTarget, target > cursor, target < minuteMark {
                    nextChange = target
                } else {
                    nextChange = minuteMark
                }
            } else if let target = content.nextTarget, target > cursor {
                nextChange = target
            } else {
                nextChange = nil
            }

            guard let next = nextChange else {
                // With static weekly rules, roll over natively at the next UTC+8
                // campus midnight and schedule a fresh timeline after it.
                if store.bool(BusWidgetKeys.hasPin),
                   let nextMidnight = BusWidgetFormatting.campusCalendar.nextDate(
                       after: cursor,
                       matching: DateComponents(hour: 0, minute: 0, second: 0),
                       matchingPolicy: .nextTime
                   ) {
                    if !store.string(BusWidgetKeys.weeklyScheduleJson).isEmpty {
                        entries.append(BusWidgetEntry(
                            date: nextMidnight,
                            content: BusWidgetStateEngine.computeContent(now: nextMidnight, store: store)
                        ))
                        return Timeline(entries: entries, policy: .after(nextMidnight))
                    }
                    // Legacy snapshot without weekly rules: flip to stale at midnight
                    // and avoid burning WidgetKit's daily reload budget while idle.
                    if let lastRefresh = store.date(BusWidgetKeys.lastRefreshEpochMs),
                       BusWidgetFormatting.campusCalendar.isDate(lastRefresh, inSameDayAs: cursor) {
                        entries.append(BusWidgetEntry(
                            date: nextMidnight,
                            content: BusWidgetStateEngine.computeContent(now: nextMidnight, store: store)
                        ))
                    }
                }
                // Missing/unreadable App Group storage (e.g. Before First Unlock after
                // reboot) must retry instead of locking on `.never`; only an explicit
                // `"false"` written on unpin should stop reloading.
                if store.string(BusWidgetKeys.hasPin).isEmpty {
                    return Timeline(entries: entries, policy: .after(now.addingTimeInterval(Self.idleBackoff)))
                }
                return Timeline(entries: entries, policy: .never)
            }
            if next >= horizonEnd || entries.count >= maxEntries {
                reloadAt = next
                break
            }
            cursor = next
        }

        let earliest = now.addingTimeInterval(minReload)
        let latest = now.addingTimeInterval(maxSleep)
        reloadAt = min(max(reloadAt, earliest), latest)
        return Timeline(entries: entries, policy: .after(reloadAt))
    }

    /// The next whole minute strictly after `date`.
    private static func nextMinuteBoundary(after date: Date) -> Date {
        let seconds = date.timeIntervalSince1970
        return Date(timeIntervalSince1970: (seconds / 60).rounded(.down) * 60 + 60)
    }
}

extension BusWidgetContent {
    /// Self-contained sample for the widget gallery and placeholder. It never
    /// reads the App Group (which is empty before the app first runs) and is
    /// the same card as Android's bus_widget_preview.
    static var samplePreview: BusWidgetContent {
        BusWidgetContent(
            routeId: "",
            routeName: BusWidgetStrings.previewRoute,
            badgeLabel: BusWidgetStrings.previewBadge.uppercased(),
            badgeTone: .secondary,
            updatedAtText: BusWidgetStrings.previewUpdated,
            refreshLabel: BusWidgetStrings.refreshDescription,
            body: .stops(
                caption: BusWidgetStrings.previewCaption.uppercased(),
                stopName: BusWidgetStrings.previewStop,
                headline: BusWidgetStrings.previewEta,
                shortETA: BusWidgetStrings.previewShortEta,
                rows: [
                    StopRow(name: BusWidgetStrings.previewRowLectureHall, time: "5:25 PM"),
                    StopRow(name: BusWidgetStrings.previewRowMainGate, time: "5:32 PM"),
                    StopRow(name: BusWidgetStrings.previewRowStudentCentre, time: "5:38 PM"),
                ],
                busRow: BusRow(label: BusWidgetStrings.previewBusLabel, time: "5:30 PM", isNextBus: true)
            ),
            nextTarget: nil
        )
    }
}
