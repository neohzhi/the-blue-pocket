import SwiftUI
import WidgetKit

// MARK: - Background

/// The card background, drawn once and shared by every iOS version. Matches
/// bus_widget_background.xml: a diagonal gradient (Android angle 135 runs from
/// the bottom-right corner to the top-left, so the lighter blue sits top-left)
/// with a 1pt hairline border. `ContainerRelativeShape` follows the system's
/// own widget corner radius instead of guessing one.
struct BusWidgetBackground: View {
    var body: some View {
        ZStack {
            ContainerRelativeShape()
                .fill(LinearGradient(
                    colors: [BusWidgetColors.bgTop, BusWidgetColors.bgBottom],
                    startPoint: .bottomTrailing,
                    endPoint: .topLeading
                ))
            ContainerRelativeShape()
                .strokeBorder(BusWidgetColors.border, lineWidth: 1)
        }
    }
}

// MARK: - Root view

struct BusWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: BusWidgetEntry

    /// systemSmall is too narrow for the one-row header, so it stacks it.
    private var compact: Bool { family == .systemSmall }

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // Whole-widget tap, like Android's root click: opens the Transit
            // tab on the pinned route. Link views inside override it in their
            // own area (the refresh button); systemSmall supports only this.
            .widgetURL(openURL)
    }

    @ViewBuilder
    private var content: some View {
        if family.isAccessory {
            AccessoryView(content: entry.content)
        } else {
            switch entry.content.body {
            case .empty(let title, let bodyText):
                EmptyStateView(title: title, bodyText: bodyText)
            case .status, .stops:
                card
            }
        }
    }

    private var openURL: URL {
        let fallback = URL(string: "\(BusWidgetKeys.openTransitURL)?homeWidget=1")!
        guard var components = URLComponents(string: BusWidgetKeys.openTransitURL) else { return fallback }
        var items = [URLQueryItem(name: "homeWidget", value: "1")]
        let routeId = entry.content.routeId
        if !routeId.isEmpty {
            items.append(URLQueryItem(name: "routeId", value: routeId))
        }
        components.queryItems = items
        return components.url ?? fallback
    }

    // MARK: Capacity

    /// How many stop rows and whether the bus chip fit is decided by what the
    /// widget can actually hold: the iOS counterpart of Android's
    /// BusWidgetCapacity. Candidates run from most to least content, in the
    /// same priority Android uses (the first stop row, then the bus chip,
    /// then further rows); ViewThatFits shows the first one that fits the
    /// height. Row candidates are capped at 8, like Android.
    @ViewBuilder
    private var card: some View {
        switch entry.content.body {
        case .stops:
            ViewThatFits(in: .vertical) {
                plan(rows: 8, chip: true)
                plan(rows: 7, chip: true)
                plan(rows: 6, chip: true)
                plan(rows: 5, chip: true)
                plan(rows: 4, chip: true)
                plan(rows: 3, chip: true)
                plan(rows: 2, chip: true)
                plan(rows: 1, chip: true)
                plan(rows: 1, chip: false)
                plan(rows: 0, chip: false)
                plan(rows: 0, chip: false, compactStop: true)
                plan(rows: 0, chip: false, compactStop: true, showUpdatedAt: false)
                plan(rows: 0, chip: false, compactStop: true, showUpdatedAt: false, showCaption: false)
                plan(rows: 0, chip: false, compactStop: true, showUpdatedAt: false, showBadge: false, showCaption: false)
            }
        case .status:
            ViewThatFits(in: .vertical) {
                plan(rows: 0, chip: false)
                plan(rows: 0, chip: false, compactStop: true)
                plan(rows: 0, chip: false, compactStop: true, showUpdatedAt: false)
                plan(rows: 0, chip: false, compactStop: true, showUpdatedAt: false, showBadge: false)
            }
        case .empty:
            plan(rows: 0, chip: false)
        }
    }

    private func plan(
        rows: Int,
        chip: Bool,
        compactStop: Bool = false,
        showUpdatedAt: Bool = true,
        showBadge: Bool = true,
        showCaption: Bool = true
    ) -> some View {
        let data = entry.content
        return VStack(alignment: .leading, spacing: 0) {
            HeaderView(
                content: data,
                compact: compact,
                compactStop: compactStop,
                showUpdatedAt: showUpdatedAt,
                showBadge: showBadge
            )
            Spacer(minLength: 0)
            BodyView(
                content: data.body,
                maxRows: rows,
                showChip: chip,
                compactStop: compactStop,
                showCaption: showCaption
            )
            Spacer(minLength: 0)
        }
    }
}

// MARK: - Header

/// Icon chip, route name over the "Updated" stamp, status pill, refresh.
/// Mirrors the header row of bus_widget.xml.
private struct HeaderView: View {
    let content: BusWidgetContent
    let compact: Bool
    var compactStop: Bool = false
    var showUpdatedAt: Bool = true
    var showBadge: Bool = true

    var body: some View {
        if compact {
            VStack(alignment: .leading, spacing: compactStop ? 4 : 6) {
                HStack(spacing: 8) {
                    IconChip()
                    TitleBlock(
                        content: content,
                        compactStop: compactStop,
                        showUpdatedAt: showUpdatedAt
                    )
                }
                if showBadge {
                    StatusBadge(label: content.badgeLabel, tone: content.badgeTone)
                }
            }
        } else {
            HStack(spacing: 0) {
                IconChip()
                TitleBlock(
                    content: content,
                    compactStop: compactStop,
                    showUpdatedAt: showUpdatedAt
                )
                    .padding(.leading, 8)
                    .layoutPriority(0)
                if showBadge {
                    StatusBadge(label: content.badgeLabel, tone: content.badgeTone)
                        .padding(.leading, 6)
                        .layoutPriority(1)
                }
                RefreshButton(label: content.refreshLabel)
                    .padding(.leading, 2)
            }
        }
    }
}

private struct IconChip: View {
    var body: some View {
        Image(systemName: "bus.fill")
            .font(.system(size: 11))
            .foregroundStyle(BusWidgetColors.textPrimary)
            .frame(width: 22, height: 22)
            .background(Circle().fill(BusWidgetColors.iconChipBg))
            .accessibilityHidden(true)
    }
}

private struct TitleBlock: View {
    let content: BusWidgetContent
    var compactStop: Bool = false
    var showUpdatedAt: Bool = true
    @ScaledMetric(relativeTo: .caption) private var routeSize: CGFloat = 12
    @ScaledMetric(relativeTo: .caption2) private var updatedSize: CGFloat = 10

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(content.routeName)
                .font(.system(size: min(routeSize, 18), weight: .bold))
                .tracking(0.24)
                .foregroundStyle(BusWidgetColors.textSecondary)
                .lineLimit(compactStop ? 1 : 2)
                .minimumScaleFactor(0.8)
            if showUpdatedAt && !content.updatedAtText.isEmpty {
                Text(content.updatedAtText)
                    .font(.system(size: min(updatedSize, 14)))
                    .foregroundStyle(BusWidgetColors.textMuted)
                    .lineLimit(compactStop ? 1 : 2)
                    .minimumScaleFactor(0.8)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct StatusBadge: View {
    let label: String
    let tone: BadgeTone
    @ScaledMetric(relativeTo: .caption2) private var badgeSize: CGFloat = 10

    var body: some View {
        if !label.isEmpty {
            Text(label)
                .font(.system(size: min(badgeSize, 14), weight: .bold))
                .tracking(0.3)
                .foregroundStyle(BusWidgetColors.badgeFg(tone))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(BusWidgetColors.badgeBg(tone)))
                .overlay(Capsule().strokeBorder(BusWidgetColors.badgeStroke(tone), lineWidth: 1))
                .widgetAccentable()
                .frame(maxWidth: 112, alignment: .trailing)
        }
    }
}

/// Opens the app on `thebluepocket://refreshWidget`; Flutter re-pushes a fresh
/// snapshot. (Link is not available in systemSmall, so compact hides it.)
private struct RefreshButton: View {
    let label: String

    var body: some View {
        Link(destination: URL(string: BusWidgetKeys.refreshWidgetURL)!) {
            Image(systemName: "arrow.clockwise")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(BusWidgetColors.textPrimary)
                .frame(width: 30, height: 30)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(label)
    }
}

// MARK: - Body

/// Everything under the header. Mirrors `status_message` / `stops_section` in
/// bus_widget.xml; `maxRows` / `showChip` come from the capacity plan.
private struct BodyView: View {
    let content: BusWidgetBody
    let maxRows: Int
    let showChip: Bool
    var compactStop: Bool = false
    var showCaption: Bool = true
    @ScaledMetric(relativeTo: .caption) private var statusSize: CGFloat = 12

    var body: some View {
        switch content {
        case .empty:
            EmptyView()
        case .status(let message):
            Text(message)
                .font(.system(size: min(statusSize, 18)))
                .lineSpacing(3)
                .foregroundStyle(BusWidgetColors.textSecondary)
                .lineLimit(3)
                .minimumScaleFactor(0.8)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 8)
        case .stops(let caption, let stopName, let headline, let shortETA, let rows, let busRow):
            StopsSection(
                caption: caption, stopName: stopName, headline: headline, shortETA: shortETA,
                rows: Array(rows.prefix(maxRows)),
                busRow: showChip ? busRow : nil,
                compactStop: compactStop,
                showCaption: showCaption
            )
        }
    }
}

private struct StopsSection: View {
    @Environment(\.widgetFamily) private var family
    @ScaledMetric(relativeTo: .caption2) private var captionSize: CGFloat = 9.5
    @ScaledMetric(relativeTo: .caption) private var stopSize: CGFloat = 12
    @ScaledMetric(relativeTo: .title2) private var heroRegularSize: CGFloat = 21
    @ScaledMetric(relativeTo: .title) private var heroSmallSize: CGFloat = 28
    let caption: String
    let stopName: String
    let headline: String
    let shortETA: String
    let rows: [StopRow]
    let busRow: BusRow?
    var compactStop: Bool = false
    var showCaption: Bool = true

    /// systemSmall is ~130pt of text width: the full "10:45 AM · Arriving in
    /// 4 min" sentence cannot fit one line there (it used to be truncated
    /// right where the minutes are), so the hero is the countdown alone and
    /// VoiceOver still reads the whole sentence.
    private var heroText: String {
        family == .systemSmall && !shortETA.isEmpty ? shortETA : headline
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Next stop + live countdown.
            VStack(alignment: .leading, spacing: 3) {
                if family == .systemSmall {
                    VStack(alignment: .leading, spacing: 1) {
                        if showCaption && !caption.isEmpty {
                            Text(caption)
                                .font(.system(size: min(captionSize, 14), weight: .bold))
                                .tracking(0.57)
                                .foregroundStyle(BusWidgetColors.nextBusRowFg)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        Text(stopName)
                            .font(.system(size: min(stopSize, 18), weight: .bold))
                            .foregroundStyle(BusWidgetColors.textSecondary)
                            .lineLimit(compactStop ? 1 : 2)
                            .minimumScaleFactor(0.8)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        if showCaption && !caption.isEmpty {
                            Text(caption)
                                .font(.system(size: min(captionSize, 14), weight: .bold))
                                .tracking(0.57)
                                .foregroundStyle(BusWidgetColors.nextBusRowFg)
                                .lineLimit(1)
                                .fixedSize()
                        }
                        Text(stopName)
                            .font(.system(size: min(stopSize, 18), weight: .bold))
                            .foregroundStyle(BusWidgetColors.textSecondary)
                            .lineLimit(compactStop ? 1 : 2)
                            .minimumScaleFactor(0.8)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Text(heroText)
                    .font(.system(
                        size: family == .systemSmall
                            ? min(heroSmallSize, compactStop && !showCaption ? 28 : 36)
                            : min(heroRegularSize, 28),
                        weight: .bold
                    ))
                    .foregroundStyle(BusWidgetColors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(family == .systemSmall ? 0.55 : 0.65)
                    .fixedSize(horizontal: false, vertical: true)
                    .layoutPriority(1)
                    .widgetAccentable()
            }
            .padding(.top, compactStop && !showCaption ? 4 : 8)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "\(caption) \(stopName). \(headline)"))

            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                StopRowView(row: row)
                    .padding(.top, index == 0 ? 8 : 5)
            }

            if let busRow = busRow {
                BusRowView(row: busRow)
                    .padding(.top, 8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct StopRowView: View {
    let row: StopRow
    @ScaledMetric(relativeTo: .caption) private var rowSize: CGFloat = 11.5

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(row.name)
                .font(.system(size: min(rowSize, 16)))
                .foregroundStyle(BusWidgetColors.textMuted)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(row.time)
                .font(.system(size: min(rowSize, 16), weight: .bold))
                .foregroundStyle(BusWidgetColors.textMuted)
                .lineLimit(1)
                .fixedSize()
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
}

/// The highlighted "Next Bus" / "Following Bus" chip.
private struct BusRowView: View {
    let row: BusRow
    @ScaledMetric(relativeTo: .caption) private var labelSize: CGFloat = 11.5
    @ScaledMetric(relativeTo: .footnote) private var timeSize: CGFloat = 12.5

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "bus.fill")
                .font(.system(size: 12))
            Text(row.label.uppercased())
                .font(.system(size: min(labelSize, 16), weight: .bold))
                .tracking(0.46)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 6)
            Text(row.time)
                .font(.system(size: min(timeSize, 17), weight: .bold))
                .lineLimit(1)
                .fixedSize()
                .layoutPriority(1)
        }
        .foregroundStyle(BusWidgetColors.busRowFg(isNextBus: row.isNextBus))
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 8).fill(BusWidgetColors.busRowBg(isNextBus: row.isNextBus)))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(BusWidgetColors.busRowStroke(isNextBus: row.isNextBus), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Empty state

/// No route pinned: icon chip, short title, one line of guidance, centered
/// like bus_widget.xml's `empty_group`.
private struct EmptyStateView: View {
    let title: String
    let bodyText: String
    @ScaledMetric(relativeTo: .subheadline) private var titleSize: CGFloat = 13.5
    @ScaledMetric(relativeTo: .caption) private var bodySize: CGFloat = 11

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "bus.fill")
                .font(.system(size: 16))
                .foregroundStyle(BusWidgetColors.textPrimary.opacity(0.85))
                .frame(width: 34, height: 34)
                .background(Circle().fill(BusWidgetColors.iconChipBg))
                .accessibilityHidden(true)
            Text(title)
                .font(.system(size: min(titleSize, 18), weight: .bold))
                .foregroundStyle(BusWidgetColors.textPrimary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
            Text(bodyText)
                .font(.system(size: min(bodySize, 15)))
                .foregroundStyle(BusWidgetColors.textSecondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Lock-screen (accessory) widgets

extension WidgetFamily {
    /// Lock-screen / StandBy-style families: drawn by the system, no custom card.
    var isAccessory: Bool {
        switch self {
        case .accessoryCircular, .accessoryRectangular, .accessoryInline: return true
        default: return false
        }
    }
}

private extension BusWidgetContent {
    /// What the tiny surfaces say, from the same content the card uses:
    /// a title (stop name, status sentence or empty-state title), a detail
    /// line and one short value (the countdown, or the status badge).
    var glance: (title: String, detail: String, value: String, multiline: Bool) {
        switch body {
        case .empty(let title, let bodyText):
            return (title, bodyText, "", true)
        case .status(let message):
            return (message.isEmpty ? routeName : message, routeName, badgeLabel, true)
        case .stops(_, let stopName, let headline, let shortETA, _, _):
            return (stopName, headline, shortETA.isEmpty ? headline : shortETA, false)
        }
    }
}

/// The 2x1 / 3x1 counterpart on the Lock Screen. Semantic fonts on purpose:
/// the system tunes them to the accessory's rendering mode (and to Dynamic Type).
private struct AccessoryView: View {
    @Environment(\.widgetFamily) private var family
    let content: BusWidgetContent

    var body: some View {
        switch family {
        case .accessoryRectangular: rectangular
        case .accessoryInline: inline
        case .accessoryCircular: circular
        default: EmptyView()
        }
    }

    /// The route name may wrap to two lines when the accessory is tall enough
    /// for it alongside the title and detail; ViewThatFits falls back to the
    /// one-line route otherwise, so the stop name and countdown never get cut.
    private var rectangular: some View {
        ViewThatFits(in: .vertical) {
            rectangularContent(routeLines: 2)
            rectangularContent(routeLines: 1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func rectangularContent(routeLines: Int) -> some View {
        let g = content.glance
        return VStack(alignment: .leading, spacing: 1) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Image(systemName: "bus.fill")
                if !content.routeName.isEmpty {
                    Text(content.routeName)
                        .lineLimit(routeLines)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .font(.caption2.weight(.semibold))
            Text(g.title)
                .font(.headline)
                .lineLimit(g.multiline ? 2 : 1)
                .minimumScaleFactor(0.8)
                .widgetAccentable()
            if !g.detail.isEmpty && !g.multiline {
                Text(g.detail)
                    .font(.caption)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var inline: some View {
        let g = content.glance
        let text = g.value.isEmpty || g.multiline ? g.title : "\(g.value) · \(g.title)"
        return Label {
            Text(text)
        } icon: {
            Image(systemName: "bus.fill")
        }
    }

    private var circular: some View {
        let g = content.glance
        return ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Image(systemName: "bus.fill")
                    .font(.caption2)
                Text(g.value.isEmpty ? g.title : g.value)
                    .font(.system(.callout, design: .rounded).weight(.bold))
                    .minimumScaleFactor(0.5)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .widgetAccentable()
            }
            .padding(4)
        }
        .accessibilityElement(children: .combine)
    }
}

