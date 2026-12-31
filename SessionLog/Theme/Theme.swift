import SwiftUI

enum AppTheme {
    // OLED near-black background & dark charcoal surfaces
    static let background = Color(red: 0.03, green: 0.03, blue: 0.04)
    static let surface = Color(red: 0.09, green: 0.09, blue: 0.11)
    static let surfaceElevated = Color(red: 0.13, green: 0.13, blue: 0.16)
    static let separator = Color.white.opacity(0.08)

    // Muted violet primary accent & cool blue secondary accent
    static let accent = Color(red: 0.58, green: 0.49, blue: 0.78)
    static let accentMuted = Color(red: 0.58, green: 0.49, blue: 0.78).opacity(0.18)
    static let secondaryAccent = Color(red: 0.43, green: 0.62, blue: 0.80)
    static let secondaryAccentMuted = Color(red: 0.43, green: 0.62, blue: 0.80).opacity(0.16)

    // Semantic colors (calm, understated)
    static let caution = Color(red: 0.85, green: 0.65, blue: 0.35)
    static let cautionMuted = Color(red: 0.85, green: 0.65, blue: 0.35).opacity(0.14)
    static let destructive = Color(red: 0.82, green: 0.42, blue: 0.42)

    // Text hierarchy
    static let textPrimary = Color.white.opacity(0.94)
    static let textSecondary = Color.white.opacity(0.62)
    static let textTertiary = Color.white.opacity(0.40)

    // Layout constants
    static let cornerRadius: CGFloat = 16
    static let smallCornerRadius: CGFloat = 10
    static let cardPadding: CGFloat = 16
    static let screenPadding: CGFloat = 16
}
