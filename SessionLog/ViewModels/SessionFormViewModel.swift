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

    // Enhanced v3.0 optional journal fields
    var preMood: String = ""
    var preStressLevel: Int = 5
    var includePreStress: Bool = false
    var preWellbeingNotes: String = ""

    var postMood: String = ""
    var postExperience: String = ""
    var postObservations: String = ""

    var environment: String = ""
    var generalActivity: String = ""

    // v3.1 reusable context tags
    var selectedTags: Set<String> = []
    var customTagInput: String = ""

    var validationError: String?

    private(set) var editingEntry: SessionEntry?

    init(entry: SessionEntry? = nil, initialDate: Date? = nil) {
        if let entry {
            load(entry)
        } else if let initialDate {
            self.timestamp = initialDate
        }
    }

    var isEditing: Bool {
        editingEntry != nil
    }

    var hasSevereSymptoms: Bool {
        selectedSymptoms.contains(where: \.isSevere)
    }

    var allOrderedTags: [String] {
        selectedTags.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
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
        preMood = entry.preMood ?? ""
        if let stress = entry.preStressLevel {
            includePreStress = true
            preStressLevel = stress
        } else {
            includePreStress = false
            preStressLevel = 5
        }
        preWellbeingNotes = entry.preWellbeingNotes ?? ""
        postMood = entry.postMood ?? ""
        postExperience = entry.postExperience ?? ""
        postObservations = entry.postObservations ?? ""
        environment = entry.environment ?? ""
        generalActivity = entry.generalActivity ?? ""
        selectedTags = Set(entry.tags)
        customTagInput = ""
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
        preMood = ""
        preStressLevel = 5
        includePreStress = false
        preWellbeingNotes = ""
        postMood = ""
        postExperience = ""
        postObservations = ""
        environment = ""
        generalActivity = ""
        selectedTags = []
        customTagInput = ""
        validationError = nil
    }

    func toggleSymptom(_ symptom: Symptom) {
        selectedSymptoms = Symptom.toggle(symptom, in: selectedSymptoms)
    }

    func toggleTag(_ tag: String) {
        let cleaned = tag.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        if let existing = selectedTags.first(where: { $0.caseInsensitiveCompare(cleaned) == .orderedSame }) {
            selectedTags.remove(existing)
        } else {
            selectedTags.insert(cleaned)
        }
    }

    func addCustomTagsFromInput() {
        let parts = customTagInput.split(separator: ",")
        for part in parts {
            let trimmed = part.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            if !selectedTags.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
                selectedTags.insert(trimmed)
            }
        }
        customTagInput = ""
    }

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

        // Allow 0 hits so live sessions completed with 0 hits can be edited and re-saved cleanly.
        let parsedHits: Int?
        let trimmedHits = hitCountText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedHits.isEmpty {
            parsedHits = nil
        } else if let value = Int(trimmedHits), value >= 0, value <= 500 {
            parsedHits = value
        } else {
            validationError = "Hit count must be a whole number between 0 and 500."
            return nil
        }

        let parsedBlinkers: Int?
        let trimmedBlinkers = blinkerCountText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedBlinkers.isEmpty {
            parsedBlinkers = nil
        } else if let value = Int(trimmedBlinkers), value >= 0, value <= 500 {
            parsedBlinkers = value
        } else {
            validationError = "Blinker count must be a whole number between 0 and 500."
            return nil
        }

        guard (1...10).contains(subjectiveIntensity) else {
            validationError = "Subjective intensity must be between 1 and 10."
            return nil
        }

        return (parsedDuration, parsedHits, parsedBlinkers)
    }

    func applyChanges() -> SessionEntry? {
        if !customTagInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            addCustomTagsFromInput()
        }
        guard let values = validate() else { return nil }

        let orderedSymptoms = Symptom.allCases.filter { selectedSymptoms.contains($0) }
        let orderedTags = allOrderedTags
        if let entry = editingEntry {
            entry.timestamp = timestamp
            entry.durationMinutes = values.duration
            entry.hitCount = values.hits
            entry.blinkerCount = values.blinkers
            entry.subjectiveIntensity = subjectiveIntensity
            entry.exposureNotes = Self.cleaned(exposureNotes)
            entry.symptoms = orderedSymptoms
            entry.additionalNotes = Self.cleaned(additionalNotes)
            entry.preMood = Self.cleaned(preMood)
            entry.preStressLevel = includePreStress ? max(1, min(10, preStressLevel)) : nil
            entry.preWellbeingNotes = Self.cleaned(preWellbeingNotes)
            entry.postMood = Self.cleaned(postMood)
            entry.postExperience = Self.cleaned(postExperience)
            entry.postObservations = Self.cleaned(postObservations)
            entry.environment = Self.cleaned(environment)
            entry.generalActivity = Self.cleaned(generalActivity)
            entry.tags = orderedTags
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
                sessionStatus: .completed,
                preMood: preMood,
                preStressLevel: includePreStress ? preStressLevel : nil,
                preWellbeingNotes: preWellbeingNotes,
                postMood: postMood,
                postExperience: postExperience,
                postObservations: postObservations,
                environment: environment,
                generalActivity: generalActivity,
                tags: orderedTags
            )
        }
    }

    private static func cleaned(_ value: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
