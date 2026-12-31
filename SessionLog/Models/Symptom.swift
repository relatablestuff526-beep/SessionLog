import Foundation

/// Symptoms that can be retrospectively recorded in a session entry.
enum Symptom: String, CaseIterable, Codable, Identifiable, Hashable {
    case racingHeart = "racing_heart"
    case anxiety = "anxiety"
    case dizziness = "dizziness"
    case nausea = "nausea"
    case coughing = "coughing"
    case dryMouth = "dry_mouth"
    case confusion = "confusion"
    case headache = "headache"
    case chestDiscomfort = "chest_discomfort"
    case shortnessOfBreath = "shortness_of_breath"
    case other = "other"
    case noneNoticed = "none_noticed"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .racingHeart: return "Racing heart"
        case .anxiety: return "Anxiety"
        case .dizziness: return "Dizziness"
        case .nausea: return "Nausea"
        case .coughing: return "Coughing"
        case .dryMouth: return "Dry mouth"
        case .confusion: return "Confusion"
        case .headache: return "Headache"
        case .chestDiscomfort: return "Chest discomfort"
        case .shortnessOfBreath: return "Shortness of breath"
        case .other: return "Other"
        case .noneNoticed: return "No symptoms noticed"
        }
    }

    var systemImage: String {
        switch self {
        case .racingHeart: return "heart.text.square"
        case .anxiety: return "waveform.path.ecg"
        case .dizziness: return "arrow.triangle.2.circlepath"
        case .nausea: return "drop.triangle"
        case .coughing: return "lungs"
        case .dryMouth: return "drop"
        case .confusion: return "questionmark.circle"
        case .headache: return "bolt.circle"
        case .chestDiscomfort: return "exclamationmark.triangle"
        case .shortnessOfBreath: return "wind"
        case .other: return "ellipsis.circle"
        case .noneNoticed: return "checkmark.circle"
        }
    }

    /// Symptoms that warrant a calm informational reminder to seek medical guidance.
    var isSevere: Bool {
        switch self {
        case .racingHeart, .chestDiscomfort, .shortnessOfBreath, .confusion:
            return true
        default:
            return false
        }
    }

    /// Applies mutually exclusive selection logic for `noneNoticed`.
    static func toggle(_ symptom: Symptom, in current: Set<Symptom>) -> Set<Symptom> {
        var updated = current
        if symptom == .noneNoticed {
            if updated.contains(.noneNoticed) {
                updated.remove(.noneNoticed)
            } else {
                updated = [.noneNoticed]
            }
        } else {
            updated.remove(.noneNoticed)
            if updated.contains(symptom) {
                updated.remove(symptom)
            } else {
                updated.insert(symptom)
            }
        }
        return updated
    }
}
