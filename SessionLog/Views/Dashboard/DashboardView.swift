import Charts
import SwiftData
import SwiftUI

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SessionEntry.timestamp, order: .reverse) private var entries: [SessionEntry]
    @Bindable var lockManager: PrivacyLockManager
    @Bindable var liveSession: LiveSessionManager
    @Bindable var settings: AppSettingsStore
    var persistence: PersistenceService = PersistenceService()
    var onOpenSettings: () -> Void
    var onOpenInsights: () -> Void
    var onOpenHistory: () -> Void

    @State private var showRetrospectiveLogSheet = false

    private var completedEntries: [SessionEntry] {
        AnalyticsService.completedEntries(from: entries)
    }

    private var totalDurationFormatted: String {
        let totalSeconds = AnalyticsService.totalJournalDurationSeconds(from: completedEntries)
        if totalSeconds <= 0 { return "0m" }
        let hours = Int(totalSeconds) / 3600
        let minutes = (Int(totalSeconds) % 3600) / 60
        if hours > 0 { return "\(hours)h \(minutes)m" }
        return "\(max(1, minutes))m"
    }

    private var recentActivity: [SessionEntry] {
        Array(completedEntries.prefix(3))
    }

    private var recentSymptoms: [Symptom] {
        AnalyticsService.recentSymptomObservations(from: completedEntries, limit: 6)
    }

    private var dailyCounts: [(label: String, date: Date, count: Int)] {
        AnalyticsService.dailyCountsForCurrentWeek(from: completedEntries, calendar: settings.calendar)
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<22: return "Good evening"
        default: return "Welcome back"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.spacingMD) {
                    topHeader

                    if liveSession.hasActiveOrPausedSession {
                        activeSessionCard
                    } else {
                        startSessionSection
                    }

                    overviewMetricsRow
                    personalInsightsCard
                    weeklyOverviewCard
                    recentActivityCard
                    symptomObservationsCard
                }
                .padding(AppTheme.screenPadding)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Text("SessionLog")
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        onOpenSettings()
                    } label: {
                        Image(systemName: "gearshape")
                            .accessibilityLabel("Settings")
                    }
                }
            }
            .sheet(isPresented: $showRetrospectiveLogSheet) {
                LogSessionView(
                    liveSession: liveSession,
                    persistence: persistence,
                    isPresentedModally: true
                ) {
                    showRetrospectiveLogSheet = false
                    onOpenHistory()
                }
            }
        }
    }

    private var topHeader: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(Date().formatted(.dateTime.weekday(.wide).month(.abbreviated).day()).uppercased())
                .font(.caption.weight(.semibold))
                .tracking(0.8)
                .foregroundStyle(AppTheme.textTertiary)
            Text(greeting)
                .font(.largeTitle.weight(.semibold))
                .foregroundStyle(AppTheme.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 2)
    }

    private var startSessionSection: some View {
        VStack(spacing: 10) {
            Button {
                liveSession.startSession(in: modelContext)
            } label: {
                Label("Start Session", systemImage: "play.circle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous)
                            .fill(settings.accentColor)
                    )
                    .foregroundStyle(Color.white)
            }
            .accessibilityLabel("Start a live session")

            Button {
                showRetrospectiveLogSheet = true
            } label: {
                Label("Log Past Session", systemImage: "plus.circle")
                    .font(.subheadline.weight(.medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous)
                            .fill(AppTheme.surface)
                    )
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .accessibilityLabel("Log a retrospective session")
        }
    }

    private var activeSessionCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(liveSession.status == .active ? settings.accentColor : AppTheme.secondaryAccent)
                            .frame(width: 8, height: 8)
                        Text(liveSession.status == .active ? "Active Session" : "Paused Session")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                    Spacer()
                    TimelineView(.periodic(from: .now, by: settings.stopwatchShowTenths ? 0.1 : 0.5)) { context in
                        Text(
                            SessionEntry.formatElapsedDuration(
                                liveSession.currentElapsed(at: context.date),
                                showTenths: settings.stopwatchShowTenths
                            )
                        )
                        .font(.title3.weight(.semibold).monospacedDigit())
                        .foregroundStyle(settings.accentColor)
                    }
                }

                if let startDate = liveSession.startDate {
                    Text("Started \(startDate.formatted(date: .omitted, time: .shortened))")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                HStack(spacing: 24) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Hits")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textTertiary)
                        Text("\(liveSession.hitCount)")
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Blinkers")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textTertiary)
                        Text("\(liveSession.blinkerCount)")
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(AppTheme.secondaryAccent)
                    }
                    Spacer()
                }

                Button {
                    liveSession.isPresentingActiveSession = true
                } label: {
                    Label(
                        liveSession.status == .paused ? "Resume Session" : "View Active Session",
                        systemImage: liveSession.status == .paused ? "play.fill" : "arrow.up.right.circle.fill"
                    )
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(
                        RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous)
                            .fill(settings.accentColor)
                    )
                    .foregroundStyle(Color.white)
                }
            }
        }
    }

    private var overviewMetricsRow: some View {
        HStack(spacing: 12) {
            StatCard(
                title: "Total Sessions",
                value: "\(completedEntries.count)",
                systemImage: "book.closed",
                accent: settings.accentColor
            )
            StatCard(
                title: "Journal Time",
                value: totalDurationFormatted,
                systemImage: "clock",
                accent: AppTheme.secondaryAccent
            )
        }
    }

    private var personalInsightsCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("PERSONAL INSIGHTS")
                        .font(.caption2.weight(.semibold))
                        .tracking(0.8)
                        .foregroundStyle(AppTheme.textTertiary)
                    Spacer()
                    Button("Insights") {
                        onOpenInsights()
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryAccent)
                }

                if completedEntries.isEmpty {
                    Text("Record sessions to view neutral summaries of your local journal history.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                } else {
                    let avgIntensity = AnalyticsService.averageIntensity(from: completedEntries) ?? 0
                    let avgDuration = AnalyticsService.averageDurationMinutes(from: completedEntries)
                    Text(
                        avgDuration != nil
                        ? "Across \(completedEntries.count) completed entries, average recorded intensity is \(String(format: "%.1f", avgIntensity))/10 and average duration is \(Int(avgDuration!.rounded())) min."
                        : "Across \(completedEntries.count) completed entries, average recorded intensity is \(String(format: "%.1f", avgIntensity))/10."
                    )
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
    }

    private var weeklyOverviewCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("WEEKLY OVERVIEW")
                        .font(.caption2.weight(.semibold))
                        .tracking(0.8)
                        .foregroundStyle(AppTheme.textTertiary)
                    Spacer()
                    Text("7 Days")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Chart(dailyCounts, id: \.date) { item in
                    BarMark(
                        x: .value("Day", item.label),
                        y: .value("Sessions", item.count)
                    )
                    .foregroundStyle(settings.accentColor.opacity(0.65))
                    .cornerRadius(4)
                }
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
                .frame(height: 140)
                .accessibilityLabel("Weekly session overview chart for the last 7 days")
            }
        }
    }

    private var recentActivityCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("RECENT ACTIVITY")
                        .font(.caption2.weight(.semibold))
                        .tracking(0.8)
                        .foregroundStyle(AppTheme.textTertiary)
                    Spacer()
                    if !recentActivity.isEmpty {
                        Button("See All") {
                            onOpenHistory()
                        }
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.secondaryAccent)
                    }
                }

                if recentActivity.isEmpty {
                    Text("No completed sessions recorded yet.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                } else {
                    ForEach(Array(recentActivity.enumerated()), id: \.element.id) { index, entry in
                        NavigationLink {
                            SessionDetailView(entry: entry, persistence: persistence)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(entry.timestamp, style: .date)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(AppTheme.textPrimary)
                                    HStack(spacing: 8) {
                                        Text(entry.timestamp, style: .time)
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.textSecondary)
                                        if let duration = entry.formattedDuration {
                                            Text("• \(duration)")
                                                .font(.caption)
                                                .foregroundStyle(AppTheme.textTertiary)
                                        }
                                    }
                                }
                                Spacer()
                                Text("\(entry.subjectiveIntensity)/10")
                                    .font(.subheadline.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(settings.accentColor)
                                Image(systemName: "chevron.right")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textTertiary)
                            }
                        }
                        if index < recentActivity.count - 1 {
                            Divider().overlay(AppTheme.separator)
                        }
                    }
                }
            }
        }
    }

    private var symptomObservationsCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 10) {
                Text("SYMPTOM OBSERVATIONS")
                    .font(.caption2.weight(.semibold))
                    .tracking(0.8)
                    .foregroundStyle(AppTheme.textTertiary)

                if recentSymptoms.isEmpty {
                    Text("No symptoms recorded recently.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                } else {
                    FlowLayout(spacing: 8) {
                        ForEach(recentSymptoms) { symptom in
                            SymptomBadge(symptom: symptom, compact: true)
                        }
                    }
                }
            }
        }
    }
}
