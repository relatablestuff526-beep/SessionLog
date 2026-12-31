import Foundation
import SwiftData

/// A single retrospective or live-tracked journal entry stored locally via SwiftData.
/// All new v2.0 properties have safe defaults for lightweight migration of legacy records.
@Model
final class SessionEntry {
    @Attribute(.unique) var id: UUID
    var timestamp: Date
    var durationMinutes: Int?
    var hitCount: Int?
    var blinkerCount: Int?
    /// Self-reported subjective intensity rating on a 1–10 scale.
    var subjectiveIntensity: Int
    var exposureNotes: String?
    /// Stored as raw strings for broad SwiftData compatibility.
    var symptomRawValues: [String]
    var additionalNotes: String?
    var createdAt: Date
    var updatedAt: Date

    // MARK: - Live Session v2.0 Properties (defaulted for legacy record migration)

    /// Wall-clock start timestamp for a live session. Falls back to `timestamp` for legacy records.
    var sessionStartDate: Date?
    /// Wall-clock end timestamp when a live session is completed.
    var sessionEndDate: Date?
    /// Total active elapsed duration in seconds (excluding paused intervals).
    var elapsedDuration: TimeInterval = 0
    /// Backing raw string for `SessionStatus`. Legacy records default to `.completed`.
    var sessionStatusRawValue: String = SessionStatus.completed.rawValue
    /// Wall-clock timestamp when the session was most recently paused (nil if running/completed).
    var pausedAt: Date?
    /// Total accumulated paused duration in seconds across all pause/resume cycles.
    var accumulatedPausedDuration: TimeInterval = 0

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        durationMinutes: Int? = nil,
        hitCount: Int? = nil,
        blinkerCount: Int? = nil,
        subjectiveIntensity: Int = 5,
        exposureNotes: String? = nil,
        symptoms: [Symptom] = [],
        additionalNotes: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        sessionStartDate: Date? = nil,
        sessionEndDate: Date? = nil,
        elapsedDuration: TimeInterval = 0,
        sessionStatus: SessionStatus = .completed,
        pausedAt: Date? = nil,
        accumulatedPausedDuration: TimeInterval = 0
    ) {
        self.id = id
        self.timestamp = timestamp
        self.durationMinutes = durationMinutes
        self.hitCount = hitCount.map { max(0, $0) }
        self.blinkerCount = blinkerCount.map { max(0, $0) }
        self.subjectiveIntensity = max(1, min(10, subjectiveIntensity))
        self.exposureNotes = Self.normalizedOptional(exposureNotes)
        self.symptomRawValues = Self.normalizedSymptoms(symptoms).map(\.rawValue)
        self.additionalNotes = Self.normalizedOptional(additionalNotes)
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.sessionStartDate = sessionStartDate
        self.sessionEndDate = sessionEndDate
        self.elapsedDuration = max(0, elapsedDuration)
        self.sessionStatusRawValue = sessionStatus.rawValue
        self.pausedAt = pausedAt
        self.accumulatedPausedDuration = max(0, accumulatedPausedDuration)
    }

    var sessionStatus: SessionStatus {
        get { SessionStatus(rawValue: sessionStatusRawValue) ?? .completed }
        set {
            sessionStatusRawValue = newValue.rawValue
            updatedAt = Date()
        }
    }

    var isLiveOrPaused: Bool {
        sessionStatus == .active || sessionStatus == .paused
    }

    var effectiveStartDate: Date {
        sessionStartDate ?? timestamp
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
        if elapsedDuration > 0 {
            return Self.formatElapsedDuration(elapsedDuration)
        }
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

    var effectiveDurationMinutes: Int? {
        if let minutes = durationMinutes, minutes > 0 {
            return minutes
        }
        if elapsedDuration > 0 {
            return max(1, Int((elapsedDuration / 60).rounded()))
        }
        return nil
    }

    static func formatElapsedDuration(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.down)))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%02d:%02d", minutes, secs)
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
