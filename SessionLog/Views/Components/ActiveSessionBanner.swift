import SwiftUI

/// Compact persistent indicator shown above the tab bar while a live session is active or paused.
struct ActiveSessionBanner: View {
    @Bindable var liveSession: LiveSessionManager
    var showTenths: Bool = false

    var body: some View {
        Button {
            liveSession.isPresentingActiveSession = true
        } label: {
            HStack(spacing: 10) {
                Circle()
                    .fill(liveSession.status == .active ? AppTheme.accent : AppTheme.secondaryAccent)
                    .frame(width: 8, height: 8)

                Text(liveSession.status == .active ? "Live Session" : "Paused Session")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)

                Spacer()

                TimelineView(.periodic(from: .now, by: showTenths ? 0.1 : 0.5)) { context in
                    Text(
                        SessionEntry.formatElapsedDuration(
                            liveSession.currentElapsed(at: context.date),
                            showTenths: showTenths
                        )
                    )
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(AppTheme.accent)
                }

                Image(systemName: "chevron.up")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textTertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                Capsule(style: .continuous)
                    .fill(AppTheme.surfaceElevated)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(AppTheme.separator, lineWidth: 1)
            )
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 6)
        .accessibilityLabel("Return to \(liveSession.status.displayName) session")
    }
}
