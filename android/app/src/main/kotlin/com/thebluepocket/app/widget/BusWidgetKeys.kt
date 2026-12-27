package com.thebluepocket.app.widget

/**
 * The widget's side of the snapshot Dart writes into the shared preferences
 * (`bus_widget_service.dart`). Every value is a string; the names must match
 * the Dart keys exactly.
 */
internal object BusWidgetKeys {
    const val LOG_TAG = "BusWidgetProvider"

    /** Unique WorkManager name registered by `BusWidgetService.schedulePeriodicRefresh()`. */
    const val PERIODIC_REFRESH_UNIQUE_NAME = "com.thebluepocket.app.widget_periodic_refresh"

    /** "true" while a route is pinned. */
    const val HAS_PIN = "widget_has_pin"
    const val ROUTE_ID = "widget_route_id"

    /** Stamped by Dart on every successful snapshot refresh. */
    const val LAST_REFRESH_EPOCH_MS = "widget_last_refresh_epoch_ms"

    /** Set by Dart around its multi-key snapshot write; see [BusWidgetRefresh.isWriteInProgress]. */
    const val WRITE_IN_PROGRESS = "widget_write_in_progress"

    /**
     * "true"/"false": whether the card needs per-minute repaints. Separate from [STATUS_MESSAGE],
     * which is display text and must not drive scheduling. Missing means active.
     */
    const val SERVICE_ACTIVE = "widget_service_active"
    const val STATUS_MESSAGE = "widget_status_message"

    /** Today's departures as comma-separated epoch ms, and the encoded stop list. Same for every route. */
    const val DEPARTURES_RAW = "widget_departures_raw"
    const val WEEKLY_SCHEDULE_JSON = "widget_weekly_schedule_json"
    const val STOPS_RAW = "widget_stops_raw"

    const val FRIDAY_BREAK_START_EPOCH_MS = "widget_friday_break_start_epoch_ms"
    const val FRIDAY_BREAK_END_EPOCH_MS = "widget_friday_break_end_epoch_ms"

    // Display text, already translated by Dart.
    const val BADGE_NO_SERVICE = "widget_badge_no_service"
    const val NEXT_BUS_BADGE_LABEL = "widget_next_bus_badge_label"
    const val CURRENT_BUS_BADGE_LABEL = "widget_current_bus_badge_label"
    const val FOLLOWING_BUS_LABEL = "widget_following_bus_label"
    const val NEXT_STOP_LABEL = "widget_next_stop_label"
    const val DEPARTING_FROM_LABEL = "widget_departing_from_label"
    const val FRIDAY_BREAK_MESSAGE = "widget_friday_break_message"
    const val NO_SERVICE_MESSAGE = "widget_no_service_message"
    const val SERVICE_STARTS_MESSAGE = "widget_service_starts_message"
    const val SERVICE_ENDED_MESSAGE = "widget_service_ended_message"
    const val SERVICE_STARTS_TEMPLATE = "widget_service_starts_template"
    const val SERVICE_ENDED_TEMPLATE = "widget_service_ended_template"
    const val NOW_SHORT = "widget_now_short"
    const val STALE_SUFFIX = "widget_stale_suffix"
}
