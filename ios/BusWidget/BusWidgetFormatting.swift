import Foundation

/// One stop on a route, decoded from `widget_stops_raw`.
/// Mirrors Kotlin's private `Stop` data class in BusWidgetProvider.kt.
struct RouteStop: Equatable {
    let offsetMinutes: Int
    let name: String
}

/// Native fallback strings, mirroring res/values, values-ms and values-zh
/// bus_widget_strings.xml. Used when Dart has not written a snapshot yet
/// (widget added straight from the gallery) or wrote an untranslated key.
/// Picked from the device language, exactly like Android resource lookup, and
/// kept in code so the extension needs no .strings resource wiring.
enum BusWidgetStrings {
    private enum Lang { case en, ms, zh }

    private static var lang: Lang {
        let code = Locale.preferredLanguages.first ?? "en"
        if code.hasPrefix("ms") { return .ms }
        if code.hasPrefix("zh") { return .zh }
        return .en
    }

    private static func pick(_ en: String, _ ms: String, _ zh: String) -> String {
        switch lang {
        case .en: return en
        case .ms: return ms
        case .zh: return zh
        }
    }

    static var title: String { pick("Bus Timetable", "Jadual Bas", "巴士时刻表") }

    static var description: String {
        pick(
            "See your pinned bus route's next stops and times at a glance. Based on the timetable, not live tracking.",
            "Lihat perhentian dan waktu seterusnya bagi laluan bas yang disematkan. Berdasarkan jadual, bukan penjejakan langsung.",
            "一目了然地查看您固定的巴士路线的后续站点和时间。基于时刻表，并非实时追踪。"
        )
    }

    static var staleSuffix: String { pick(" · May be outdated", " · Mungkin lapuk", " · 可能已过时") }
    static var noService: String { pick("No service", "Tiada servis", "无服务") }
    static var emptyTitle: String { pick("No route pinned", "Tiada laluan disematkan", "未固定路线") }

    static var emptyBody: String {
        pick(
            "Open The Blue Pocket and pin a bus route to see it here.",
            "Buka The Blue Pocket dan sematkan laluan bas untuk melihatnya di sini.",
            "打开 The Blue Pocket 并固定一条巴士路线，即可在此查看。"
        )
    }

    static var refreshDescription: String {
        pick("Refresh bus schedule", "Muat semula jadual bas", "刷新巴士时刻表")
    }
}

enum BusWidgetFormatting {
    /// A translation key that leaked through untranslated: lowercase
    /// snake_case, no spaces. Mirrors `RAW_KEY_REGEX` / `looksLikeRawKey`.
    private static let rawKeyRegex = try! NSRegularExpression(pattern: "^[a-z][a-z0-9]*(_[a-z0-9]+)+$")

    static func looksLikeRawKey(_ value: String) -> Bool {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return false }
        let range = NSRange(trimmed.startIndex..., in: trimmed)
        return rawKeyRegex.firstMatch(in: trimmed, options: [], range: range) != nil
    }

    /// `value` if it is displayable text, otherwise "" so callers can fall back.
    static func usableLabel(_ value: String) -> String {
        looksLikeRawKey(value) ? "" : value
    }

    /// Comma-separated epoch-millisecond list -> sorted `Date`s.
    /// Mirrors `parseDepartures(raw: String)`.
    static func parseDepartures(_ raw: String) -> [Date] {
        guard !raw.isEmpty else { return [] }
        return raw
            .split(separator: ",")
            .compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
            .map { Date(timeIntervalSince1970: $0 / 1000) }
            .sorted()
    }

    /// Decodes the control-character-delimited stop list Dart writes:
    /// records separated by U+001E, offset/name separated by U+001F.
    /// Mirrors `parseStops(raw: String)`.
    static func parseStops(_ raw: String) -> [RouteStop] {
        guard !raw.isEmpty else { return [] }
        return raw.split(separator: "\u{1E}").compactMap { record -> RouteStop? in
            let parts = record.split(separator: "\u{1F}", maxSplits: 1, omittingEmptySubsequences: false)
            guard parts.count == 2, let offset = Int(parts[0]) else { return nil }
            return RouteStop(offsetMinutes: offset, name: String(parts[1]))
        }
    }

    /// Fills `{key}`-style placeholders in a localized template supplied by
    /// Dart. Mirrors `fillTemplate(template:params:)`.
    static func fillTemplate(_ template: String, _ params: [String: String]) -> String {
        var result = template
        for (key, value) in params {
            result = result.replacingOccurrences(of: "{\(key)}", with: value)
        }
        return result
    }

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter
    }()

    /// Same 12-hour "h:mm AM/PM" format as Dart's `formatTimeOfDay12h`
    /// and Kotlin's `formatTime12h`.
    static func formatTime12h(_ date: Date) -> String {
        timeFormatter.string(from: date)
    }

    /// Epoch milliseconds as an integer, so countdown maths is exact (Kotlin
    /// works in integer ms; doing it in Double seconds can be off by one
    /// minute right on a minute boundary).
    static func epochMs(_ date: Date) -> Int64 {
        Int64((date.timeIntervalSince1970 * 1000).rounded())
    }

    /// Formats a duration in minutes using the localized templates Dart
    /// supplies (`widget_duration_*_template`). Mirrors `formatDuration`.
    static func formatDuration(minutes: Int, store: BusWidgetStore) -> String {
        if minutes < 60 {
            return fillTemplate(store.string(BusWidgetKeys.durationMinutesTemplate), ["min": "\(minutes)"])
        }
        let hours = minutes / 60
        let remainder = minutes % 60
        if remainder == 0 {
            return fillTemplate(store.string(BusWidgetKeys.durationHoursTemplate), ["hr": "\(hours)"])
        }
        return fillTemplate(
            store.string(BusWidgetKeys.durationHoursMinutesTemplate),
            ["hr": "\(hours)", "min": "\(remainder)"]
        )
    }

    /// Renders the countdown headline for a target time, e.g.
    /// "10:45 AM · Arriving in 4 min" / "10:45 AM · Departing now", as of
    /// `now`. Mirrors `bindCountdown` exactly (including the <=1 minute and
    /// already-due "now" branches); the provider supplies one timeline entry
    /// per minute so the text stays live.
    static func countdownText(
        target: Date,
        now: Date,
        inTemplate: String,
        nowTemplate: String,
        store: BusWidgetStore
    ) -> String {
        let diffMs = epochMs(target) - epochMs(now)
        let time = formatTime12h(target)
        let etaMinutes = Int((diffMs + 59_999) / 60_000)
        if diffMs <= 0 || (etaMinutes <= 1 && !nowTemplate.isEmpty) {
            return fillTemplate(nowTemplate, ["time": time])
        }
        let durationText = formatDuration(minutes: etaMinutes, store: store)
        return fillTemplate(inTemplate, ["time": time, "duration": durationText])
    }
}
