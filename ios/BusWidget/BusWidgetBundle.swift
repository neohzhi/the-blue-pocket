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
// A tap on a `Link` / `widgetURL` routes through `thebluepocket://openPortal?id=<id>&homeWidget=1`
// so the host app opens the portal in its in-app `SFSafariViewController` (never raw Safari).
// The URLs and their order mirror `kAcademicLinks` in lib/features/hub/hub_links.dart. Keep the two in sync.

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
        // Prevent StandBy / iPad Lock Screen background removal on iOS 17+;
        // a no-op on iOS 16 (verified on macos-latest via ios-verify.yml).
        .containerBackgroundRemovable(false)
    }
}

struct PortalQuickLink: Identifiable {
    let id: String
    let symbol: String
    let url: URL
    let title: String

    var launchURL: URL {
        let fallback = URL(string: "thebluepocket://openPortal?homeWidget=1")!
        guard var components = URLComponents(string: "thebluepocket://openPortal") else { return fallback }
        components.queryItems = [
            URLQueryItem(name: "id", value: id),
            URLQueryItem(name: "homeWidget", value: "1"),
        ]
        return components.url ?? fallback
    }
}

enum PortalLinksStrings {
    private enum Lang { case en, ms, zh, zhHant, ta }

    /// Same detection as `BusWidgetStrings.lang` (BusWidgetFormatting.swift): keep the two in sync.
    private static var lang: Lang {
        let code = Locale.preferredLanguages.first ?? "en"
        if code.hasPrefix("ms") { return .ms }
        if code.hasPrefix("ta") { return .ta }
        if code.hasPrefix("zh") {
            // Traditional Chinese: explicit script, or the regions that use it.
            let traditional = ["zh-Hant", "zh-TW", "zh-HK", "zh-MO"].contains { code.hasPrefix($0) }
            return traditional ? .zhHant : .zh
        }
        return .en
    }

    private static func pick(_ en: String, _ ms: String, _ zh: String, _ zhHant: String, _ ta: String) -> String {
        switch lang {
        case .en: return en
        case .ms: return ms
        case .zh: return zh
        case .zhHant: return zhHant
        case .ta: return ta
        }
    }

    static var title: String { pick("Quick Links", "Pautan Pantas", "快捷链接", "快速連結", "விரைவு இணைப்புகள்") }

    static var description: String {
        pick(
            "Open URLearn, OSI and other UniMAP portals straight from your Home Screen.",
            "Buka URLearn, OSI dan portal UniMAP lain terus dari Skrin Utama anda.",
            "直接从主屏幕打开 URLearn、OSI 等 UniMAP 入口。",
            "直接從主畫面開啟 URLearn、OSI 等 UniMAP 入口網站。",
            "URLearn, OSI மற்றும் பிற UniMAP போர்ட்டல்களை முகப்புத் திரையிலிருந்தே நேரடியாகத் திறக்கலாம்."
        )
    }

    /// Portals in the same order as the app's Student Hub (Android shortcuts use the
    /// first four). Titles match the app's own translations.
    static var links: [PortalQuickLink] {
        let rows: [(String, String, String, String, String, String, String, String)] = [
            ("urlearn", "laptopcomputer", "https://urlearn.unimap.edu.my/",
             "URLearn", "URLearn", "URLearn", "URLearn", "URLearn"),
            ("osi", "person.text.rectangle", "https://osi.unimap.edu.my/OSI_V2/login.jsp",
             "OSI Portal", "Portal OSI", "OSI 入口", "OSI 入口網站", "OSI போர்ட்டல்"),
            ("course_reg", "checklist", "https://courseregdeg.unimap.edu.my/SPODEG/",
             "Course Registration", "Pendaftaran Kursus", "选课注册", "選課註冊", "பாடப் பதிவு"),
            ("course_prereg", "square.and.pencil", "https://coursepreregdeg.unimap.edu.my/SPOPREDEG/SPO_login.jsp",
             "Course Pre-Registration", "Pra-Pendaftaran Kursus", "预选课注册", "預選課註冊", "பாட முன்பதிவு"),
            ("website", "globe", "https://www.unimap.edu.my/index.php/en/",
             "Official Website", "Laman Web Rasmi", "官方网站", "官方網站", "அதிகாரப்பூர்வ இணையதளம்"),
            ("calendar", "calendar", "https://www.unimap.edu.my/index.php/en/campus-life/reference/academic-calendar",
             "Academic Calendar", "Kalendar Akademik", "校历", "校歷", "கல்வி நாட்காட்டி"),
            ("complaint", "exclamationmark.bubble", "https://www.unimap.edu.my/index.php/en/customer-complaints-feedback-system",
             "Complaints", "Aduan", "投诉与反馈", "投訴與意見回饋", "புகார்கள்"),
            ("library", "books.vertical", "https://localcat.unimap.edu.my/",
             "Library Catalog", "Katalog Perpustakaan", "图书检索系统", "圖書檢索系統", "நூலகப் பட்டியல்"),
            ("eaduan", "wrench.and.screwdriver", "https://homes.unimap.edu.my/HOMES_V1/logoutAduan.jsp",
             "e-Aduan (Hostel)", "e-Aduan (Kolej Kediaman)", "e-Aduan（宿舍报修）", "e-Aduan（宿舍報修）", "e-Aduan (விடுதி)"),
            ("urpay", "creditcard", "https://urpay.unimap.edu.my/fpx/auth-login",
             "URPay", "URPay", "URPay", "URPay", "URPay"),
        ]

        let published = publishedTitles
        let all: [PortalQuickLink] = rows.compactMap { row in
            guard let url = URL(string: row.2) else { return nil }
            return PortalQuickLink(
                id: row.0,
                symbol: row.1,
                url: url,
                title: published[row.0] ?? pick(row.3, row.4, row.5, row.6, row.7)
            )
        }

        // The app publishes the user's Student Hub choice (visible portals, in their
        // order) to the App Group. Nothing published, or nothing readable: default list.
        let defaultList = all.filter { !defaultHiddenIds.contains($0.id) }
        guard
            let json = defaults?.string(forKey: layoutKey),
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

    /// Must equal `_titlesKey` in quick_links_widget_service.dart: the portal titles in the
    /// language chosen inside the app (a JSON object of id to title).
    static let titlesKey = "portal_links_titles"

    /// Must equal `_nameKey` in quick_links_widget_service.dart: the caption in that language.
    static let nameKey = "portal_links_name"

    private static var defaults: UserDefaults? {
        UserDefaults(suiteName: BusWidgetKeys.appGroupId)
    }

    /// Titles the app published in its own language. Empty until the app has run, and for any
    /// portal it did not list, so every tile still has the phone-language title below as a fallback.
    private static var publishedTitles: [String: String] {
        guard
            let json = defaults?.string(forKey: titlesKey),
            let data = json.data(using: .utf8),
            let map = try? JSONDecoder().decode([String: String].self, from: data)
        else { return [:] }
        return map.filter { !$0.value.isEmpty }
    }

    /// The small widget's caption: the app's language when published, else the phone's.
    /// (The gallery name and description above are read by the system and follow the phone.)
    static var caption: String {
        if let name = defaults?.string(forKey: nameKey), !name.isEmpty { return name }
        return title
    }

    /// Portals the Student Hub hides until the user switches them on. Must equal the
    /// links with `defaultHidden: true` in hub_links.dart (hub_links_test checks).
    private static let defaultHiddenIds: Set<String> = ["eaduan", "urpay"]
}

struct PortalLinksView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Icon chips grow with the user's text size, capped so tiles never overflow.
    @ScaledMetric(relativeTo: .footnote) private var chipSize: CGFloat = 28
    @ScaledMetric(relativeTo: .headline) private var heroChipSize: CGFloat = 40

    private var effectiveChipSize: CGFloat { min(chipSize, 36) }
    private var effectiveHeroChipSize: CGFloat { min(heroChipSize, 52) }

    private var links: [PortalQuickLink] { PortalLinksStrings.links }

    /// At the accessibility text sizes a widget can't fit as many tiles, and two
    /// columns would squeeze titles into unreadable slivers: show fewer, one per row.
    private var isAccessibilitySize: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        switch family {
        case .systemSmall:
            smallBody
        case .systemMedium:
            if isAccessibilitySize {
                ViewThatFits(in: .vertical) {
                    grid(Array(links.prefix(2)))
                    grid(Array(links.prefix(1)))
                    grid(Array(links.prefix(1)), compact: true)
                }
                .frame(maxHeight: .infinity, alignment: .center)
            } else {
                ViewThatFits(in: .vertical) {
                    grid(Array(links.prefix(4)))
                    grid(Array(links.prefix(4)), compact: true)
                    grid(Array(links.prefix(2)))
                }
                .frame(maxHeight: .infinity, alignment: .center)
            }
        default:
            if isAccessibilitySize {
                ViewThatFits(in: .vertical) {
                    grid(Array(links.prefix(4)))
                    grid(Array(links.prefix(3)))
                    grid(Array(links.prefix(2)))
                    grid(Array(links.prefix(1)))
                }
                .frame(maxHeight: .infinity, alignment: .center)
            } else {
                ViewThatFits(in: .vertical) {
                    grid(Array(links.prefix(8)))
                    grid(Array(links.prefix(6)))
                    grid(Array(links.prefix(4)))
                }
                .frame(maxHeight: .infinity, alignment: .center)
            }
        }
    }

    /// Small widgets can't hold several tap targets (`Link` isn't supported there), so
    /// the whole tile opens the most-used portal.
    @ViewBuilder
    private var smallBody: some View {
        if let first = links.first {
            VStack(alignment: .leading, spacing: 8) {
                iconChip(first.symbol, size: effectiveHeroChipSize)
                Spacer(minLength: 0)
                Text(first.title)
                    .font(.headline)
                    .foregroundColor(BusWidgetColors.textPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                Text(PortalLinksStrings.caption)
                    .font(.caption)
                    .foregroundColor(BusWidgetColors.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .widgetURL(first.launchURL)
        }
    }

    private func grid(_ items: [PortalQuickLink], compact: Bool = false) -> some View {
        let count = isAccessibilitySize ? 1 : 2
        let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: count)
        return LazyVGrid(columns: columns, spacing: 8) {
            ForEach(items) { item in
                Link(destination: item.launchURL) {
                    tile(item, compact: compact)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func tile(_ item: PortalQuickLink, compact: Bool = false) -> some View {
        HStack(spacing: 8) {
            iconChip(item.symbol, size: effectiveChipSize)
            Text(item.title)
                .font(.footnote.weight(.semibold))
                .foregroundColor(BusWidgetColors.textPrimary)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, compact ? 5 : 8)
        .frame(maxWidth: .infinity, minHeight: compact ? 36 : 44, alignment: .leading)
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
                .widgetAccentable()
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
