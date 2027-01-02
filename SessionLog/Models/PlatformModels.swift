import Foundation
import SwiftData

/// Standalone timestamped symptom observation, clearly distinct from medical diagnosis.
@Model
final class SymptomEntry {
    @Attribute(.unique) var id: UUID
    var timestamp: Date
    /// Raw `Symptom` identifier or `"custom"` when `customName` is used.
    var categoryRawValue: String
    var customName: String?
    /// Self-reported severity on a 1–10 scale.
    var severity: Int
    var durationMinutes: Int?
    var notes: String?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        categoryRawValue: String = Symptom.other.rawValue,
        customName: String? = nil,
        severity: Int = 4,
        durationMinutes: Int? = nil,
        notes: String? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.timestamp = timestamp
        self.categoryRawValue = categoryRawValue
        let trimmedName = customName?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.customName = (trimmedName?.isEmpty == false) ? trimmedName : nil
        self.severity = max(1, min(10, severity))
        self.durationMinutes = durationMinutes.flatMap { $0 > 0 ? $0 : nil }
        let trimmedNotes = notes?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.notes = (trimmedNotes?.isEmpty == false) ? trimmedNotes : nil
        self.createdAt = createdAt
    }

    var symptomCategory: Symptom? {
        Symptom(rawValue: categoryRawValue)
    }

    var displayName: String {
        if let customName, !customName.isEmpty {
            return customName
        }
        if categoryRawValue == "fatigue" {
            return "Fatigue"
        }
        return symptomCategory?.displayName ?? categoryRawValue.replacingOccurrences(of: "_", with: " ").capitalized
    }

    var isConcerning: Bool {
        symptomCategory?.isSevere == true || severity >= 8
    }
}

/// Revision snapshot stored inside a `JournalNote`.
struct JournalRevision: Codable, Identifiable, Equatable {
    let id: UUID
    let timestamp: Date
    let title: String
    let body: String

    init(id: UUID = UUID(), timestamp: Date = Date(), title: String, body: String) {
        self.id = id
        self.timestamp = timestamp
        self.title = title
        self.body = body
    }
}

/// Rich personal journal entry with categories, tags, pinning, and revision history.
@Model
final class JournalNote {
    @Attribute(.unique) var id: UUID
    var timestamp: Date
    var title: String
    var body: String
    var category: String
    var tagsCSV: String?
    var isPinned: Bool = false
    var attachmentDescription: String?
    var revisionHistoryJSON: String?
    var createdAt: Date
    var updatedAt: Date

    static let defaultCategories: [String] = [
        "Reflection", "Wellbeing", "Break Note", "Routine", "General"
    ]

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        title: String,
        body: String,
        category: String = "Reflection",
        tags: [String] = [],
        isPinned: Bool = false,
        attachmentDescription: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.timestamp = timestamp
        self.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        self.body = body.trimmingCharacters(in: .whitespacesAndNewlines)
        self.category = category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Reflection" : category
        self.tagsCSV = SessionEntry.encodeTags(tags)
        self.isPinned = isPinned
        let trimmedAttachment = attachmentDescription?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.attachmentDescription = (trimmedAttachment?.isEmpty == false) ? trimmedAttachment : nil
        self.revisionHistoryJSON = nil
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var tags: [String] {
        get { SessionEntry.decodeTags(tagsCSV) }
        set {
            tagsCSV = SessionEntry.encodeTags(newValue)
            updatedAt = Date()
        }
    }

    var revisions: [JournalRevision] {
        guard let json = revisionHistoryJSON, let data = json.data(using: .utf8) else { return [] }
        return (try? JSONDecoder().decode([JournalRevision].self, from: data)) ?? []
    }

    /// Saves the current title & body as a revision snapshot before applying edits.
    func recordRevisionBeforeUpdate(newTitle: String, newBody: String, at date: Date = Date()) {
        let cleanTitle = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanBody = newBody.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleanTitle != title || cleanBody != body else { return }

        var existing = revisions
        existing.append(JournalRevision(timestamp: updatedAt, title: title, body: body))
        if existing.count > 25 {
            existing = Array(existing.suffix(25))
        }
        if let data = try? JSONEncoder().encode(existing),
           let str = String(data: data, encoding: .utf8) {
            revisionHistoryJSON = str
        }
        title = cleanTitle
        body = cleanBody
        updatedAt = date
    }
}

/// Reusable user-defined tag across sessions and journal entries.
@Model
final class CustomTag {
    @Attribute(.unique) var id: UUID
    var name: String
    var category: String
    var createdAt: Date

    init(id: UUID = UUID(), name: String, category: String = "General", createdAt: Date = Date()) {
        self.id = id
        self.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        self.category = category
        self.createdAt = createdAt
    }
}

/// Neutral personal break record (no competitive streaks or pressure notifications).
@Model
final class BreakRecord {
    @Attribute(.unique) var id: UUID
    var startDate: Date
    var endDate: Date?
    var reasons: String?
    var moodObservation: String?
    var sleepObservation: String?
    var reflections: String?
    var notes: String?
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        startDate: Date = Date(),
        endDate: Date? = nil,
        reasons: String? = nil,
        moodObservation: String? = nil,
        sleepObservation: String? = nil,
        reflections: String? = nil,
        notes: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.startDate = startDate
        self.endDate = endDate
        self.reasons = Self.clean(reasons)
        self.moodObservation = Self.clean(moodObservation)
        self.sleepObservation = Self.clean(sleepObservation)
        self.reflections = Self.clean(reflections)
        self.notes = Self.clean(notes)
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var isActive: Bool { endDate == nil }

    func durationSeconds(at now: Date = Date()) -> TimeInterval {
        let end = endDate ?? now
        return max(0, end.timeIntervalSince(startDate))
    }

    func formattedDuration(at now: Date = Date()) -> String {
        let totalHours = Int(durationSeconds(at: now) / 3600)
        let days = totalHours / 24
        let hours = totalHours % 24
        if days > 0 {
            return "\(days)d \(hours)h"
        }
        return "\(max(1, hours))h"
    }

    private static func clean(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else { return nil }
        return trimmed
    }
}

/// Daily wellness check-in (mood, stress, hydration, general wellbeing notes).
@Model
final class WellnessEntry {
    @Attribute(.unique) var id: UUID
    var timestamp: Date
    var mood: String
    /// Self-reported stress rating 1–10.
    var stressLevel: Int
    /// Number of water glasses/cups logged.
    var hydrationCups: Int
    var notes: String?

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        mood: String = "Neutral",
        stressLevel: Int = 5,
        hydrationCups: Int = 0,
        notes: String? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.mood = mood.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Neutral" : mood
        self.stressLevel = max(1, min(10, stressLevel))
        self.hydrationCups = max(0, hydrationCups)
        let trimmed = notes?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.notes = (trimmed?.isEmpty == false) ? trimmed : nil
    }
}

/// Personal sleep observation record.
@Model
final class SleepEntry {
    @Attribute(.unique) var id: UUID
    var date: Date
    var durationHours: Double
    /// Self-reported restfulness rating 1–5.
    var qualityRating: Int
    var notes: String?

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        durationHours: Double = 7.5,
        qualityRating: Int = 3,
        notes: String? = nil
    ) {
        self.id = id
        self.date = date
        self.durationHours = max(0, min(24, durationHours))
        self.qualityRating = max(1, min(5, qualityRating))
        let trimmed = notes?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.notes = (trimmed?.isEmpty == false) ? trimmed : nil
    }
}

/// Persisted key-value preference record in SwiftData.
@Model
final class UserPreference {
    @Attribute(.unique) var key: String
    var value: String
    var updatedAt: Date

    init(key: String, value: String, updatedAt: Date = Date()) {
        self.key = key
        self.value = value
        self.updatedAt = updatedAt
    }
}

/// Metadata log of user-initiated backup exports.
@Model
final class BackupMetadata {
    @Attribute(.unique) var id: UUID
    var createdAt: Date
    var format: String
    var isEncrypted: Bool
    var entryCount: Int
    var fileName: String

    init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        format: String,
        isEncrypted: Bool,
        entryCount: Int,
        fileName: String
    ) {
        self.id = id
        self.createdAt = createdAt
        self.format = format
        self.isEncrypted = isEncrypted
        self.entryCount = max(0, entryCount)
        self.fileName = fileName
    }
}
