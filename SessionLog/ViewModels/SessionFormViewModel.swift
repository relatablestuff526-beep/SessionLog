import Foundation
import Observation

/// Manages form state and validation for creating or editing a `SessionEntry`.
@Observable
final class SessionFormViewModel {
    var timestamp: Date = Date()
    var durationText: String = ""
    var hitCountText: String = ""
    var blinkerCountText: String = ""
    var subjectiveIntensity: Int = 5
    var exposureNotes: String = ""
    var selectedSymptoms: Set<Symptom> = []
    var additionalNotes: String = ""
    var validationError: String?

    private(set) var editingEntry: SessionEntry?

    init(entry: SessionEntry? = nil) {
        if let entry {
            load(entry)
        }
    }

    var isEditing: Bool {
        editingEntry != nil
    }

    var hasSevereSymptoms: Bool {
        selectedSymptoms.contains(where: \.isSevere)
    }

    func load(_ entry: SessionEntry) {
        editingEntry = entry
        timestamp = entry.timestamp
        durationText = entry.effectiveDurationMinutes.map(String.init) ?? ""
        hitCountText = entry.hitCount.map(String.init) ?? ""
        blinkerCountText = entry.blinkerCount.map(String.init) ?? ""
        subjectiveIntensity = entry.subjectiveIntensity
        exposureNotes = entry.exposureNotes ?? ""
        selectedSymptoms = Set(entry.symptoms)
        additionalNotes = entry.additionalNotes ?? ""
        validationError = nil
    }

    func reset() {
        editingEntry = nil
        timestamp = Date()
        durationText = ""
        hitCountText = ""
        blinkerCountText = ""
        subjectiveIntensity = 5
        exposureNotes = ""
        selectedSymptoms = []
        additionalNotes = ""
        validationError = nil
    }

    func toggleSymptom(_ symptom: Symptom) {
        selectedSymptoms = Symptom.toggle(symptom, in: selectedSymptoms)
    }

    /// Validates input and returns parsed optional numeric fields.
    func validate() -> (duration: Int?, hits: Int?, blinkers: Int?)? {
        validationError = nil

        let parsedDuration: Int?
        let trimmedDuration = durationText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedDuration.isEmpty {
            parsedDuration = nil
        } else if let value = Int(trimmedDuration), value > 0, value <= 1440 {
            parsedDuration = value
        } else {
            validationError = "Duration must be a whole number between 1 and 1440 minutes."
            return nil
        }

        let parsedHits: Int?
        let trimmedHits = hitCountText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedHits.isEmpty {
            parsedHits = nil
        } else if let value = Int(trimmedHits), value >= 1, value <= 200 {
            parsedHits = value
        } else {
            validationError = "Hit count must be a whole number between 1 and 200."
            return nil
        }

        let parsedBlinkers: Int?
        let trimmedBlinkers = blinkerCountText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedBlinkers.isEmpty {
            parsedBlinkers = nil
        } else if let value = Int(trimmedBlinkers), value >= 0, value <= 200 {
            parsedBlinkers = value
        } else {
            validationError = "Blinker count must be a whole number between 0 and 200."
            return nil
        }

        guard (1...10).contains(subjectiveIntensity) else {
            validationError = "Subjective intensity must be between 1 and 10."
            return nil
        }

        return (parsedDuration, parsedHits, parsedBlinkers)
    }

    func applyChanges() -> SessionEntry? {
        guard let values = validate() else { return nil }

        let orderedSymptoms = Symptom.allCases.filter { selectedSymptoms.contains($0) }
        if let entry = editingEntry {
            entry.timestamp = timestamp
            entry.durationMinutes = values.duration
            entry.hitCount = values.hits
            entry.blinkerCount = values.blinkers
            entry.subjectiveIntensity = subjectiveIntensity
            entry.exposureNotes = exposureNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? nil : exposureNotes.trimmingCharacters(in: .whitespacesAndNewlines)
            entry.symptoms = orderedSymptoms
            entry.additionalNotes = additionalNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? nil : additionalNotes.trimmingCharacters(in: .whitespacesAndNewlines)
            entry.updatedAt = Date()
            return entry
        } else {
            return SessionEntry(
                timestamp: timestamp,
                durationMinutes: values.duration,
                hitCount: values.hits,
                blinkerCount: values.blinkers,
                subjectiveIntensity: subjectiveIntensity,
                exposureNotes: exposureNotes,
                symptoms: orderedSymptoms,
                additionalNotes: additionalNotes,
                sessionStatus: .completed
            )
        }
    }
}
