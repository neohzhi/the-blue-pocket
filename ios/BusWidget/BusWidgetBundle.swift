import WidgetKit
import SwiftUI

@main
struct BusWidgetBundle: WidgetBundle {
    var body: some Widget {
        BusWidget()
        PortalLinksWidget()
    }
}

// MARK: - Quick Links widget
//
// Lives in this file on purpose: new files need hand-edited Xcode project entries,
// this one rides on a file the extension target already compiles. If you prefer a
// file of its own, drag these types into a new `PortalLinksWidget.swift` in Xcode
// (target membership: BusWidgetExtension only).
//
// A tap on a `Link` / `widgetURL` with an https URL is opened by iOS itself (Safari),
// so the main app is never launched. The URLs and their order mirror `kAcademicLinks`
// in lib/features/hub/hub_links.dart. Keep the two in sync.

struct PortalLinksEntry: TimelineEntry {
    let date: Date
}

/// Nothing here ever changes, so one entry and no scheduled reloads: the widget costs
/// no battery and no background time.
struct PortalLinksProvider: TimelineProvider {
    func placeholder(in context: Context) -> PortalLinksEntry {
        PortalLinksEntry(date: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (PortalLinksEntry) -> Void) {
        completion(PortalLinksEntry(date: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PortalLinksEntry>) -> Void) {
        completion(Timeline(entries: [PortalLinksEntry(date: Date())], policy: .never))
    }
}

struct PortalLinksWidget: Widget {
    /// Must equal `QuickLinksWidgetService.iOSKind` in Dart (it is how the app notices
    /// the widget has been added).
    let kind: String = "PortalLinksWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PortalLinksProvider()) { _ in
            PortalLinksView()
                .portalLinksBackground()
        }
        .configurationDisplayName(PortalLinksStrings.title)
        .description(PortalLinksStrings.description)
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct PortalQuickLink: Identifiable {
    let id: String
    let symbol: String
    let url: URL
    let title: String
}

enum PortalLinksStrings {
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

    static var title: String { pick("Quick Links", "Pautan Pantas", "快捷链接") }

    static var description: String {
        pick(
            "Open URLearn, OSI and other UniMAP portals straight from your Home Screen.",
            "Buka URLearn, OSI dan portal UniMAP lain terus dari Skrin Utama anda.",
            "直接从主屏幕打开 URLearn、OSI 等 UniMAP 入口。"
        )
    }

    /// Portals in the same order as the app's Student Hub (Android shortcuts use the
    /// first four). Titles match the app's own translations.
    static var links: [PortalQuickLink] {
        let rows: [(String, String, String, String, String, String)] = [
            ("urlearn", "laptopcomputer", "https://urlearn.unimap.edu.my/",
             "URLearn", "URLearn", "URLearn"),
            ("osi", "person.text.rectangle", "https://osi.unimap.edu.my/OSI_V2/login.jsp",
             "OSI Portal", "Portal OSI", "OSI 入口"),
            ("course_reg", "checklist", "https://courseregdeg.unimap.edu.my/SPODEG/",
             "Course Registration", "Pendaftaran Kursus", "选课注册"),
            ("course_prereg", "square.and.pencil", "https://coursepreregdeg.unimap.edu.my/SPOPREDEG/SPO_login.jsp",
             "Course Pre-Registration", "Pra-Pendaftaran Kursus", "预选课注册"),
            ("website", "globe", "https://www.unimap.edu.my/index.php/en/",
             "Official Website", "Laman Web Rasmi", "官方网站"),
            ("calendar", "calendar", "https://www.unimap.edu.my/index.php/en/campus-life/reference/academic-calendar",
             "Academic Calendar", "Kalendar Akademik", "校历"),
            ("complaint", "exclamationmark.bubble", "https://www.unimap.edu.my/index.php/en/customer-complaints-feedback-system",
             "Complaints", "Aduan", "投诉与反馈"),
            ("library", "books.vertical", "https://localcat.unimap.edu.my/",
             "Library Catalog", "Katalog Perpustakaan", "图书检索系统"),
            ("eaduan", "wrench.and.screwdriver", "https://homes.unimap.edu.my/HOMES_V1/logoutAduan.jsp",
             "e-Aduan (Hostel)", "e-Aduan (Kolej Kediaman)", "e-Aduan（宿舍报修）"),
            ("urpay", "creditcard", "https://urpay.unimap.edu.my/fpx/auth-login",
             "URPay", "URPay", "URPay"),
        ]

        let all: [PortalQuickLink] = rows.compactMap { row in
            guard let url = URL(string: row.2) else { return nil }
            return PortalQuickLink(
                id: row.0,
                symbol: row.1,
                url: url,
                title: pick(row.3, row.4, row.5)
            )
        }

        // The app publishes the user's Student Hub choice (visible portals, in their
        // order) to the App Group. Nothing published, or nothing readable: default list.
        let defaultList = all.filter { !defaultHiddenIds.contains($0.id) }
        guard
            let json = UserDefaults(suiteName: BusWidgetKeys.appGroupId)?.string(forKey: layoutKey),
            let data = json.data(using: .utf8),
            let ids = try? JSONDecoder().decode([String].self, from: data),
            !ids.isEmpty
        else { return defaultList }

        let byId = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let chosen = ids.compactMap { byId[$0] }
        return chosen.isEmpty ? defaultList : chosen
    }

    /// Must equal `_layoutKey` in quick_links_widget_service.dart.
    private static let layoutKey = "portal_links_layout"

    /// Portals the Student Hub hides until the user switches them on. Must equal the
    /// links with `defaultHidden: true` in hub_links.dart (hub_links_test checks).
    private static let defaultHiddenIds: Set<String> = ["eaduan", "urpay"]
}

struct PortalLinksView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Icon chips grow with the user's text size.
    @ScaledMetric(relativeTo: .footnote) private var chipSize: CGFloat = 28
    @ScaledMetric(relativeTo: .headline) private var heroChipSize: CGFloat = 40

    private var links: [PortalQuickLink] { PortalLinksStrings.links }

    /// At the accessibility text sizes a widget can't fit as many tiles, and two
    /// columns would squeeze titles into unreadable slivers: show fewer, one per row.
    private var isAccessibilitySize: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        switch family {
        case .systemSmall:
            smallBody
        case .systemMedium:
            grid(Array(links.prefix(isAccessibilitySize ? 2 : 4)))
        default:
            grid(Array(links.prefix(isAccessibilitySize ? 4 : 8)))
        }
    }

    /// Small widgets can't hold several tap targets (`Link` isn't supported there), so
    /// the whole tile opens the most-used portal.
    @ViewBuilder
    private var smallBody: some View {
        if let first = links.first {
            VStack(alignment: .leading, spacing: 8) {
                iconChip(first.symbol, size: heroChipSize)
                Spacer(minLength: 0)
                Text(first.title)
                    .font(.headline)
                    .foregroundColor(BusWidgetColors.textPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                Text(PortalLinksStrings.title)
                    .font(.caption)
                    .foregroundColor(BusWidgetColors.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .widgetURL(first.url)
        }
    }

    private func grid(_ items: [PortalQuickLink]) -> some View {
        let count = isAccessibilitySize ? 1 : 2
        let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: count)
        return LazyVGrid(columns: columns, spacing: 8) {
            ForEach(items) { item in
                Link(destination: item.url) {
                    tile(item)
                }
            }
        }
        .frame(maxHeight: .infinity, alignment: .center)
    }

    private func tile(_ item: PortalQuickLink) -> some View {
        HStack(spacing: 8) {
            iconChip(item.symbol, size: chipSize)
            Text(item.title)
                .font(.footnote.weight(.semibold))
                .foregroundColor(BusWidgetColors.textPrimary)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(BusWidgetColors.badgeMutedBg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(BusWidgetColors.badgeMutedStroke, lineWidth: 1)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(.isLink)
    }

    private func iconChip(_ symbol: String, size: CGFloat) -> some View {
        ZStack {
            Circle().fill(BusWidgetColors.iconChipBg)
            Image(systemName: symbol)
                .font(.system(size: size * 0.46, weight: .semibold))
                .foregroundColor(BusWidgetColors.nextBusRowFg)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

private extension View {
    /// Same card as the bus widget: `containerBackground` on iOS 17+ for a true
    /// edge-to-edge fill, a hand-padded background before that.
    @ViewBuilder
    func portalLinksBackground() -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            self.containerBackground(for: .widget) { BusWidgetBackground() }
        } else {
            self
                .padding(14)
                .background(BusWidgetBackground())
        }
    }
}
