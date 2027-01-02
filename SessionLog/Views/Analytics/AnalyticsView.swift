import Charts
import SwiftData
import SwiftUI

enum ExtendedRangeSelection: String, CaseIterable, Identifiable {
    case week = "7D"
    case month = "30D"
    case year = "1Y"
    case all = "All"
    case custom = "Custom"

    var id: String { rawValue }
}

struct AnalyticsView: View {
    @Query(sort: \SessionEntry.timestamp, order: .reverse) private var entries: [SessionEntry]
    @Query(sort: \BreakRecord.startDate, order: .reverse) private var breaks: [BreakRecord]
    @Query(sort: \WellnessEntry.timestamp, order: .reverse) private var wellness: [WellnessEntry]
    @Query(sort: \SleepEntry.date, order: .reverse) private var sleep: [SleepEntry]
    @Query(sort: \JournalNote.timestamp, order: .reverse) private var notes: [JournalNote]
    @Query(sort: \SymptomEntry.timestamp, order: .reverse) private var standaloneSymptoms: [SymptomEntry]

    @State private var selectedRange: ExtendedRangeSelection = .month
    @State private var customStart = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
    @State private var customEnd = Date()

    private var completedEntries: [SessionEntry] {
        AnalyticsService.completedEntries(from: entries)
    }

    private var scopedEntries: [SessionEntry] {
        let now = Date()
        let cal = Calendar.current
        switch selectedRange {
        case .week:
            return AnalyticsTimeRange.sevenDays.filter(completedEntries, now: now, calendar: cal)
        case .month:
            return AnalyticsTimeRange.thirtyDays.filter(completedEntries, now: now, calendar: cal)
        case .year:
            guard let cutoff = cal.date(byAdding: .year, value: -1, to: now) else { return completedEntries }
            return completedEntries.filter { $0.timestamp >= cutoff }
        case .all:
            return completedEntries
        case .custom:
            let start = cal.startOfDay(for: min(customStart, customEnd))
            let end = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: max(customStart, customEnd))) ?? now
            return completedEntries.filter { $0.timestamp >= start && $0.timestamp < end }
        }
    }

    private var weeklyBuckets: [WeeklyBucket] {
        AnalyticsService.weeklySessionCounts(from: scopedEntries, weeksBack: selectedRange == .week ? 2 : 8)
    }

    private var monthlyBuckets: [MonthlyBucket] {
        AnalyticsService.monthlySessionCounts(from: scopedEntries, monthsBack: selectedRange == .year ? 12 : 6)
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

    private var counterHistory: [(id: UUID, date: Date, hits: Int, blinkers: Int)] {
        scopedEntries
            .sorted { $0.timestamp < $1.timestamp }
            .compactMap { entry in
                let h = entry.hitCount ?? 0
                let b = entry.blinkerCount ?? 0
                guard h > 0 || b > 0 else { return nil }
                return (entry.id, entry.timestamp, h, b)
            }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("Time Range", selection: $selectedRange) {
                        ForEach(ExtendedRangeSelection.allCases) { range in
                            Text(range.rawValue).tag(range)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityLabel("Analytics time range")

                    if selectedRange == .custom {
                        CardView {
                            VStack(spacing: 8) {
                                DatePicker("From", selection: $customStart, displayedComponents: .date)
                                DatePicker("To", selection: $customEnd, displayedComponents: .date)
                            }
                        }
                    }

                    disclaimerCard
                    platformJournalStatsCard

                    if scopedEntries.isEmpty {
                        CardView {
                            VStack(spacing: 8) {
                                Image(systemName: "chart.bar")
                                    .font(.title2)
                                    .foregroundStyle(AppTheme.textTertiary)
                                Text("No session entries in this range")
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
                        if !counterHistory.isEmpty {
                            counterHistoryCard
                        }
                        if !durationHistory.isEmpty {
                            durationHistoryCard
                        }
                        symptomFrequencyCard
                        if !coOccurrences.isEmpty {
                            coOccurrenceCard
                        }
                    }

                    if !sleep.isEmpty {
                        sleepTrendCard
                    }
                    if !wellness.isEmpty {
                        stressTrendCard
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

    private var platformJournalStatsCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Personal Journal Totals")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                HStack(spacing: 16) {
                    miniStat("Notes", "\(notes.count)")
                    miniStat("Breaks", "\(breaks.count)")
                    miniStat("Symptoms", "\(standaloneSymptoms.count)")
                    miniStat("Wellness", "\(wellness.count)")
                }
            }
        }
    }

    private func miniStat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.headline.monospacedDigit())
                .foregroundStyle(AppTheme.textPrimary)
            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var summaryMetricsRow: some View {
        let avgDuration = AnalyticsService.averageDurationMinutes(from: scopedEntries)
        let avgIntensity = AnalyticsService.averageIntensity(from: scopedEntries)

        return HStack(spacing: 12) {
            StatCard(title: "Sessions", value: "\(scopedEntries.count)", systemImage: "list.bullet", accent: AppTheme.accent)
            StatCard(title: "Avg Intensity", value: avgIntensity.map { String(format: "%.1f", $0) } ?? "—", systemImage: "slider.horizontal.3", accent: AppTheme.secondaryAccent)
            StatCard(title: "Avg Min", value: avgDuration.map { "\(Int($0.rounded()))" } ?? "—", systemImage: "clock", accent: AppTheme.accent)
        }
    }

    private var weeklyEntriesCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Sessions per Week")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Chart(weeklyBuckets) { bucket in
                    BarMark(x: .value("Week", bucket.label), y: .value("Entries", bucket.count))
                        .foregroundStyle(AppTheme.accent)
                        .cornerRadius(4)
                }
                .chartYAxis { AxisMarks(position: .leading) }
                .frame(height: 165)
                .accessibilityLabel("Sessions per week bar chart")
            }
        }
    }

    private var monthlyEntriesCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Text(selectedRange == .year ? "Yearly Overview (12 Months)" : "Sessions per Month")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Chart(monthlyBuckets) { bucket in
                    BarMark(x: .value("Month", bucket.label), y: .value("Entries", bucket.count))
                        .foregroundStyle(AppTheme.secondaryAccent)
                        .cornerRadius(4)
                }
                .chartYAxis { AxisMarks(position: .leading) }
                .frame(height: 160)
                .accessibilityLabel("Sessions per month bar chart")
            }
        }
    }

    private var timeOfDayCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Time of Day")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Chart(timeOfDayBuckets) { bucket in
                    BarMark(x: .value("Time of Day", bucket.label), y: .value("Entries", bucket.count))
                        .foregroundStyle(AppTheme.accent.opacity(0.75))
                        .cornerRadius(4)
                }
                .chartYAxis { AxisMarks(position: .leading) }
                .frame(height: 145)
                .accessibilityLabel("Time of day distribution chart")
            }
        }
    }

    private var counterHistoryCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Retrospective Counter History")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Recorded hits per session (informational only)")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Chart(counterHistory, id: \.id) { item in
                    BarMark(x: .value("Date", item.date), y: .value("Hits", item.hits))
                        .foregroundStyle(AppTheme.accent)
                        .cornerRadius(3)
                }
                .frame(height: 150)
                .accessibilityLabel("Retrospective hit counter history chart")
            }
        }
    }

    private var intensityHistoryCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Subjective Intensity History")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Chart(intensityHistory) { point in
                    LineMark(x: .value("Date", point.date), y: .value("Intensity", point.intensity))
                        .foregroundStyle(AppTheme.accent)
                    PointMark(x: .value("Date", point.date), y: .value("Intensity", point.intensity))
                        .foregroundStyle(AppTheme.accent)
                }
                .chartYScale(domain: 1...10)
                .frame(height: 165)
                .accessibilityLabel("Subjective intensity history chart")
            }
        }
    }

    private var durationHistoryCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Session Duration History")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Chart(durationHistory) { point in
                    BarMark(x: .value("Date", point.date), y: .value("Minutes", point.durationMinutes))
                        .foregroundStyle(AppTheme.secondaryAccent)
                        .cornerRadius(4)
                }
                .frame(height: 160)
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
                        BarMark(x: .value("Count", item.count), y: .value("Symptom", item.symptom.displayName))
                            .foregroundStyle(item.symptom.isSevere ? AppTheme.caution : AppTheme.secondaryAccent)
                            .cornerRadius(4)
                    }
                    .frame(height: CGFloat(max(130, symptomFrequencies.count * 30)))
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

    private var sleepTrendCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Sleep Duration Trend")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Chart(sleep.prefix(14).reversed()) { item in
                    LineMark(x: .value("Date", item.date), y: .value("Hours", item.durationHours))
                        .foregroundStyle(AppTheme.secondaryAccent)
                    PointMark(x: .value("Date", item.date), y: .value("Hours", item.durationHours))
                        .foregroundStyle(AppTheme.secondaryAccent)
                }
                .frame(height: 150)
                .accessibilityLabel("Sleep duration trend chart")
            }
        }
    }

    private var stressTrendCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Stress Observation Trend")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Chart(wellness.prefix(14).reversed()) { item in
                    LineMark(x: .value("Date", item.timestamp), y: .value("Stress", item.stressLevel))
                        .foregroundStyle(AppTheme.caution)
                    PointMark(x: .value("Date", item.timestamp), y: .value("Stress", item.stressLevel))
                        .foregroundStyle(AppTheme.caution)
                }
                .chartYScale(domain: 1...10)
                .frame(height: 150)
                .accessibilityLabel("Stress observation trend chart")
            }
        }
    }
}
