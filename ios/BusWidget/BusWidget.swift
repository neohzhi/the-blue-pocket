import WidgetKit
import SwiftUI

/// `kind` must equal `BusWidgetKeys.widgetKind` ("BusWidget") -- it's how
/// `WidgetCenter` identifies this widget from the host app (e.g.
/// `WidgetCenter.shared.reloadTimelines(ofKind: "BusWidget")`), and it's
/// what BusWidgetService.dart's `hasPlacedWidget()` compares
/// `HomeWidget.getInstalledWidgets()`'s `w.iOSKind` against.
struct BusWidget: Widget {
    let kind: String = BusWidgetKeys.widgetKind

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BusWidgetProvider()) { entry in
            BusWidgetView(entry: entry)
                .widgetBackground()
        }
        // Localized from the device language like Android's bus_widget_title /
        // bus_widget_description (en, ms, zh).
        .configurationDisplayName(BusWidgetStrings.title)
        .description(BusWidgetStrings.description)
        // Android lets the widget be resized from 2x1 up to a full screen:
        // small / medium / large cover its tile, strip and full layouts, and
        // the lock-screen families are the iOS counterpart of its 2x1 and 3x1
        // cells (countdown + stop name at a glance).
        // .systemExtraLarge (iPad only) is deliberately NOT offered: the card
        // already lists every stop at large, so a bigger canvas adds nothing.
        .supportedFamilies([
            .systemSmall, .systemMedium, .systemLarge,
            .accessoryRectangular, .accessoryInline, .accessoryCircular,
        ])
        // Prevent StandBy / iPad Lock Screen background removal on iOS 17+;
        // a no-op on iOS 16 (verified on macos-latest via ios-verify.yml).
        .containerBackgroundRemovable(false)
    }
}

private extension View {
    func widgetBackground() -> some View {
        modifier(BusWidgetBackgroundModifier())
    }
}

/// Lock-screen (accessory) widgets are drawn by the system and take no custom
/// card. Home-screen families get the card: on iOS 17+ it must live in
/// `containerBackground` (the only way to get a true edge-to-edge fill: content
/// is inset by the system's default margins, so a background drawn inside the
/// view would leave a transparent ring showing the wallpaper). Before iOS 17
/// there are no system margins, so the same background is drawn behind the
/// content and the card padding is applied by hand.
private struct BusWidgetBackgroundModifier: ViewModifier {
    @Environment(\.widgetFamily) private var family

    func body(content: Content) -> some View {
        if family.isAccessory {
            accessory(content)
        } else {
            card(content)
        }
    }

    @ViewBuilder
    private func accessory(_ content: Content) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            content.containerBackground(for: .widget) { Color.clear }
        } else {
            content
        }
    }

    @ViewBuilder
    private func card(_ content: Content) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            content.containerBackground(for: .widget) { BusWidgetBackground() }
        } else {
            content
                .padding(14)
                .background(BusWidgetBackground())
        }
    }
}
