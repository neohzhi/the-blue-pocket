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
        // Android lets the widget be resized from 2x1 up to a full screen;
        // large is the iOS counterpart of a tall Android widget.
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

private extension View {
    /// The card background must live in `containerBackground` on iOS 17+:
    /// that is the only way to get a true edge-to-edge fill (content is
    /// inset by the system's default margins, so a background drawn inside
    /// the view would leave a transparent ring showing the wallpaper). Before
    /// iOS 17 there are no system margins, so the same background is drawn
    /// behind the content and the card padding is applied by hand.
    @ViewBuilder
    func widgetBackground() -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            self.containerBackground(for: .widget) { BusWidgetBackground() }
        } else {
            self
                .padding(14)
                .background(BusWidgetBackground())
        }
    }
}
