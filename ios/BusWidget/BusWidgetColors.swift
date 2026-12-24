import SwiftUI

/// Mirrors bus_widget_colors.xml (light) and values-night/bus_widget_colors.xml
/// (dark) exactly, value for value. Built as dynamic `UIColor`s rather than
/// an Assets.xcassets color set so the widget extension needs no resource
/// catalog / PBXResourcesBuildPhase entry at all -- one less moving part
/// in the Xcode project wiring, same colors either way.
enum BusWidgetColors {
    static let bgTop = dynamic(light: 0x1E3557, dark: 0x0F141C)
    static let bgBottom = dynamic(light: 0x2B4C7E, dark: 0x17202D)
    static let border = dynamic(light: 0x3DFFFFFF, dark: 0x2EFFFFFF, hasAlpha: true)

    static let textPrimary = dynamic(light: 0xFFFFFFFF, dark: 0xFFFFFFFF, hasAlpha: true)
    static let textSecondary = dynamic(light: 0xD9E8EEF5, dark: 0xC2E8EEF5, hasAlpha: true)
    static let textMuted = dynamic(light: 0x8CE8EEF5, dark: 0x80E8EEF5, hasAlpha: true)

    // Header icon chip: a quiet gold tint (accentGold @ ~15% / ~18%), NOT the
    // stronger next-bus-row fill below. Matches bus_widget_icon_chip_bg.
    static let iconChipBg = dynamic(light: 0x26C59B27, dark: 0x2EC59B27, hasAlpha: true)

    // Next-bus row: a gold chip that sets it apart from the stop rows.
    static let nextBusRowBg = dynamic(light: 0x47C59B27, dark: 0x52C59B27, hasAlpha: true)
    static let nextBusRowStroke = dynamic(light: 0xCCC59B27, dark: 0xD9C59B27, hasAlpha: true)
    static let nextBusRowFg = dynamic(light: 0xFFE7BD, dark: 0xFFE7BD)

    static func busRowBg(isNextBus: Bool) -> Color { isNextBus ? nextBusRowBg : badgeMutedBg }
    static func busRowStroke(isNextBus: Bool) -> Color { isNextBus ? nextBusRowStroke : badgeMutedStroke }
    static func busRowFg(isNextBus: Bool) -> Color { isNextBus ? nextBusRowFg : badgeMutedFg }

    // Status badges: one shared recipe (same shape, 1dp outline, ~30% fill,
    // light text); only the hue differs. Values match the badge colors in
    // bus_widget_colors.xml (light) and values-night (dark).
    static let badgePrimaryBg = dynamic(light: 0x40C59B27, dark: 0x4DC59B27, hasAlpha: true)
    static let badgePrimaryStroke = dynamic(light: 0x99C59B27, dark: 0xB3C59B27, hasAlpha: true)
    static let badgePrimaryFg = dynamic(light: 0xFFE7BD, dark: 0xFFE7BD)
    static let badgeSecondaryBg = dynamic(light: 0x4D5AB0F0, dark: 0x595AB0F0, hasAlpha: true)
    static let badgeSecondaryStroke = dynamic(light: 0x995AB0F0, dark: 0xB35AB0F0, hasAlpha: true)
    static let badgeSecondaryFg = dynamic(light: 0xE3F2FF, dark: 0xE3F2FF)
    static let badgeMutedBg = dynamic(light: 0x2EFFFFFF, dark: 0x38FFFFFF, hasAlpha: true)
    static let badgeMutedStroke = dynamic(light: 0x59FFFFFF, dark: 0x66FFFFFF, hasAlpha: true)
    static let badgeMutedFg = dynamic(light: 0xE8EEF5, dark: 0xE1E7F0)
    static let badgeAlertBg = dynamic(light: 0x4DE2725B, dark: 0x59E2725B, hasAlpha: true)
    static let badgeAlertStroke = dynamic(light: 0x99E2725B, dark: 0xB3E2725B, hasAlpha: true)
    static let badgeAlertFg = dynamic(light: 0xFFE9DC, dark: 0xFFE9DC)

    static func badgeBg(_ tone: BadgeTone) -> Color {
        switch tone {
        case .primary: return badgePrimaryBg
        case .secondary: return badgeSecondaryBg
        case .muted: return badgeMutedBg
        case .alert: return badgeAlertBg
        }
    }

    static func badgeStroke(_ tone: BadgeTone) -> Color {
        switch tone {
        case .primary: return badgePrimaryStroke
        case .secondary: return badgeSecondaryStroke
        case .muted: return badgeMutedStroke
        case .alert: return badgeAlertStroke
        }
    }

    static func badgeFg(_ tone: BadgeTone) -> Color {
        switch tone {
        case .primary: return badgePrimaryFg
        case .secondary: return badgeSecondaryFg
        case .muted: return badgeMutedFg
        case .alert: return badgeAlertFg
        }
    }

    /// Builds a `Color` that follows the system color scheme, from Android
    /// `#AARRGGBB` (8 hex digits) or `#RRGGBB` (6 digits, fully opaque) --
    /// same two shapes bus_widget_colors.xml uses.
    private static func dynamic(light: Int, dark: Int, hasAlpha: Bool = false) -> Color {
        Color(UIColor { trait in
            let hex = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(argbHex: hex, hasAlpha: hasAlpha)
        })
    }
}

private extension UIColor {
    convenience init(argbHex hex: Int, hasAlpha: Bool) {
        if hasAlpha {
            let a = CGFloat((hex >> 24) & 0xFF) / 255
            let r = CGFloat((hex >> 16) & 0xFF) / 255
            let g = CGFloat((hex >> 8) & 0xFF) / 255
            let b = CGFloat(hex & 0xFF) / 255
            self.init(red: r, green: g, blue: b, alpha: a)
        } else {
            let r = CGFloat((hex >> 16) & 0xFF) / 255
            let g = CGFloat((hex >> 8) & 0xFF) / 255
            let b = CGFloat(hex & 0xFF) / 255
            self.init(red: r, green: g, blue: b, alpha: 1)
        }
    }
}
