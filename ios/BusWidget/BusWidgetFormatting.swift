import Foundation

/// One stop on a route, decoded from `widget_stops_raw`.
/// Mirrors Kotlin's private `Stop` data class in BusWidgetProvider.kt.
struct RouteStop: Equatable {
    let offsetMinutes: Int
    let name: String
}

/// Static weekly schedule serialized by Dart (`widget_weekly_schedule_json`)
/// so iOS can roll over natively at campus midnight without running Dart.
struct WeeklySchedule: Decodable {
    let days: [String: [Int]]
    let fridayBreak: Bool
    let fridayBreakStartMin: Int
    let fridayBreakEndMin: Int
}

/// Shared OS-language resolver for the BusWidgetExtension target. Walks the
/// full `Locale.preferredLanguages` list so a secondary supported language wins
/// over falling straight back to English.
enum WidgetLang {
    case en, ms, zh, zhHant, ta

    static var current: WidgetLang {
        for code in Locale.preferredLanguages {
            if code.hasPrefix("ms") { return .ms }
            if code.hasPrefix("ta") { return .ta }
            if code.hasPrefix("zh") {
                // Traditional Chinese: explicit script, or the regions that use it.
                let traditional = ["zh-Hant", "zh-TW", "zh-HK", "zh-MO"].contains { code.hasPrefix($0) }
                return traditional ? .zhHant : .zh
            }
            if code.hasPrefix("en") { return .en }
        }
        return .en
    }

    func pick(_ en: String, _ ms: String, _ zh: String, _ zhHant: String, _ ta: String) -> String {
        switch self {
        case .en: return en
        case .ms: return ms
        case .zh: return zh
        case .zhHant: return zhHant
        case .ta: return ta
        }
    }
}

/// Native fallback and gallery strings, mirroring res/values, values-ms,
/// values-zh, values-b+zh+Hant and values-ta bus_widget_strings.xml.
///
/// Language policy: live and empty widget copy follows the in-app language
/// published by Dart. These strings are used only for widget gallery metadata/
/// previews and when Dart has not written a snapshot yet (or wrote a raw key),
/// following the OS/per-app system language.
enum BusWidgetStrings {
    private static func pick(_ en: String, _ ms: String, _ zh: String, _ zhHant: String, _ ta: String) -> String {
        WidgetLang.current.pick(en, ms, zh, zhHant, ta)
    }

    static var title: String { pick("Bus Timetable", "Jadual Bas", "巴士时刻表", "巴士時刻表", "பேருந்து அட்டவணை") }

    static var description: String {
        pick(
            "See your pinned bus route's next stops and times at a glance. Based on the timetable, not live tracking.",
            "Lihat perhentian dan waktu seterusnya bagi laluan bas yang disematkan. Berdasarkan jadual, bukan penjejakan langsung.",
            "一目了然地查看您固定的巴士路线的后续站点和时间。基于时刻表，并非实时追踪。",
            "一目了然地查看您已固定巴士路線的後續站點與時間。依據時刻表，並非即時追蹤。",
            "உங்கள் இணைக்கப்பட்ட பேருந்து வழித்தடத்தின் அடுத்த நிறுத்தங்களையும் நேரங்களையும் ஒரே பார்வையில் காணலாம். அட்டவணையின் அடிப்படையிலானது; நேரடிக் கண்காணிப்பு அல்ல."
        )
    }

    static var staleSuffix: String {
        pick(" · May be outdated", " · Mungkin lapuk", " · 可能已过时", " · 可能已過時", " · காலாவதியாக இருக்கலாம்")
    }

    static var badgePaused: String { pick("Paused", "Dijeda", "暂停服务", "暫停服務", "இடைநிறுத்தம்") }
    static var badgeEnded: String { pick("Ended", "Tamat", "已结束", "已結束", "முடிந்தது") }
    static var noService: String { pick("No service", "Tiada servis", "无服务", "無服務", "சேவை இல்லை") }

    /// The countdown when the stop is due now; the compact layouts' stand-in for "Arriving now".
    static var nowShort: String { pick("Now", "Sekarang", "现在", "現在", "இப்போது") }

    static var emptyTitle: String {
        pick("No route pinned", "Tiada laluan disematkan", "未固定路线", "未固定路線", "எந்த வழித்தடமும் இணைக்கப்படவில்லை")
    }

    static var emptyBody: String {
        pick(
            "Open The Blue Pocket and pin a bus route to see it here.",
            "Buka The Blue Pocket dan sematkan laluan bas untuk melihatnya di sini.",
            "打开 The Blue Pocket 并固定一条巴士路线，即可在此查看。",
            "開啟 The Blue Pocket 並固定一條巴士路線，即可在此查看。",
            "The Blue Pocket-ஐத் திறந்து, ஒரு பேருந்து வழித்தடத்தை இணைத்தால் அது இங்கே தெரியும்."
        )
    }

    static var refreshDescription: String {
        pick("Refresh bus schedule", "Muat semula jadual bas", "刷新巴士时刻表", "重新整理巴士時刻表", "பேருந்து அட்டவணையைப் புதுப்பி")
    }

    // Widget gallery preview samples (mirroring res/values*/bus_widget_strings.xml).
    static var previewRoute: String { pick("Route B", "Laluan B", "B 路线", "B 路線", "வழித்தடம் B") }
    static var previewBadge: String { pick("Current Bus", "Bas Sekarang", "当前班车", "目前班車", "தற்போதைய பேருந்து") }
    static var previewCaption: String { pick("Next Stop", "Perhentian Seterusnya", "下一站", "下一站", "அடுத்த நிறுத்தம்") }
    static var previewStop: String { "PTSFP Library" }
    static var previewEta: String {
        pick(
            "5:20 PM · Arriving in 4 min",
            "5:20 PM · Tiba dalam 4 min",
            "5:20 PM · 4 分钟后到站",
            "5:20 PM · 4 分鐘後到站",
            "5:20 PM · 4 நிமிடத்தில் வருகிறது"
        )
    }
    static var previewShortEta: String { pick("4 min", "4 min", "4 分钟", "4 分鐘", "4 நிமி") }
    static var previewRowLectureHall: String {
        pick("Lecture Hall (DK)", "Dewan Kuliah (DK)", "讲堂 (DK)", "講堂 (DK)", "விரிவுரை மண்டபம் (DK)")
    }
    static var previewRowMainGate: String { pick("Main Gate", "Pintu Utama", "主校门", "主校門", "முதன்மை வாயில்") }
    static var previewRowStudentCentre: String {
        pick("Student Centre", "Pusat Pelajar", "学生活动中心", "學生活動中心", "மாணவர் மையம்")
    }
    static var previewBusLabel: String { pick("Next Bus", "Bas Seterusnya", "下一班车", "下一班車", "அடுத்த பேருந்து") }
    static var previewUpdated: String {
        pick("Updated 5:16 PM", "Dikemas kini 5:16 PM", "更新于 5:16 PM", "更新於 5:16 PM", "புதுப்பிக்கப்பட்டது: 5:16 PM")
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

    static func parseWeeklySchedule(_ raw: String) -> WeeklySchedule? {
        guard !raw.isEmpty, let data = raw.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(WeeklySchedule.self, from: data)
    }

    static func campusDayStart(for date: Date) -> Date {
        campusCalendar.startOfDay(for: date)
    }

    /// ISO weekday (1 = Monday ... 7 = Sunday) in campus UTC+8 time.
    static func isoWeekday(for date: Date) -> Int {
        let wd = campusCalendar.component(.weekday, from: date)
        return wd == 1 ? 7 : wd - 1
    }

    /// Fixed UTC+8 matching Dart's `kCampusUtcOffset` (Malaysia has no DST).
    static let campusTimeZone = TimeZone(secondsFromGMT: 8 * 3600)!

    static let campusCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = campusTimeZone
        return calendar
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = campusTimeZone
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

    /// The countdown alone ("4 min", "1 hr 5 min" or "Now"), using the same
    /// due-now rule as `countdownText`. Falls back to nothing when Dart has
    /// not written the duration templates yet (callers then show the headline).
    static func shortCountdownText(target: Date, now: Date, nowTemplate: String, store: BusWidgetStore) -> String {
        let diffMs = epochMs(target) - epochMs(now)
        let etaMinutes = Int((diffMs + 59_999) / 60_000)
        if diffMs <= 0 || (etaMinutes <= 1 && !nowTemplate.isEmpty) {
            let stored = store.string(BusWidgetKeys.nowShort)
            return (stored.isEmpty || looksLikeRawKey(stored)) ? BusWidgetStrings.nowShort : stored
        }
        return formatDuration(minutes: etaMinutes, store: store)
    }
}
