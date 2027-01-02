import SwiftData
import SwiftUI

struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SessionEntry.timestamp, order: .reverse) private var entries: [SessionEntry]
    var liveSession: LiveSessionManager?
    var persistence: PersistenceService = PersistenceService()

    @State private var viewModel = HistoryViewModel()
    @State private var entryToDelete: SessionEntry?
    @State private var showLogSheet = false

    private var inProgressEntries: [SessionEntry] {
        entries.filter(\.isLiveOrPaused)
    }

    private var filteredEntries: [SessionEntry] {
        viewModel.filteredEntries(from: AnalyticsService.completedEntries(from: entries))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                filterBar

                if filteredEntries.isEmpty && inProgressEntries.isEmpty {
                    ContentUnavailableView(
                        viewModel.hasActiveFilters ? "No Matching Entries" : "No Sessions Recorded",
                        systemImage: "clock.arrow.circlepath",
                        description: Text(
                            viewModel.hasActiveFilters
                            ? "Try adjusting your search or filters."
                            : "Tap + to log a session, or start a live session from Home."
                        )
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        if !inProgressEntries.isEmpty && !viewModel.hasActiveFilters {
                            Section("In Progress") {
                                ForEach(inProgressEntries) { entry in
                                    Button {
                                        if let liveSession {
                                            liveSession.restoreActiveSession(in: modelContext)
                                            liveSession.isPresentingActiveSession = true
                                        }
                                    } label: {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 3) {
                                                HStack(spacing: 6) {
                                                    Circle()
                                                        .fill(entry.sessionStatus == .active ? AppTheme.accent : AppTheme.secondaryAccent)
                                                        .frame(width: 7, height: 7)
                                                    Text(entry.sessionStatus.displayName)
                                                        .font(.subheadline.weight(.semibold))
                                                        .foregroundStyle(AppTheme.textPrimary)
                                                }
                                                Text("Started \(entry.effectiveStartDate.formatted(date: .abbreviated, time: .shortened))")
                                                    .font(.caption)
                                                    .foregroundStyle(AppTheme.textSecondary)
                                            }
                                            Spacer()
                                            Image(systemName: "arrow.up.right.circle")
                                                .foregroundStyle(AppTheme.accent)
                                        }
                                        .padding(.vertical, 2)
                                    }
                                    .listRowBackground(AppTheme.surfaceElevated)
                                }
                            }
                        }

                        if !filteredEntries.isEmpty {
                            Section {
                                ForEach(filteredEntries) { entry in
                                    NavigationLink {
                                        SessionDetailView(entry: entry, persistence: persistence)
                                    } label: {
                                        HistoryRowView(entry: entry)
                                    }
                                    .listRowBackground(AppTheme.surface)
                                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                        Button(role: .destructive) {
                                            entryToDelete = entry
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                }
                            } header: {
                                if !inProgressEntries.isEmpty && !viewModel.hasActiveFilters {
                                    Text("Completed Sessions")
                                }
                            }
                        } else if viewModel.hasActiveFilters {
                            ContentUnavailableView(
                                "No Matching Entries",
                                systemImage: "line.3.horizontal.decrease.circle",
                                description: Text("Try adjusting your search or filters.")
                            )
                            .listRowBackground(Color.clear)
                        }
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                }
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("History")
            .searchable(text: $viewModel.searchText, prompt: "Search notes, tags, date, or symptoms")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        Menu {
                            ForEach(HistorySortOrder.allCases) { order in
                                Button {
                                    viewModel.sortOrder = order
                                } label: {
                                    if viewModel.sortOrder == order {
                                        Label(order.rawValue, systemImage: "checkmark")
                                    } else {
                                        Text(order.rawValue)
                                    }
                                }
                            }
                        } label: {
                            Image(systemName: "arrow.up.arrow.down")
                                .accessibilityLabel("Sort entries")
                        }

                        Button {
                            showLogSheet = true
                        } label: {
                            Image(systemName: "plus")
                                .accessibilityLabel("Log a session")
                        }
                    }
                }
            }
            .sheet(isPresented: $showLogSheet) {
                LogSessionView(
                    liveSession: liveSession,
                    persistence: persistence,
                    isPresentedModally: true
                )
            }
            .confirmationDialog(
                "Delete this session entry?",
                isPresented: Binding(
                    get: { entryToDelete != nil },
                    set: { if !$0 { entryToDelete = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    if let entry = entryToDelete {
                        modelContext.delete(entry)
                        persistence.save(modelContext, action: "delete session")
                        entryToDelete = nil
                    }
                }
                Button("Cancel", role: .cancel) {
                    entryToDelete = nil
                }
            } message: {
                Text("This entry and its timeline will be permanently removed from your device.")
            }
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Menu {
                    ForEach(DateFilterOption.allCases) { option in
                        Button {
                            viewModel.dateFilter = option
                        } label: {
                            if viewModel.dateFilter == option {
                                Label(option.rawValue, systemImage: "checkmark")
                            } else {
                                Text(option.rawValue)
                            }
                        }
                    }
                } label: {
                    filterChip(
                        title: viewModel.dateFilter.rawValue,
                        systemImage: "calendar",
                        active: viewModel.dateFilter != .all
                    )
                }

                Menu {
                    ForEach(IntensityFilterOption.allCases) { option in
                        Button {
                            viewModel.intensityFilter = option
                        } label: {
                            if viewModel.intensityFilter == option {
                                Label(option.rawValue, systemImage: "checkmark")
                            } else {
                                Text(option.rawValue)
                            }
                        }
                    }
                } label: {
                    filterChip(
                        title: viewModel.intensityFilter.rawValue,
                        systemImage: "slider.horizontal.3",
                        active: viewModel.intensityFilter != .all
                    )
                }

                Menu {
                    Button("All symptoms") {
                        viewModel.selectedSymptomFilter = nil
                    }
                    Divider()
                    ForEach(Symptom.allCases) { symptom in
                        Button {
                            viewModel.selectedSymptomFilter = symptom
                        } label: {
                            if viewModel.selectedSymptomFilter == symptom {
                                Label(symptom.displayName, systemImage: "checkmark")
                            } else {
                                Text(symptom.displayName)
                            }
                        }
                    }
                } label: {
                    filterChip(
                        title: viewModel.selectedSymptomFilter?.displayName ?? "Symptom",
                        systemImage: "line.3.horizontal.decrease.circle",
                        active: viewModel.selectedSymptomFilter != nil
                    )
                }

                Button {
                    viewModel.concerningSymptomsOnly.toggle()
                } label: {
                    filterChip(
                        title: "Concerning",
                        systemImage: "exclamationmark.triangle",
                        active: viewModel.concerningSymptomsOnly,
                        activeBackground: AppTheme.cautionMuted,
                        activeForeground: AppTheme.caution
                    )
                }

                if viewModel.hasActiveFilters {
                    Button {
                        viewModel.clearFilters()
                    } label: {
                        Text("Clear")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AppTheme.secondaryAccent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                    }
                }
            }
            .padding(.horizontal, AppTheme.screenPadding)
            .padding(.vertical, 8)
        }
    }

    private func filterChip(
        title: String,
        systemImage: String,
        active: Bool,
        activeBackground: Color = AppTheme.accentMuted,
        activeForeground: Color = AppTheme.textPrimary
    ) -> some View {
        HStack(spacing: 5) {
            Image(systemName: systemImage)
                .font(.caption)
            Text(title)
                .font(.caption.weight(.medium))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .foregroundStyle(active ? activeForeground : AppTheme.textSecondary)
        .background(
            Capsule(style: .continuous)
                .fill(active ? activeBackground : AppTheme.surface)
        )
    }
}

private struct HistoryRowView: View {
    let entry: SessionEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.timestamp, style: .date)
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(entry.effectiveStartDate, style: .time)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                Text("Intensity \(entry.subjectiveIntensity)/10")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(AppTheme.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppTheme.accentMuted, in: Capsule())
            }

            HStack(spacing: 12) {
                if let duration = entry.formattedDuration {
                    Label(duration, systemImage: "clock")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                if let hits = entry.hitCount {
                    Label("\(hits) \(hits == 1 ? "hit" : "hits")", systemImage: "number")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                if let blinkers = entry.blinkerCount, blinkers > 0 {
                    Label("\(blinkers) \(blinkers == 1 ? "blinker" : "blinkers")", systemImage: "timer")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryAccent)
                }
            }

            if !entry.tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(entry.tags, id: \.self) { tag in
                            Text(tag)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(AppTheme.secondaryAccent)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(AppTheme.secondaryAccentMuted, in: Capsule())
                        }
                    }
                }
            }

            if !entry.symptoms.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(entry.symptoms.prefix(4)) { symptom in
                            SymptomBadge(symptom: symptom, compact: true)
                        }
                        if entry.symptoms.count > 4 {
                            Text("+\(entry.symptoms.count - 4)")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.textTertiary)
                        }
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}
