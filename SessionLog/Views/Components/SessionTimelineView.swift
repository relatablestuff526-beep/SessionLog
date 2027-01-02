import SwiftUI

struct SessionTimelineView: View {
    let entry: SessionEntry

    private var events: [TimelineEvent] {
        entry.sortedTimelineEvents
    }

    var body: some View {
        CardView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Session Timeline")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                    Text(entry.sessionStatus.displayName)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(AppTheme.accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(AppTheme.accentMuted, in: Capsule())
                }

                if events.isEmpty {
                    fallbackTimeline
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(events.enumerated()), id: \.element.id) { index, event in
                            timelineRow(
                                icon: event.eventType.systemImage,
                                title: event.eventType.displayName,
                                timestamp: event.timestamp,
                                detail: event.detail,
                                color: color(for: event.eventType),
                                isLast: index == events.count - 1
                            )
                        }
                    }
                }

                Divider().overlay(AppTheme.separator)

                HStack(spacing: 16) {
                    if let duration = entry.formattedDuration {
                        summaryPill(title: "Elapsed", value: duration)
                    }
                    if entry.accumulatedPausedDuration > 0 {
                        summaryPill(
                            title: "Paused",
                            value: SessionEntry.formatElapsedDuration(entry.accumulatedPausedDuration)
                        )
                    }
                    if let hits = entry.hitCount {
                        summaryPill(title: "Hits", value: "\(hits)")
                    }
                    if let blinkers = entry.blinkerCount, blinkers > 0 {
                        summaryPill(title: "Blinkers", value: "\(blinkers)")
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var fallbackTimeline: some View {
        VStack(alignment: .leading, spacing: 0) {
            timelineRow(
                icon: TimelineEventType.started.systemImage,
                title: "Session recorded",
                timestamp: entry.effectiveStartDate,
                detail: nil,
                color: AppTheme.accent,
                isLast: entry.sessionEndDate == nil
            )
            if let endDate = entry.sessionEndDate {
                timelineRow(
                    icon: TimelineEventType.ended.systemImage,
                    title: "Session ended",
                    timestamp: endDate,
                    detail: entry.formattedDuration.map { "Total \($0)" },
                    color: AppTheme.secondaryAccent,
                    isLast: true
                )
            }
        }
    }

    private func timelineRow(
        icon: String,
        title: String,
        timestamp: Date,
        detail: String?,
        color: Color,
        isLast: Bool
    ) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                Image(systemName: icon)
                    .font(.subheadline)
                    .foregroundStyle(color)
                    .frame(width: 22, height: 22)
                    .accessibilityHidden(true)

                if !isLast {
                    Rectangle()
                        .fill(AppTheme.separator)
                        .frame(width: 2, height: 28)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                    Text(timestamp, style: .time)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(AppTheme.textSecondary)
                }
                if let detail, !detail.isEmpty {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textTertiary)
                }
            }
            .padding(.bottom, isLast ? 0 : 10)
        }
        .accessibilityElement(children: .combine)
    }

    private func summaryPill(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(AppTheme.textTertiary)
            Text(value)
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(AppTheme.textPrimary)
        }
    }

    private func color(for type: TimelineEventType) -> Color {
        switch type {
        case .started: return AppTheme.accent
        case .paused: return AppTheme.caution
        case .resumed: return AppTheme.secondaryAccent
        case .note: return AppTheme.secondaryAccent
        case .symptomNoticed: return AppTheme.caution
        case .ended: return AppTheme.textSecondary
        }
    }
}
