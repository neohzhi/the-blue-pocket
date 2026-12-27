import Foundation

/// Every key here must stay byte-for-byte identical to its counterpart in
/// lib/widget/bus_widget_service.dart (the `k...` constants) and
/// BusWidgetProvider.kt (the `KEY_...` constants) -- this is the shared
/// contract all three platforms read/write against. Nothing here is
/// iOS-specific; that's the point.
enum BusWidgetKeys {
    /// Same App Group id BusWidgetService.dart passes to
    /// `HomeWidget.setAppGroupId`. Both Runner and this extension must list
    /// it under Signing & Capabilities -> App Groups for `UserDefaults`
    /// reads here to see what Flutter writes.
    static let appGroupId = "group.com.thebluepocket.app"

    /// Matches HomeWidgetPlugin's iOS `kind` -- WidgetCenter identifies
    /// widget families by the string passed to `kind:` in the Widget
    /// struct (see BusWidget.swift), and BusWidgetService.dart's
    /// `_iOSWidgetName` compares `w.iOSKind` against this same string.
    static let widgetKind = "BusWidget"

    static let hasPin = "widget_has_pin"
    static let routeId = "widget_route_id"
    static let routeName = "widget_route_name"
    static let badgeLabel = "widget_badge_label"
    static let badgeTone = "widget_badge_tone"
    static let statusMessage = "widget_status_message"
    static let serviceActive = "widget_service_active"
    static let updatedAt = "widget_updated_at"
    static let emptyTitle = "widget_empty_title"
    static let emptyBody = "widget_empty_body"
    static let openLabel = "widget_open_label"
    static let refreshLabel = "widget_refresh_label"
    static let lastRefreshEpochMs = "widget_last_refresh_epoch_ms"
    static let writeInProgress = "widget_write_in_progress"

    // Every route is rendered the same way: today's departures plus the
    // ordered stop list. There is no loop/shuttle distinction.
    static let departuresRaw = "widget_departures_raw"
    static let weeklyScheduleJson = "widget_weekly_schedule_json"
    static let stopsRaw = "widget_stops_raw"
    static let nextBusBadgeLabel = "widget_next_bus_badge_label"
    static let currentBusBadgeLabel = "widget_current_bus_badge_label"
    static let followingBusLabel = "widget_following_bus_label"
    static let nextStopLabel = "widget_next_stop_label"
    static let departingFromLabel = "widget_departing_from_label"

    /// "{time} \u{00B7} Arriving in {duration}" for stops, "Departing" for the first stop.
    static let arriveEtaNowTemplate = "widget_arrive_eta_now_template"
    static let arriveEtaInTemplate = "widget_arrive_eta_in_template"
    static let departEtaNowTemplate = "widget_depart_eta_now_template"
    static let departEtaInTemplate = "widget_depart_eta_in_template"

    static let fridayBreakStartEpoch = "widget_friday_break_start_epoch_ms"
    static let fridayBreakEndEpoch = "widget_friday_break_end_epoch_ms"
    static let fridayBreakMessage = "widget_friday_break_message"
    static let noServiceMessage = "widget_no_service_message"
    static let serviceStartsMessage = "widget_service_starts_message"
    static let serviceEndedMessage = "widget_service_ended_message"
    static let serviceStartsTemplate = "widget_service_starts_template"
    static let serviceEndedTemplate = "widget_service_ended_template"
    static let badgePaused = "widget_badge_paused"
    static let badgeEnded = "widget_badge_ended"
    static let badgeNoService = "widget_badge_no_service"

    static let durationMinutesTemplate = "widget_duration_minutes_template"
    static let durationHoursTemplate = "widget_duration_hours_template"
    static let durationHoursMinutesTemplate = "widget_duration_hours_minutes_template"
    static let nowShort = "widget_now_short"
    static let staleSuffix = "widget_stale_suffix"

    /// Matches HomeWidgetLaunchIntent's Android scheme, and the same
    /// `thebluepocket://openTransit` / `thebluepocket://refreshWidget`
    /// URIs BusWidgetProvider.kt builds -- the host app's URL handling
    /// (AppDelegate/SceneDelegate `onOpenURL`) is the one thing that has
    /// to stay wired to these on both platforms.
    static let openTransitURL = "thebluepocket://openTransit"
    static let refreshWidgetURL = "thebluepocket://refreshWidget?homeWidget=1"

    /// Guard window matching Kotlin's WRITE_IN_PROGRESS_STALE_MS -- a
    /// stale left-over flag (e.g. the app was killed mid-write) is ignored
    /// after this long rather than freezing the widget forever.
    static let writeInProgressStaleSeconds: TimeInterval = 30
    // Staleness is now day-based (see BusWidgetStateEngine.computeContent),
    // matching BusWidgetProvider.kt's isSameLocalDay check.
}
