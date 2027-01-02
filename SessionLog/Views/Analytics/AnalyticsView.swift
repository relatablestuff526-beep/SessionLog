import Charts
import SwiftData
import SwiftUI

struct AnalyticsView: View {
    @Query(sort: \SessionEntry.timestamp, order: .reverse) private var entries: [SessionEntry]
    @State private var selectedRange: AnalyticsTimeRange = .thirtyDays

    private var completedEntries: [SessionEntry] {
        AnalyticsService.completedEntries(from: entries)
    }

    private var scopedEntries: [SessionEntry] {
        selectedRange.filter(completedEntries)
    }

    private var weeklyBuckets: [WeeklyBucket] {
        let weeks: Int = switch selectedRange {
        case .sevenDays: 2
        case .thirtyDays: 5
        case .ninetyDays: 12
        case .allTime: 16
        }
        return AnalyticsService.weeklySessionCounts(from: scopedEntries, weeksBack: weeks)
    }

    private var monthlyBuckets: [MonthlyBucket] {
        AnalyticsService.monthlySessionCounts(from: scopedEntries, monthsBack: 6)
    }

    private var timeOfDayBuckets: [TimeOfDayBucket] {
        AnalyticsService.timeOfDayBreakdown(from: scopedEntries)
    }

    private var symptomFrequencies: [SymptomFrequency] {
        AnalyticsService.symptomFrequencies(from: scopedEntries)
    }

    private var coOccurrences: [SymptomCoOccurrence] {
        AnalyticsService.symptomCoOccurrences(from: scopedEntries)
    }

    private var intensityHistory: [IntensityPoint] {
        AnalyticsService.intensityHistory(from: scopedEntries)
    }

    private var durationHistory: [DurationPoint] {
        AnalyticsService.durationHistory(from: scopedEntries)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("Time Range", selection: $selectedRange) {
                        ForEach(AnalyticsTimeRange.allCases) { range in
                            Text(range.rawValue).tag(range)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityLabel("Analytics time range")

                    disclaimerCard

                    if scopedEntries.isEmpty {
                        CardView {
                            VStack(spacing: 8) {
                                Image(systemName: "chart.bar")
                                    .font(.title2)
                                    .foregroundStyle(AppTheme.textTertiary)
                                Text("No entries in this range")
                                    .font(.headline)
                                    .foregroundStyle(AppTheme.textPrimary)
                                Text("Adjust the time range or record a session to view informational summaries.")
                                    .font(.footnote)
                                    .foregroundStyle(AppTheme.textSecondary)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                        }
                    } else {
                        summaryMetricsRow
                        weeklyEntriesCard
                        monthlyEntriesCard
                        timeOfDayCard
                        intensityHistoryCard
                        if !durationHistory.isEmpty {
                            durationHistoryCard
                        }
                        symptomFrequencyCard
                        if !coOccurrences.isEmpty {
                            coOccurrenceCard
                        }
                    }
                }
                .padding(AppTheme.screenPadding)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Insights")
        }
    }

    private var disclaimerCard: some View {
        CardView {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "info.circle")
                    .foregroundStyle(AppTheme.secondaryAccent)
                    .accessibilityHidden(true)
                Text("Informational summaries only. Self-reported observations are not medical measurements, do not imply causation, and cannot replace professional guidance.")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }

    private var summaryMetricsRow: some View {
        let avgDuration = AnalyticsService.averageDurationMinutes(from: scopedEntries)
        let avgIntensity = AnalyticsService.averageIntensity(from: scopedEntries)

        return HStack(spacing: 12) {
            StatCard(
                title: "Sessions",
                value: "\(scopedEntries.count)",
                systemImage: "list.bullet",
                accent: AppTheme.accent
            )
            StatCard(
                title: "Avg Intensity",
                value: avgIntensity.map { String(format: "%.1f", $0) } ?? "—",
                systemImage: "slider.horizontal.3",
                accent: AppTheme.secondaryAccent
            )
            StatCard(
                title: "Avg Min",
                value: avgDuration.map { "\(Int($0.rounded()))" } ?? "—",
                systemImage: "clock",
                accent: AppTheme.accent
            )
        }
    }

    private var weeklyEntriesCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Sessions per Week")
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
                .frame(height: 170)
                .accessibilityLabel("Sessions per week bar chart")
            }
        }
    }

    private var monthlyEntriesCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Sessions per Month")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)

                Chart(monthlyBuckets) { bucket in
                    BarMark(
                        x: .value("Month", bucket.label),
                        y: .value("Entries", bucket.count)
                    )
                    .foregroundStyle(AppTheme.secondaryAccent)
                    .cornerRadius(4)
                }
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
                .frame(height: 160)
                .accessibilityLabel("Sessions per month bar chart")
            }
        }
    }

    private var timeOfDayCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Time of Day")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Recorded entry start times (informational only)")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Chart(timeOfDayBuckets) { bucket in
                    BarMark(
                        x: .value("Time of Day", bucket.label),
                        y: .value("Entries", bucket.count)
                    )
                    .foregroundStyle(AppTheme.accent.opacity(0.75))
                    .cornerRadius(4)
                }
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
                .frame(height: 150)
                .accessibilityLabel("Time of day distribution chart")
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
                .frame(height: 170)
                .accessibilityLabel("Subjective intensity history line chart")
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
                    Text("Recorded minutes when available")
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
                .frame(height: 170)
                .accessibilityLabel("Session duration history chart")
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
                    Text("No symptoms recorded in this time range.")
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
                    .accessibilityLabel("Recorded symptom frequency chart")
                }
            }
        }
    }

    private var coOccurrenceCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Symptom Co-Occurrence")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Text("Pairs recorded within the same entry (descriptive only).")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)

                ForEach(coOccurrences) { pair in
                    HStack {
                        Text(pair.displayLabel)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textPrimary)
                        Spacer()
                        Text("\(pair.count)×")
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(AppTheme.secondaryAccent)
                    }
                }
            }
        }
    }
}
