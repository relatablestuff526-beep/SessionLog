import Charts
import SwiftData
import SwiftUI

struct AnalyticsView: View {
    @Query(sort: \SessionEntry.timestamp, order: .reverse) private var entries: [SessionEntry]

    private var weeklyBuckets: [WeeklyBucket] {
        AnalyticsService.weeklySessionCounts(from: entries, weeksBack: 8)
    }

    private var symptomFrequencies: [SymptomFrequency] {
        AnalyticsService.symptomFrequencies(from: entries)
    }

    private var intensityHistory: [IntensityPoint] {
        AnalyticsService.intensityHistory(from: entries)
    }

    private var durationHistory: [DurationPoint] {
        AnalyticsService.durationHistory(from: entries)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                CardView {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "info.circle")
                            .foregroundStyle(AppTheme.secondaryAccent)
                            .accessibilityHidden(true)
                        Text("These charts summarize self-reported journal entries for informational purposes only. They are not medical measurements and cannot establish causation.")
                            .font(.footnote)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                if entries.isEmpty {
                    CardView {
                        VStack(spacing: 8) {
                            Image(systemName: "chart.bar")
                                .font(.title2)
                                .foregroundStyle(AppTheme.textTertiary)
                            Text("No entries recorded yet")
                                .font(.headline)
                                .foregroundStyle(AppTheme.textPrimary)
                            Text("Recorded sessions will appear here as simple informational summaries.")
                                .font(.footnote)
                                .foregroundStyle(AppTheme.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                    }
                } else {
                    weeklyEntriesCard
                    symptomFrequencyCard
                    intensityHistoryCard
                    if !durationHistory.isEmpty {
                        durationHistoryCard
                    }
                }
            }
            .padding(AppTheme.screenPadding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Informational Summary")
        .navigationBarTitleDisplayMode(.large)
    }

    private var weeklyEntriesCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Session Entries by Week")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)

                Chart(weeklyBuckets) { bucket in
                    BarMark(
                        x: .value("Week", bucket.label),
                        y: .value("Entries", bucket.count)
                    )
                    .foregroundStyle(AppTheme.accent)
                    .cornerRadius(4)
                }
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
                .frame(height: 180)
            }
        }
    }

    private var symptomFrequencyCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Recorded Symptom Frequency")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)

                if symptomFrequencies.isEmpty {
                    Text("No symptoms recorded in journal entries.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                } else {
                    Chart(symptomFrequencies) { item in
                        BarMark(
                            x: .value("Count", item.count),
                            y: .value("Symptom", item.symptom.displayName)
                        )
                        .foregroundStyle(item.symptom.isSevere ? AppTheme.caution : AppTheme.secondaryAccent)
                        .cornerRadius(4)
                    }
                    .frame(height: CGFloat(max(140, symptomFrequencies.count * 32)))
                }
            }
        }
    }

    private var intensityHistoryCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Subjective Intensity History")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Self-reported 1–10 scale")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Chart(intensityHistory) { point in
                    LineMark(
                        x: .value("Date", point.date),
                        y: .value("Intensity", point.intensity)
                    )
                    .foregroundStyle(AppTheme.accent)
                    PointMark(
                        x: .value("Date", point.date),
                        y: .value("Intensity", point.intensity)
                    )
                    .foregroundStyle(AppTheme.accent)
                }
                .chartYScale(domain: 1...10)
                .frame(height: 180)
            }
        }
    }

    private var durationHistoryCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Session Duration History")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Recorded minutes when provided")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Chart(durationHistory) { point in
                    BarMark(
                        x: .value("Date", point.date),
                        y: .value("Minutes", point.durationMinutes)
                    )
                    .foregroundStyle(AppTheme.secondaryAccent)
                    .cornerRadius(4)
                }
                .frame(height: 180)
            }
        }
    }
}
