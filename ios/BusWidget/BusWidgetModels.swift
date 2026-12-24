import Foundation

/// Matches the four badge color sets in bus_widget_colors.xml and the
/// `applyBadge` tones in BusWidgetProvider.kt. One shared recipe, only the
/// hue differs: next bus (primary), current bus (secondary), ended / no
/// service (muted), paused (alert).
enum BadgeTone: String {
    case primary, secondary, muted, alert
}

/// One quiet "stop name .... time" row. Mirrors `StopRowData`.
struct StopRow: Identifiable {
    let id = UUID()
    let name: String
    let time: String
}

/// The bus that follows the one on the card, shown as its own highlighted row:
/// gold for the Next Bus, neutral for the Following Bus. Mirrors `BusRowData`.
struct BusRow {
    let label: String
    let time: String
    let isNextBus: Bool
}

/// The widget's body, always exactly one of these three -- mirrors
/// bus_widget.xml's `empty_group` / `status_message` / `stops_section`
/// mutual exclusivity, decided the same way `bindContentState` decides it.
enum BusWidgetBody {
    /// No route pinned yet, or no usable snapshot (`widget_has_pin` == "false").
    case empty(title: String, body: String)

    /// A full-sentence status replaces the stop list entirely: no service
    /// today, paused for Friday prayers, service starts later, ended.
    case status(message: String)

    /// Every route: the next stop with a live countdown, then every stop
    /// after it and the next/following bus. The view decides how many of the
    /// rows and whether the bus chip fit (the iOS counterpart of Android's
    /// BusWidgetCapacity). All text is pre-rendered for the entry's own date,
    /// so a placeholder / gallery preview never depends on App Group data.
    ///
    /// `shortETA` is the countdown alone ("4 min" / "Now"), localized like
    /// `headline`; small surfaces (systemSmall, lock-screen widgets) show it
    /// instead of the full "10:45 AM · Arriving in 4 min" sentence.
    case stops(caption: String, stopName: String, headline: String, shortETA: String, rows: [StopRow], busRow: BusRow?)
}

/// Everything BusWidgetView needs to render one frame, plus everything
/// BusWidgetProvider (TimelineProvider) needs to schedule the next one.
struct BusWidgetContent {
    /// Pinned route id; appended to the tap URL like Android's `routeId` query.
    let routeId: String
    let routeName: String
    let badgeLabel: String
    let badgeTone: BadgeTone
    let updatedAtText: String
    let refreshLabel: String
    let body: BusWidgetBody

    /// The next Date at which this content could change and is worth
    /// re-rendering -- mirrors the epoch `bindStopsSection` returns up to
    /// `scheduleTickAlarm`. `nil` means "nothing scheduled".
    let nextTarget: Date?

    /// True while the card shows a live countdown (needs per-minute repaints),
    /// the counterpart of Android's `widget_service_active` / `setTicking`.
    var isLive: Bool {
        if case .stops = body { return true }
        return false
    }

    static func empty(title: String, body: String) -> BusWidgetContent {
        BusWidgetContent(
            routeId: "", routeName: "", badgeLabel: "", badgeTone: .primary,
            updatedAtText: "", refreshLabel: "",
            body: .empty(title: title, body: body), nextTarget: nil
        )
    }
}
