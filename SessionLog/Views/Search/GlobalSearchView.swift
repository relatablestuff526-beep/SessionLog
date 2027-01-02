import SwiftData
import SwiftUI

struct GlobalSearchView: View {
    @Query(sort: \SessionEntry.timestamp, order: .reverse) private var sessions: [SessionEntry]
    @Query(sort: \JournalNote.timestamp, order: .reverse) private var notes: [JournalNote]
    @Query(sort: \SymptomEntry.timestamp, order: .reverse) private var symptoms: [SymptomEntry]
    @Query(sort: \BreakRecord.startDate, order: .reverse) private var breaks: [BreakRecord]
    @Bindable var settings: AppSettingsStore

    @State private var query = ""
    @State private var selectedScope: SearchScope = .all
    @State private var newestFirst = true

    private var results: [SearchResultItem] {
        GlobalSearchService.search(
            query: query,
            scope: selectedScope,
            newestFirst: newestFirst,
            sessions: sessions,
            notes: notes,
            symptoms: symptoms,
            breaks: breaks
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(SearchScope.allCases) { scope in
                            Button {
                                selectedScope = scope
                            } label: {
                                Text(scope.rawValue)
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule(style: .continuous)
                                            .fill(selectedScope == scope ? AppTheme.accentMuted : AppTheme.surface)
                                    )
                                    .foregroundStyle(selectedScope == scope ? AppTheme.accent : AppTheme.textSecondary)
                            }
                        }
                    }
                }

                if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    if !settings.savedSearches.isEmpty {
                        CardView {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Saved Searches")
                                    .font(.headline)
                                    .foregroundStyle(AppTheme.textPrimary)
                                FlowLayout(spacing: 8) {
                                    ForEach(settings.savedSearches, id: \.self) { saved in
                                        HStack(spacing: 4) {
                                            Button(saved) {
                                                query = saved
                                            }
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.textPrimary)
                                            Button {
                                                settings.removeSavedSearch(saved)
                                            } label: {
                                                Image(systemName: "xmark")
                                                    .font(.system(size: 9))
                                                    .foregroundStyle(AppTheme.textTertiary)
                                            }
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(AppTheme.surfaceElevated, in: Capsule())
                                    }
                                }
                            }
                        }
                    } else {
                        CardView {
                            Text("Search across sessions, journal notes, symptoms, tags, break records, timeline events, and educational articles.")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }
                } else {
                    HStack {
                        Text("\(results.count) \(results.count == 1 ? "result" : "results")")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                        Spacer()
                        Button("Save Search") {
                            settings.addSavedSearch(query)
                        }
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.accent)
                    }

                    if results.isEmpty {
                        CardView {
                            Text("No matching local records found.")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    } else {
                        ForEach(results) { item in
                            CardView {
                                HStack(alignment: .top, spacing: 10) {
                                    Image(systemName: item.systemImage)
                                        .foregroundStyle(AppTheme.secondaryAccent)
                                        .frame(width: 22)
                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack {
                                            Text(item.scope.rawValue.uppercased())
                                                .font(.caption2.weight(.semibold))
                                                .foregroundStyle(AppTheme.textTertiary)
                                            Spacer()
                                            if let date = item.date {
                                                Text(date.formatted(date: .abbreviated, time: .omitted))
                                                    .font(.caption2)
                                                    .foregroundStyle(AppTheme.textTertiary)
                                            }
                                        }
                                        Text(item.title)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(AppTheme.textPrimary)
                                        Text(item.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.textSecondary)
                                            .lineLimit(2)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(AppTheme.screenPadding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Search")
        .searchable(text: $query, prompt: "Search all local records")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    newestFirst.toggle()
                } label: {
                    Image(systemName: newestFirst ? "arrow.down" : "arrow.up")
                        .accessibilityLabel("Toggle sort order")
                }
            }
        }
    }
}
