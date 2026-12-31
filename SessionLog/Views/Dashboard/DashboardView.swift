import Charts
import SwiftData
import SwiftUI

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SessionEntry.timestamp, order: .reverse) private var entries: [SessionEntry]
    @Bindable var lockManager: PrivacyLockManager
    @Bindable var liveSession: LiveSessionManager
    var onLogSessionTapped: () -> Void

    private var completedEntries: [SessionEntry] {
        AnalyticsService.completedEntries(from: entries)
    }

    private var todayCount: Int {
        AnalyticsService.sessionsToday(from: completedEntries)
    }

    private var recentEntry: SessionEntry? {
        completedEntries.first
    }

    private var recentSymptoms: [Symptom] {
        AnalyticsService.recentSymptomObservations(from: completedEntries, limit: 6)
    }

    private var dailyCounts: [(label: String, date: Date, count: Int)] {
        AnalyticsService.dailyCountsForCurrentWeek(from: completedEntries)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    welcomeHeader

                    if liveSession.hasActiveOrPausedSession {
                        activeSessionCard
                    } else {
                        sessionActionButtons
                    }

                    HStack(spacing: 12) {
                        StatCard(
                            title: "Today's Sessions",
                            value: "\(todayCount)",
                            systemImage: "calendar",
                            accent: AppTheme.accent
                        )
                        StatCard(
                            title: "Total Entries",
                            value: "\(completedEntries.count)",
                            systemImage: "book.closed",
                            accent: AppTheme.secondaryAccent
                        )
                    }

                    weeklyVisualizationCard
                    recentSessionCard
                    recentSymptomsCard
                    quickLinksRow
                }
                .padding(AppTheme.screenPadding)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("SessionLog")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        PrivacySettingsView(lockManager: lockManager)
                    } label: {
                        Image(systemName: "lock.shield")
                            .accessibilityLabel("Privacy and Settings")
                    }
                }
            }
        }
    }

    private var welcomeHeader: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Welcome back")
                .font(.largeTitle.weight(.semibold))
                .foregroundStyle(AppTheme.textPrimary)
            Text("Private, local-first session journal")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 4)
    }

    private var sessionActionButtons: some View {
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
                            .fill(AppTheme.accent)
                    )
                    .foregroundStyle(Color.white)
            }
            .accessibilityLabel("Start a live session")

            Button {
                onLogSessionTapped()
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
                            .fill(liveSession.status == .active ? AppTheme.accent : AppTheme.secondaryAccent)
                            .frame(width: 8, height: 8)
                        Text(liveSession.status == .active ? "Active Session" : "Paused Session")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                    Spacer()
                    TimelineView(.periodic(from: .now, by: 0.5)) { context in
                        Text(SessionEntry.formatElapsedDuration(liveSession.currentElapsed(at: context.date)))
                            .font(.title3.weight(.semibold).monospacedDigit())
                            .foregroundStyle(AppTheme.accent)
                    }
                }

                HStack(spacing: 20) {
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
                        liveSession.status == .paused ? "Resume Session" : "View Session",
                        systemImage: liveSession.status == .paused ? "play.fill" : "arrow.up.right.circle.fill"
                    )
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(
                        RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous)
                            .fill(AppTheme.accent)
                    )
                    .foregroundStyle(Color.white)
                }
            }
        }
    }

    private var weeklyVisualizationCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Past 7 Days")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                    NavigationLink {
                        AnalyticsView()
                    } label: {
                        Text("Details")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AppTheme.secondaryAccent)
                    }
                }

                Chart(dailyCounts, id: \.date) { item in
                    BarMark(
                        x: .value("Day", item.label),
                        y: .value("Entries", item.count)
                    )
                    .foregroundStyle(AppTheme.accentMuted)
                    .cornerRadius(4)
                }
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
                .frame(height: 140)
            }
        }
    }

    private var recentSessionCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Recent Session")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)

                if let entry = recentEntry {
                    NavigationLink {
                        SessionDetailView(entry: entry)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(entry.timestamp, style: .date)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(AppTheme.textPrimary)
                                Text(entry.timestamp, style: .time)
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(entry.subjectiveIntensity)/10")
                                    .font(.headline.monospacedDigit())
                                    .foregroundStyle(AppTheme.accent)
                                Text("Subjective")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textTertiary)
                            }
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textTertiary)
                        }
                    }
                } else {
                    Text("No sessions logged yet. Start a live session or record a retrospective entry above.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
    }

    private var recentSymptomsCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Recent Symptom Observations")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)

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

    private var quickLinksRow: some View {
        HStack(spacing: 12) {
            NavigationLink {
                AnalyticsView()
            } label: {
                CardView {
                    HStack(spacing: 8) {
                        Image(systemName: "chart.bar")
                            .foregroundStyle(AppTheme.secondaryAccent)
                        Text("Summary")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                }
            }

            NavigationLink {
                SafetyInfoView()
            } label: {
                CardView {
                    HStack(spacing: 8) {
                        Image(systemName: "cross.case")
                            .foregroundStyle(AppTheme.caution)
                        Text("Safety Info")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                }
            }
        }
    }
}
