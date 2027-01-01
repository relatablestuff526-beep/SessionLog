import SwiftData
import SwiftUI

struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SessionEntry.timestamp, order: .reverse) private var entries: [SessionEntry]
    @State private var viewModel = HistoryViewModel()
    @State private var entryToDelete: SessionEntry?

    private var filteredEntries: [SessionEntry] {
        viewModel.filteredEntries(from: AnalyticsService.completedEntries(from: entries))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                filterBar

                if filteredEntries.isEmpty {
                    ContentUnavailableView(
                        viewModel.hasActiveFilters ? "No Matching Entries" : "No Sessions Recorded",
                        systemImage: "clock.arrow.circlepath",
                        description: Text(
                            viewModel.hasActiveFilters
                            ? "Try adjusting your search or filters."
                            : "Completed sessions will appear here in chronological order."
                        )
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(filteredEntries) { entry in
                            NavigationLink {
                                SessionDetailView(entry: entry)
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
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                }
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("History")
            .searchable(text: $viewModel.searchText, prompt: "Search notes, date, or symptoms")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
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
                }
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
                        try? modelContext.save()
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

    private func filterChip(title: String, systemImage: String, active: Bool) -> some View {
        HStack(spacing: 5) {
            Image(systemName: systemImage)
                .font(.caption)
            Text(title)
                .font(.caption.weight(.medium))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .foregroundStyle(active ? AppTheme.textPrimary : AppTheme.textSecondary)
        .background(
            Capsule(style: .continuous)
                .fill(active ? AppTheme.accentMuted : AppTheme.surface)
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
