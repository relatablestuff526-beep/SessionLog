import Foundation

enum ExportFormat: String, CaseIterable, Identifiable {
    case json = "JSON"
    case csv = "CSV"

    var id: String { rawValue }
    var fileExtension: String { rawValue.lowercased() }
}

struct TimelineEventExportDTO: Codable, Equatable {
    let type: String
    let timestamp: String
    let detail: String?
}

struct SessionEntryExportDTO: Codable, Equatable {
    let id: String
    let timestamp: String
    let sessionStatus: String
    let sessionStartDate: String?
    let sessionEndDate: String?
    let elapsedDurationSeconds: TimeInterval
    let pausedDurationSeconds: TimeInterval
    let durationMinutes: Int?
    let hitCount: Int?
    let blinkerCount: Int?
    let subjectiveIntensity: Int
    let exposureNotes: String?
    let symptoms: [String]
    let additionalNotes: String?
    let preMood: String?
    let preStressLevel: Int?
    let preWellbeingNotes: String?
    let postMood: String?
    let postExperience: String?
    let postObservations: String?
    let environment: String?
    let generalActivity: String?
    let timelineEvents: [TimelineEventExportDTO]
    let createdAt: String
    let updatedAt: String
}

/// Formats local session entries as JSON or CSV for user-initiated export.
enum ExportService {
    private static let isoFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    static func makeJSON(from entries: [SessionEntry]) throws -> Data {
        let sorted = entries.sorted { $0.timestamp > $1.timestamp }
        let dtos = sorted.map { entry in
            SessionEntryExportDTO(
                id: entry.id.uuidString,
                timestamp: isoFormatter.string(from: entry.timestamp),
                sessionStatus: entry.sessionStatus.rawValue,
                sessionStartDate: entry.sessionStartDate.map { isoFormatter.string(from: $0) },
                sessionEndDate: entry.sessionEndDate.map { isoFormatter.string(from: $0) },
                elapsedDurationSeconds: entry.elapsedDuration,
                pausedDurationSeconds: entry.accumulatedPausedDuration,
                durationMinutes: entry.durationMinutes,
                hitCount: entry.hitCount,
                blinkerCount: entry.blinkerCount,
                subjectiveIntensity: entry.subjectiveIntensity,
                exposureNotes: entry.exposureNotes,
                symptoms: entry.symptoms.map(\.displayName),
                additionalNotes: entry.additionalNotes,
                preMood: entry.preMood,
                preStressLevel: entry.preStressLevel,
                preWellbeingNotes: entry.preWellbeingNotes,
                postMood: entry.postMood,
                postExperience: entry.postExperience,
                postObservations: entry.postObservations,
                environment: entry.environment,
                generalActivity: entry.generalActivity,
                timelineEvents: entry.sortedTimelineEvents.map {
                    TimelineEventExportDTO(
                        type: $0.eventType.rawValue,
                        timestamp: isoFormatter.string(from: $0.timestamp),
                        detail: $0.detail
                    )
                },
                createdAt: isoFormatter.string(from: entry.createdAt),
                updatedAt: isoFormatter.string(from: entry.updatedAt)
            )
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(dtos)
    }

    static func makeCSV(from entries: [SessionEntry]) -> String {
        let sorted = entries.sorted { $0.timestamp > $1.timestamp }
        var lines: [String] = [
            "id,timestamp,session_status,session_start_date,session_end_date,elapsed_duration_seconds,paused_duration_seconds,duration_minutes,hit_count,blinker_count,subjective_intensity,exposure_notes,symptoms,additional_notes,pre_mood,pre_stress_level,pre_wellbeing_notes,post_mood,post_experience,post_observations,environment,general_activity"
        ]

        for entry in sorted {
            let fields: [String] = [
                csvEscape(entry.id.uuidString),
                csvEscape(isoFormatter.string(from: entry.timestamp)),
                csvEscape(entry.sessionStatus.rawValue),
                csvEscape(entry.sessionStartDate.map { isoFormatter.string(from: $0) } ?? ""),
                csvEscape(entry.sessionEndDate.map { isoFormatter.string(from: $0) } ?? ""),
                String(format: "%.0f", entry.elapsedDuration),
                String(format: "%.0f", entry.accumulatedPausedDuration),
                entry.durationMinutes.map(String.init) ?? "",
                entry.hitCount.map(String.init) ?? "",
                entry.blinkerCount.map(String.init) ?? "",
                String(entry.subjectiveIntensity),
                csvEscape(entry.exposureNotes ?? ""),
                csvEscape(entry.symptoms.map(\.displayName).joined(separator: "; ")),
                csvEscape(entry.additionalNotes ?? ""),
                csvEscape(entry.preMood ?? ""),
                entry.preStressLevel.map(String.init) ?? "",
                csvEscape(entry.preWellbeingNotes ?? ""),
                csvEscape(entry.postMood ?? ""),
                csvEscape(entry.postExperience ?? ""),
                csvEscape(entry.postObservations ?? ""),
                csvEscape(entry.environment ?? ""),
                csvEscape(entry.generalActivity ?? "")
            ]
            lines.append(fields.joined(separator: ","))
        }

        return lines.joined(separator: "\n")
    }

    static func makeExportFile(from entries: [SessionEntry], format: ExportFormat) throws -> URL {
        let tempDir = FileManager.default.temporaryDirectory
        let fileName = "SessionLog-Export.\(format.fileExtension)"
        let url = tempDir.appendingPathComponent(fileName)

        switch format {
        case .json:
            let data = try makeJSON(from: entries)
            try data.write(to: url, options: .atomic)
        case .csv:
            let csv = makeCSV(from: entries)
            try csv.data(using: .utf8)?.write(to: url, options: .atomic)
        }
        return url
    }

    private static func csvEscape(_ value: String) -> String {
        let needsQuotes = value.contains(",") || value.contains("\"") || value.contains("\n") || value.contains("\r")
        guard needsQuotes else { return value }
        let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
        return "\"\(escaped)\""
    }
}
