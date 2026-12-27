import Foundation

/// Thin typed wrapper over the App Group `UserDefaults` suite that
/// `home_widget` writes into from Flutter (`HomeWidget.saveWidgetData`).
/// Every string key stored here comes from BusWidgetKeys -- the same
/// contract BusWidgetProvider.kt reads on Android.
struct BusWidgetStore {
    private let defaults: UserDefaults?

    init(appGroupId: String = BusWidgetKeys.appGroupId) {
        self.defaults = UserDefaults(suiteName: appGroupId)
    }

    /// Matches Kotlin's `fun s(key: String) = data.getString(key, "") ?: ""`.
    func string(_ key: String) -> String {
        defaults?.string(forKey: key) ?? ""
    }

    func double(_ key: String) -> Double? {
        let raw = string(key)
        return raw.isEmpty ? nil : Double(raw)
    }

    func date(_ key: String) -> Date? {
        guard let ms = double(key) else { return nil }
        return Date(timeIntervalSince1970: ms / 1000)
    }

    func bool(_ key: String, default defaultValue: Bool = false) -> Bool {
        let raw = string(key)
        if raw.isEmpty { return defaultValue }
        return raw == "true"
    }

    /// Mirrors Kotlin's torn-read guard: Dart sets `widget_write_in_progress`
    /// around its multi-key snapshot write. A flag older than
    /// `writeInProgressStaleSeconds` is ignored (app killed mid-write).
    func isWriteInProgress(now: Date) -> Bool {
        guard let started = date(BusWidgetKeys.writeInProgress) else { return false }
        let elapsed = now.timeIntervalSince(started)
        return elapsed >= 0 && elapsed < BusWidgetKeys.writeInProgressStaleSeconds
    }
}
