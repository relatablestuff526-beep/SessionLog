import Foundation
import SwiftData

/// A single retrospective or live-tracked journal entry stored locally via SwiftData.
/// All v2.0, v3.0, and v3.1 properties are optional or defaulted for non-destructive lightweight migration.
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

    var sessionStartDate: Date?
    var sessionEndDate: Date?
    var elapsedDuration: TimeInterval = 0
    var sessionStatusRawValue: String = SessionStatus.completed.rawValue
    var pausedAt: Date?
    var accumulatedPausedDuration: TimeInterval = 0

    // MARK: - Enhanced Journal v3.0 Properties (all optional for safe migration)

    var preMood: String?
    var preStressLevel: Int?
    var preWellbeingNotes: String?

    var postMood: String?
    var postExperience: String?
    var postObservations: String?

    var environment: String?
    var generalActivity: String?

    // MARK: - Context Tags v3.1 Property (optional string for safe lightweight migration)

    var tagsCSV: String?

    @Relationship(deleteRule: .cascade, inverse: \TimelineEvent.session)
    var timelineEvents: [TimelineEvent]? = []

    /// Suggested neutral context tags for quick selection.
    static let suggestedTags: [String] = [
        "Morning", "Evening", "Solo", "Social", "Indoors", "Outdoors", "Quiet", "Rest"
    ]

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
        accumulatedPausedDuration: TimeInterval = 0,
        preMood: String? = nil,
        preStressLevel: Int? = nil,
        preWellbeingNotes: String? = nil,
        postMood: String? = nil,
        postExperience: String? = nil,
        postObservations: String? = nil,
        environment: String? = nil,
        generalActivity: String? = nil,
        tags: [String] = []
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
        self.preMood = Self.normalizedOptional(preMood)
        self.preStressLevel = preStressLevel.map { max(1, min(10, $0)) }
        self.preWellbeingNotes = Self.normalizedOptional(preWellbeingNotes)
        self.postMood = Self.normalizedOptional(postMood)
        self.postExperience = Self.normalizedOptional(postExperience)
        self.postObservations = Self.normalizedOptional(postObservations)
        self.environment = Self.normalizedOptional(environment)
        self.generalActivity = Self.normalizedOptional(generalActivity)
        self.tagsCSV = Self.encodeTags(tags)
        self.timelineEvents = []
    }

    var tags: [String] {
        get { Self.decodeTags(tagsCSV) }
        set {
            tagsCSV = Self.encodeTags(newValue)
            updatedAt = Date()
        }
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

    var sortedTimelineEvents: [TimelineEvent] {
        (timelineEvents ?? []).sorted {
            if $0.timestamp != $1.timestamp {
                return $0.timestamp < $1.timestamp
            }
            return $0.id.uuidString < $1.id.uuidString
        }
    }

    var hasEnhancedContext: Bool {
        preMood != nil || preStressLevel != nil || preWellbeingNotes != nil ||
        postMood != nil || postExperience != nil || postObservations != nil ||
        environment != nil || generalActivity != nil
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

    var effectiveDurationSeconds: TimeInterval {
        if elapsedDuration > 0 {
            return elapsedDuration
        }
        if let minutes = durationMinutes, minutes > 0 {
            return TimeInterval(minutes * 60)
        }
        return 0
    }

    /// Generates a neutral plain-text summary suitable for sharing or discussing with a clinician.
    func formattedShareSummary() -> String {
        var lines: [String] = []
        lines.append("SessionLog Entry Summary")
        lines.append("Date: \(timestamp.formatted(date: .abbreviated, time: .omitted))")
        lines.append("Start: \(effectiveStartDate.formatted(date: .omitted, time: .shortened))")
        if let end = sessionEndDate {
            lines.append("End: \(end.formatted(date: .omitted, time: .shortened))")
        }
        if let duration = formattedDuration {
            lines.append("Duration: \(duration)")
        }
        if accumulatedPausedDuration > 0 {
            lines.append("Paused: \(Self.formatElapsedDuration(accumulatedPausedDuration))")
        }
        lines.append("Subjective Intensity: \(subjectiveIntensity)/10 (self-reported)")
        if let hits = hitCount {
            lines.append("Recorded Hits: \(hits)")
        }
        if let blinkers = blinkerCount, blinkers > 0 {
            lines.append("Recorded Blinkers: \(blinkers)")
        }
        if !symptoms.isEmpty {
            lines.append("Recorded Symptoms: \(symptoms.map(\.displayName).joined(separator: ", "))")
        }
        if !tags.isEmpty {
            lines.append("Tags: \(tags.joined(separator: ", "))")
        }
        if let preMood { lines.append("Before Mood: \(preMood)") }
        if let preStressLevel { lines.append("Before Stress: \(preStressLevel)/10") }
        if let postMood { lines.append("After Mood: \(postMood)") }
        if let environment { lines.append("Environment: \(environment)") }
        if let generalActivity { lines.append("Activity: \(generalActivity)") }
        if let exposureNotes { lines.append("Exposure Notes: \(exposureNotes)") }
        if let additionalNotes { lines.append("Notes: \(additionalNotes)") }
        lines.append("")
        lines.append("Note: Self-reported retrospective observations only. Not medical measurements or diagnoses.")
        return lines.joined(separator: "\n")
    }

    static func formatElapsedDuration(_ seconds: TimeInterval, showTenths: Bool = false) -> String {
        let clamped = max(0, seconds)
        let total = Int(clamped.rounded(.down))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        let tenths = Int((clamped - Double(total)) * 10) % 10

        if hours > 0 {
            return showTenths
                ? String(format: "%d:%02d:%02d.%d", hours, minutes, secs, tenths)
                : String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return showTenths
            ? String(format: "%02d:%02d.%d", minutes, secs, tenths)
            : String(format: "%02d:%02d", minutes, secs)
    }

    static func decodeTags(_ csv: String?) -> [String] {
        guard let csv, !csv.isEmpty else { return [] }
        var seen: Set<String> = []
        var result: [String] = []
        for raw in csv.split(separator: ",") {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            let key = trimmed.lowercased()
            if seen.insert(key).inserted {
                result.append(trimmed)
            }
        }
        return result
    }

    static func encodeTags(_ tags: [String]) -> String? {
        var seen: Set<String> = []
        var cleaned: [String] = []
        for tag in tags {
            let sanitized = tag
                .replacingOccurrences(of: ",", with: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !sanitized.isEmpty else { continue }
            let key = sanitized.lowercased()
            if seen.insert(key).inserted {
                cleaned.append(sanitized)
            }
        }
        return cleaned.isEmpty ? nil : cleaned.joined(separator: ",")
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
