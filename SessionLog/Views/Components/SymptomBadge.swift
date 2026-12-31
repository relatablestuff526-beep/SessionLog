import SwiftUI

struct SymptomBadge: View {
    let symptom: Symptom
    var compact: Bool = false

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: symptom.systemImage)
                .font(compact ? .caption2 : .caption)
                .accessibilityHidden(true)
            Text(symptom.displayName)
                .font(compact ? .caption2.weight(.medium) : .caption.weight(.medium))
                .lineLimit(1)
        }
        .padding(.horizontal, compact ? 8 : 10)
        .padding(.vertical, compact ? 4 : 6)
        .foregroundStyle(foregroundColor)
        .background(
            Capsule(style: .continuous)
                .fill(backgroundColor)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(symptom.displayName)
    }

    private var foregroundColor: Color {
        if symptom.isSevere { return AppTheme.caution }
        if symptom == .noneNoticed { return AppTheme.secondaryAccent }
        return AppTheme.textPrimary
    }

    private var backgroundColor: Color {
        if symptom.isSevere { return AppTheme.cautionMuted }
        if symptom == .noneNoticed { return AppTheme.secondaryAccentMuted }
        return AppTheme.surfaceElevated
    }
}
