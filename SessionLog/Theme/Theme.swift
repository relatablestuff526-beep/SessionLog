import SwiftUI

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system
    case dark
    case light

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "System"
        case .dark: return "Dark"
        case .light: return "Light"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .dark: return .dark
        case .light: return .light
        }
    }
}

enum AccentPreset: String, CaseIterable, Identifiable {
    case violet
    case slateBlue
    case sage
    case taupe

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .violet: return "Muted Violet"
        case .slateBlue: return "Slate Blue"
        case .sage: return "Muted Sage"
        case .taupe: return "Warm Taupe"
        }
    }

    var color: Color {
        switch self {
        case .violet: return Color(red: 0.58, green: 0.49, blue: 0.78)
        case .slateBlue: return Color(red: 0.43, green: 0.62, blue: 0.80)
        case .sage: return Color(red: 0.48, green: 0.64, blue: 0.58)
        case .taupe: return Color(red: 0.68, green: 0.60, blue: 0.54)
        }
    }
}

enum WeekStartOption: String, CaseIterable, Identifiable {
    case system
    case sunday
    case monday

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "System Default"
        case .sunday: return "Sunday"
        case .monday: return "Monday"
        }
    }

    func configuredCalendar() -> Calendar {
        var calendar = Calendar.current
        switch self {
        case .system: break
        case .sunday: calendar.firstWeekday = 1
        case .monday: calendar.firstWeekday = 2
        }
        return calendar
    }
}

enum AppTheme {
    // Adaptive surfaces optimized for OLED Dark Mode while supporting Light Mode gracefully
    static let background = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.02, green: 0.02, blue: 0.03, alpha: 1.0)
            : UIColor.systemGroupedBackground
    })

    static let surface = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.08, green: 0.08, blue: 0.10, alpha: 1.0)
            : UIColor.secondarySystemGroupedBackground
    })

    static let surfaceElevated = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.12, green: 0.12, blue: 0.15, alpha: 1.0)
            : UIColor.tertiarySystemGroupedBackground
    })

    static let separator = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(white: 1.0, alpha: 0.08)
            : UIColor(white: 0.0, alpha: 0.08)
    })

    // Default muted violet primary accent & cool blue secondary accent
    static let accent = Color(red: 0.58, green: 0.49, blue: 0.78)
    static let accentMuted = Color(red: 0.58, green: 0.49, blue: 0.78).opacity(0.18)
    static let secondaryAccent = Color(red: 0.43, green: 0.62, blue: 0.80)
    static let secondaryAccentMuted = Color(red: 0.43, green: 0.62, blue: 0.80).opacity(0.16)

    // Semantic colors (calm, understated)
    static let caution = Color(red: 0.85, green: 0.65, blue: 0.35)
    static let cautionMuted = Color(red: 0.85, green: 0.65, blue: 0.35).opacity(0.14)
    static let destructive = Color(red: 0.82, green: 0.42, blue: 0.42)

    // Text hierarchy
    static let textPrimary = Color.primary
    static let textSecondary = Color.secondary
    static let textTertiary = Color(uiColor: .tertiaryLabel)

    // Consistent spacing scale
    static let spacingXS: CGFloat = 6
    static let spacingSM: CGFloat = 10
    static let spacingMD: CGFloat = 16
    static let spacingLG: CGFloat = 24

    // Layout constants
    static let cornerRadius: CGFloat = 16
    static let smallCornerRadius: CGFloat = 10
    static let cardPadding: CGFloat = 16
    static let screenPadding: CGFloat = 16
}
