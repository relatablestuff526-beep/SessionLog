import Foundation
import Observation

enum DateFilterOption: String, CaseIterable, Identifiable {
    case all = "All time"
    case today = "Today"
    case last7Days = "Last 7 days"
    case last30Days = "Last 30 days"

    var id: String { rawValue }
}

enum IntensityFilterOption: String, CaseIterable, Identifiable {
    case all = "Any intensity"
    case low = "Low (1–3)"
    case moderate = "Moderate (4–7)"
    case high = "High (8–10)"

    var id: String { rawValue }

    func matches(_ intensity: Int) -> Bool {
        switch self {
        case .all: return true
        case .low: return (1...3).contains(intensity)
        case .moderate: return (4...7).contains(intensity)
        case .high: return (8...10).contains(intensity)
        }
    }
}

enum HistorySortOrder: String, CaseIterable, Identifiable {
    case newestFirst = "Newest first"
    case oldestFirst = "Oldest first"

    var id: String { rawValue }
}

/// Pure search, filter, and sort logic for the chronological session journal.
@Observable
final class HistoryViewModel {
    var searchText: String = ""
    var dateFilter: DateFilterOption = .all
    var selectedSymptomFilter: Symptom?
    var intensityFilter: IntensityFilterOption = .all
    var concerningSymptomsOnly: Bool = false
    var sortOrder: HistorySortOrder = .newestFirst

    private static let searchDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    func filteredEntries(from entries: [SessionEntry], now: Date = Date(), calendar: Calendar = .current) -> [SessionEntry] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        let filtered = entries.filter { entry in
            matchesDate(entry, now: now, calendar: calendar) &&
            matchesSymptom(entry) &&
            (!concerningSymptomsOnly || entry.hasSevereSymptoms) &&
            intensityFilter.matches(entry.subjectiveIntensity) &&
            matchesSearch(entry, query: query)
        }

        switch sortOrder {
        case .newestFirst:
            return filtered.sorted { $0.timestamp > $1.timestamp }
        case .oldestFirst:
            return filtered.sorted { $0.timestamp < $1.timestamp }
        }
    }

    func clearFilters() {
        searchText = ""
        dateFilter = .all
        selectedSymptomFilter = nil
        intensityFilter = .all
        concerningSymptomsOnly = false
    }

    var hasActiveFilters: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        dateFilter != .all ||
        selectedSymptomFilter != nil ||
        intensityFilter != .all ||
        concerningSymptomsOnly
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

        let fields: [String?] = [
            entry.exposureNotes,
            entry.additionalNotes,
            entry.preMood,
            entry.preWellbeingNotes,
            entry.postMood,
            entry.postExperience,
            entry.postObservations,
            entry.environment,
            entry.generalActivity,
            entry.tagsCSV,
            Self.searchDateFormatter.string(from: entry.timestamp)
        ]

        if fields.compactMap({ $0?.lowercased() }).contains(where: { $0.contains(query) }) {
            return true
        }
        if entry.symptoms.contains(where: { $0.displayName.lowercased().contains(query) }) {
            return true
        }
        if entry.sortedTimelineEvents.contains(where: { ($0.detail?.lowercased().contains(query)) == true }) {
            return true
        }
        return false
    }
}
