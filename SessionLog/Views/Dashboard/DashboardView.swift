import Charts
import SwiftData
import SwiftUI

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SessionEntry.timestamp, order: .reverse) private var entries: [SessionEntry]
    @Query(sort: \BreakRecord.startDate, order: .reverse) private var breaks: [BreakRecord]
    @Query(sort: \WellnessEntry.timestamp, order: .reverse) private var wellnessEntries: [WellnessEntry]
    @Query(sort: \JournalNote.timestamp, order: .reverse) private var journalNotes: [JournalNote]

    @Bindable var lockManager: PrivacyLockManager
    @Bindable var liveSession: LiveSessionManager
    @Bindable var settings: AppSettingsStore
    var persistence: PersistenceService = PersistenceService()
    var onOpenSettings: () -> Void
    var onOpenInsights: () -> Void
    var onOpenHistory: () -> Void

    @State private var showRetrospectiveLogSheet = false
    @State private var showCustomizeSheet = false

    private var completedEntries: [SessionEntry] {
        AnalyticsService.completedEntries(from: entries)
    }

    private var activeBreak: BreakRecord? {
        breaks.first(where: \.isActive)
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

    private var sectionSpacing: CGFloat {
        settings.displayDensity == .compact ? 10 : AppTheme.spacingMD
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: sectionSpacing) {
                    topHeader

                    ForEach(settings.visibleWidgets) { widget in
                        widgetView(for: widget)
                    }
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
                    HStack(spacing: 12) {
                        Button {
                            showCustomizeSheet = true
                        } label: {
                            Image(systemName: "slider.horizontal.3")
                                .accessibilityLabel("Customize dashboard")
                        }
                        Button {
                            onOpenSettings()
                        } label: {
                            Image(systemName: "gearshape")
                                .accessibilityLabel("Settings")
                        }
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
            .sheet(isPresented: $showCustomizeSheet) {
                DashboardCustomizationSheet(settings: settings)
            }
        }
    }

    @ViewBuilder
    private func widgetView(for widget: DashboardWidgetKind) -> some View {
        switch widget {
        case .sessionAction:
            if liveSession.hasActiveOrPausedSession {
                activeSessionCard
            } else {
                startSessionSection
            }
        case .overviewMetrics:
            overviewMetricsRow
        case .breakStatus:
            breakStatusCard
        case .wellnessOverview:
            wellnessOverviewCard
        case .quickUtilities:
            quickUtilitiesRow
        case .weeklyChart:
            weeklyOverviewCard
        case .calendarPreview:
            calendarPreviewCard
        case .recentActivity:
            recentActivityCard
        case .symptomObservations:
            symptomObservationsCard
        case .privacyStatus:
            privacyStatusCard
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

    private var breakStatusCard: some View {
        NavigationLink {
            BreakTrackerView(persistence: persistence)
        } label: {
            CardView {
                HStack {
                    Image(systemName: "pause.circle")
                        .font(.title3)
                        .foregroundStyle(AppTheme.secondaryAccent)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(activeBreak != nil ? "Personal Break Ongoing" : "Break Tracker")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(
                            activeBreak != nil
                            ? "Duration: \(activeBreak!.formattedDuration()) • Tap to view or update"
                            : "\(breaks.count) recorded breaks • Tap to log a break"
                        )
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textTertiary)
                }
            }
        }
    }

    private var wellnessOverviewCard: some View {
        let todaysWater = wellnessEntries
            .filter { Calendar.current.isDateInToday($0.timestamp) }
            .reduce(0) { $0 + $1.hydrationCups }
        return NavigationLink {
            WellnessCenterView(settings: settings, persistence: persistence)
        } label: {
            CardView {
                HStack {
                    Image(systemName: "heart.text.square")
                        .font(.title3)
                        .foregroundStyle(settings.accentColor)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Wellness Overview")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("Hydration today: \(todaysWater) cups • \(wellnessEntries.count) check-ins • \(journalNotes.count) notes")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textTertiary)
                }
            }
        }
    }

    private var quickUtilitiesRow: some View {
        HStack(spacing: 10) {
            NavigationLink {
                ComfortToolkitView(settings: settings, persistence: persistence)
            } label: {
                quickUtilityTile(title: "Breathe", icon: "wind", color: AppTheme.secondaryAccent)
            }
            NavigationLink {
                KnowledgeCenterView()
            } label: {
                quickUtilityTile(title: "Learn", icon: "books.vertical", color: settings.accentColor)
            }
            NavigationLink {
                SafetyInfoView(settings: settings)
            } label: {
                quickUtilityTile(title: "Safety", icon: "cross.case.fill", color: AppTheme.caution)
            }
            NavigationLink {
                GlobalSearchView(settings: settings)
            } label: {
                quickUtilityTile(title: "Search", icon: "magnifyingglass", color: AppTheme.secondaryAccent)
            }
        }
    }

    private func quickUtilityTile(title: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(color)
            Text(title)
                .font(.caption2.weight(.medium))
                .foregroundStyle(AppTheme.textPrimary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous)
                .fill(AppTheme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous)
                .strokeBorder(AppTheme.separator, lineWidth: 1)
        )
    }

    private var calendarPreviewCard: some View {
        let summary = CalendarService.monthlySummary(for: Date(), from: entries, calendar: settings.calendar)
        return NavigationLink {
            CalendarView(settings: settings, liveSession: liveSession, persistence: persistence)
        } label: {
            CardView {
                HStack {
                    Image(systemName: "calendar")
                        .font(.title3)
                        .foregroundStyle(settings.accentColor)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("This Month on Calendar")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("\(summary.sessionCount) sessions across \(summary.activeDays) days")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textTertiary)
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
                    Button("Insights") {
                        onOpenInsights()
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryAccent)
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
                .frame(height: settings.dashboardLayout == .compact ? 110 : 140)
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

    private var privacyStatusCard: some View {
        NavigationLink {
            PrivacySettingsView(
                lockManager: lockManager,
                settings: settings,
                liveSession: liveSession,
                persistence: persistence
            )
        } label: {
            CardView {
                HStack(spacing: 10) {
                    Image(systemName: lockManager.isLockEnabled ? "lock.shield.fill" : "lock.shield")
                        .foregroundStyle(lockManager.isLockEnabled ? settings.accentColor : AppTheme.textSecondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Privacy Status: Local-Only")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(lockManager.isLockEnabled ? "Face ID / Passcode lock enabled • Zero tracking" : "On-device storage • Tap to configure Privacy Vault")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textTertiary)
                }
            }
        }
    }
}

private struct DashboardCustomizationSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var settings: AppSettingsStore

    var body: some View {
        NavigationStack {
            List {
                Section("Layout & Density") {
                    Picker("Dashboard Layout", selection: $settings.dashboardLayout) {
                        ForEach(DashboardLayoutStyle.allCases) { style in
                            Text(style.rawValue).tag(style)
                        }
                    }
                    Picker("Display Density", selection: $settings.displayDensity) {
                        ForEach(DisplayDensity.allCases) { density in
                            Text(density.rawValue).tag(density)
                        }
                    }
                }
                .listRowBackground(AppTheme.surface)

                Section {
                    ForEach(settings.widgetOrder) { widget in
                        HStack {
                            Image(systemName: widget.systemImage)
                                .foregroundStyle(settings.accentColor)
                                .frame(width: 22)
                            Text(widget.displayName)
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { !settings.hiddenWidgets.contains(widget) },
                                set: { _ in settings.toggleWidget(widget) }
                            ))
                            .labelsHidden()
                            .tint(settings.accentColor)
                        }
                    }
                    .onMove { source, destination in
                        settings.moveWidgets(from: source, to: destination)
                    }
                } header: {
                    Text("Widgets (Drag to Reorder)")
                }
                .listRowBackground(AppTheme.surface)
            }
            .environment(\.editMode, .constant(.active))
            .scrollContentBackground(.hidden)
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Customize Dashboard")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
