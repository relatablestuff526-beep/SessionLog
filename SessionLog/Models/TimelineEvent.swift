import Foundation
import SwiftData

/// Types of lifecycle events persisted in a session's chronological timeline.
enum TimelineEventType: String, CaseIterable, Codable, Identifiable {
    case started = "started"
    case paused = "paused"
    case resumed = "resumed"
    case ended = "ended"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .started: return "Session started"
        case .paused: return "Session paused"
        case .resumed: return "Session resumed"
        case .ended: return "Session ended"
        }
    }

    var systemImage: String {
        switch self {
        case .started: return "play.circle.fill"
        case .paused: return "pause.circle.fill"
        case .resumed: return "arrow.clockwise.circle.fill"
        case .ended: return "stop.circle.fill"
        }
    }
}

/// Persisted chronological event linked to a `SessionEntry`.
@Model
final class TimelineEvent {
    @Attribute(.unique) var id: UUID
    var typeRawValue: String
    var timestamp: Date
    var detail: String?
    var session: SessionEntry?

    init(
        id: UUID = UUID(),
        type: TimelineEventType,
        timestamp: Date = Date(),
        detail: String? = nil,
        session: SessionEntry? = nil
    ) {
        self.id = id
        self.typeRawValue = type.rawValue
        self.timestamp = timestamp
        self.detail = detail
        self.session = session
    }

    var eventType: TimelineEventType {
        get { TimelineEventType(rawValue: typeRawValue) ?? .started }
        set { typeRawValue = newValue.rawValue }
    }
}
