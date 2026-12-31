import Foundation
import SwiftData

/// A single retrospective journal entry stored locally via SwiftData.
@Model
final class SessionEntry {
    @Attribute(.unique) var id: UUID
    var timestamp: Date
    var durationMinutes: Int?
    var hitCount: Int?
    /// Self-reported subjective intensity rating on a 1–10 scale.
    var subjectiveIntensity: Int
    var exposureNotes: String?
    /// Stored as raw strings for broad SwiftData compatibility.
    var symptomRawValues: [String]
    var additionalNotes: String?
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        durationMinutes: Int? = nil,
        hitCount: Int? = nil,
        subjectiveIntensity: Int = 5,
        exposureNotes: String? = nil,
        symptoms: [Symptom] = [],
        additionalNotes: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.timestamp = timestamp
        self.durationMinutes = durationMinutes
        self.hitCount = hitCount
        self.subjectiveIntensity = max(1, min(10, subjectiveIntensity))
        self.exposureNotes = Self.normalizedOptional(exposureNotes)
        self.symptomRawValues = Self.normalizedSymptoms(symptoms).map(\.rawValue)
        self.additionalNotes = Self.normalizedOptional(additionalNotes)
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var symptoms: [Symptom] {
        get {
            symptomRawValues.compactMap { Symptom(rawValue: $0) }
        }
        set {
            symptomRawValues = Self.normalizedSymptoms(newValue).map(\.rawValue)
            updatedAt = Date()
        }
    }

    var hasSevereSymptoms: Bool {
        symptoms.contains(where: \.isSevere)
    }

    var formattedDuration: String? {
        guard let minutes = durationMinutes, minutes > 0 else { return nil }
        if minutes < 60 {
            return "\(minutes) min"
        }
        let hours = minutes / 60
        let remaining = minutes % 60
        if remaining == 0 {
            return "\(hours) hr"
        }
        return "\(hours) hr \(remaining) min"
    }

    private static func normalizedOptional(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }

    private static func normalizedSymptoms(_ symptoms: [Symptom]) -> [Symptom] {
        let unique = Set(symptoms)
        if unique.contains(.noneNoticed) {
            return [.noneNoticed]
        }
        return Symptom.allCases.filter { unique.contains($0) }
    }
}
