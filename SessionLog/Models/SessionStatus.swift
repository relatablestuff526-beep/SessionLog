import Foundation

/// Lifecycle state for a SessionLog session record.
enum SessionStatus: String, CaseIterable, Codable, Identifiable {
    case notStarted = "not_started"
    case active = "active"
    case paused = "paused"
    case completed = "completed"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .notStarted: return "Not Started"
        case .active: return "Active"
        case .paused: return "Paused"
        case .completed: return "Completed"
        }
    }

    var systemImage: String {
        switch self {
        case .notStarted: return "circle"
        case .active: return "record.circle"
        case .paused: return "pause.circle"
        case .completed: return "checkmark.circle"
        }
    }
}
