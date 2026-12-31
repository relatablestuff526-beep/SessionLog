import Foundation
import Observation

enum DateFilterOption: String, CaseIterable, Identifiable {
    case all = "All time"
    case today = "Today"
    case last7Days = "Last 7 days"
    case last30Days = "Last 30 days"

    var id: String { rawValue }
}

/// Pure search and filter logic for the chronological session journal.
@Observable
final class HistoryViewModel {
    var searchText: String = ""
    var dateFilter: DateFilterOption = .all
    var selectedSymptomFilter: Symptom?

    func filteredEntries(from entries: [SessionEntry], now: Date = Date(), calendar: Calendar = .current) -> [SessionEntry] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return entries
            .filter { entry in
                matchesDate(entry, now: now, calendar: calendar) &&
                matchesSymptom(entry) &&
                matchesSearch(entry, query: query)
            }
            .sorted { $0.timestamp > $1.timestamp }
    }

    func clearFilters() {
        searchText = ""
        dateFilter = .all
        selectedSymptomFilter = nil
    }

    var hasActiveFilters: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        dateFilter != .all ||
        selectedSymptomFilter != nil
    }

    private func matchesDate(_ entry: SessionEntry, now: Date, calendar: Calendar) -> Bool {
        switch dateFilter {
        case .all:
            return true
        case .today:
            return calendar.isDate(entry.timestamp, inSameDayAs: now)
        case .last7Days:
            guard let cutoff = calendar.date(byAdding: .day, value: -7, to: now) else { return true }
            return entry.timestamp >= cutoff
        case .last30Days:
            guard let cutoff = calendar.date(byAdding: .day, value: -30, to: now) else { return true }
            return entry.timestamp >= cutoff
        }
    }

    private func matchesSymptom(_ entry: SessionEntry) -> Bool {
        guard let symptom = selectedSymptomFilter else { return true }
        return entry.symptoms.contains(symptom)
    }

    private func matchesSearch(_ entry: SessionEntry, query: String) -> Bool {
        guard !query.isEmpty else { return true }
        if let exposure = entry.exposureNotes?.lowercased(), exposure.contains(query) {
            return true
        }
        if let notes = entry.additionalNotes?.lowercased(), notes.contains(query) {
            return true
        }
        if entry.symptoms.contains(where: { $0.displayName.lowercased().contains(query) }) {
            return true
        }
        return false
    }
}
