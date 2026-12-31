import Charts
import SwiftData
import SwiftUI

struct DashboardView: View {
    @Query(sort: \SessionEntry.timestamp, order: .reverse) private var entries: [SessionEntry]
    @Bindable var lockManager: PrivacyLockManager
    var onLogSessionTapped: () -> Void

    private var todayCount: Int {
        AnalyticsService.sessionsToday(from: entries)
    }

    private var recentEntry: SessionEntry? {
        entries.first
    }

    private var recentSymptoms: [Symptom] {
        AnalyticsService.recentSymptomObservations(from: entries, limit: 6)
    }

    private var dailyCounts: [(label: String, date: Date, count: Int)] {
        AnalyticsService.dailyCountsForCurrentWeek(from: entries)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    welcomeHeader

                    Button {
                        onLogSessionTapped()
                    } label: {
                        Label("Log Session", systemImage: "plus.circle.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous)
                                    .fill(AppTheme.accent)
                            )
                            .foregroundStyle(Color.white)
                    }
                    .accessibilityLabel("Log a new session")

                    HStack(spacing: 12) {
                        StatCard(
                            title: "Today's Sessions",
                            value: "\(todayCount)",
                            systemImage: "calendar",
                            accent: AppTheme.accent
                        )
                        StatCard(
                            title: "Total Entries",
                            value: "\(entries.count)",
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
            Text("Private, local-first retrospective journal")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 4)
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
                    Text("No sessions logged yet. Use the button above to record a retrospective entry.")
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
