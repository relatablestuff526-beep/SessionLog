import Foundation
import SwiftData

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

struct ImportSummary: Equatable {
    let importedCount: Int
    let skippedDuplicateCount: Int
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
    let tags: [String]
    let timelineEvents: [TimelineEventExportDTO]
    let createdAt: String
    let updatedAt: String

    enum CodingKeys: String, CodingKey {
        case id, timestamp, sessionStatus, sessionStartDate, sessionEndDate
        case elapsedDurationSeconds, pausedDurationSeconds, durationMinutes
        case hitCount, blinkerCount, subjectiveIntensity, exposureNotes
        case symptoms, additionalNotes, preMood, preStressLevel, preWellbeingNotes
        case postMood, postExperience, postObservations, environment, generalActivity
        case tags, timelineEvents, createdAt, updatedAt
    }

    init(
        id: String,
        timestamp: String,
        sessionStatus: String,
        sessionStartDate: String?,
        sessionEndDate: String?,
        elapsedDurationSeconds: TimeInterval,
        pausedDurationSeconds: TimeInterval,
        durationMinutes: Int?,
        hitCount: Int?,
        blinkerCount: Int?,
        subjectiveIntensity: Int,
        exposureNotes: String?,
        symptoms: [String],
        additionalNotes: String?,
        preMood: String?,
        preStressLevel: Int?,
        preWellbeingNotes: String?,
        postMood: String?,
        postExperience: String?,
        postObservations: String?,
        environment: String?,
        generalActivity: String?,
        tags: [String] = [],
        timelineEvents: [TimelineEventExportDTO] = [],
        createdAt: String,
        updatedAt: String
    ) {
        self.id = id
        self.timestamp = timestamp
        self.sessionStatus = sessionStatus
        self.sessionStartDate = sessionStartDate
        self.sessionEndDate = sessionEndDate
        self.elapsedDurationSeconds = elapsedDurationSeconds
        self.pausedDurationSeconds = pausedDurationSeconds
        self.durationMinutes = durationMinutes
        self.hitCount = hitCount
        self.blinkerCount = blinkerCount
        self.subjectiveIntensity = subjectiveIntensity
        self.exposureNotes = exposureNotes
        self.symptoms = symptoms
        self.additionalNotes = additionalNotes
        self.preMood = preMood
        self.preStressLevel = preStressLevel
        self.preWellbeingNotes = preWellbeingNotes
        self.postMood = postMood
        self.postExperience = postExperience
        self.postObservations = postObservations
        self.environment = environment
        self.generalActivity = generalActivity
        self.tags = tags
        self.timelineEvents = timelineEvents
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// Backward-compatible decoder supporting v1.0, v2.0, v3.0, and v3.1 JSON backups.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        timestamp = try c.decode(String.self, forKey: .timestamp)
        sessionStatus = try c.decodeIfPresent(String.self, forKey: .sessionStatus) ?? SessionStatus.completed.rawValue
        sessionStartDate = try c.decodeIfPresent(String.self, forKey: .sessionStartDate)
        sessionEndDate = try c.decodeIfPresent(String.self, forKey: .sessionEndDate)
        elapsedDurationSeconds = try c.decodeIfPresent(TimeInterval.self, forKey: .elapsedDurationSeconds) ?? 0
        pausedDurationSeconds = try c.decodeIfPresent(TimeInterval.self, forKey: .pausedDurationSeconds) ?? 0
        durationMinutes = try c.decodeIfPresent(Int.self, forKey: .durationMinutes)
        hitCount = try c.decodeIfPresent(Int.self, forKey: .hitCount)
        blinkerCount = try c.decodeIfPresent(Int.self, forKey: .blinkerCount)
        subjectiveIntensity = try c.decodeIfPresent(Int.self, forKey: .subjectiveIntensity) ?? 5
        exposureNotes = try c.decodeIfPresent(String.self, forKey: .exposureNotes)
        symptoms = try c.decodeIfPresent([String].self, forKey: .symptoms) ?? []
        additionalNotes = try c.decodeIfPresent(String.self, forKey: .additionalNotes)
        preMood = try c.decodeIfPresent(String.self, forKey: .preMood)
        preStressLevel = try c.decodeIfPresent(Int.self, forKey: .preStressLevel)
        preWellbeingNotes = try c.decodeIfPresent(String.self, forKey: .preWellbeingNotes)
        postMood = try c.decodeIfPresent(String.self, forKey: .postMood)
        postExperience = try c.decodeIfPresent(String.self, forKey: .postExperience)
        postObservations = try c.decodeIfPresent(String.self, forKey: .postObservations)
        environment = try c.decodeIfPresent(String.self, forKey: .environment)
        generalActivity = try c.decodeIfPresent(String.self, forKey: .generalActivity)
        tags = try c.decodeIfPresent([String].self, forKey: .tags) ?? []
        timelineEvents = try c.decodeIfPresent([TimelineEventExportDTO].self, forKey: .timelineEvents) ?? []
        createdAt = try c.decodeIfPresent(String.self, forKey: .createdAt) ?? timestamp
        updatedAt = try c.decodeIfPresent(String.self, forKey: .updatedAt) ?? timestamp
    }
}

/// Formats and restores local session entries as JSON or CSV.
enum ExportService {
    private static let isoFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let fallbackISOFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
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
                tags: entry.tags,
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
            "id,timestamp,session_status,session_start_date,session_end_date,elapsed_duration_seconds,paused_duration_seconds,duration_minutes,hit_count,blinker_count,subjective_intensity,exposure_notes,symptoms,additional_notes,pre_mood,pre_stress_level,pre_wellbeing_notes,post_mood,post_experience,post_observations,environment,general_activity,tags"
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
                csvEscape(entry.generalActivity ?? ""),
                csvEscape(entry.tags.joined(separator: "; "))
            ]
            lines.append(fields.joined(separator: ","))
        }

        return lines.joined(separator: "\n")
    }

    /// Restores entries from a JSON backup into SwiftData, skipping existing UUIDs.
    @discardableResult
    static func importJSON(
        from data: Data,
        into context: ModelContext
    ) throws -> ImportSummary {
        let dtos = try JSONDecoder().decode([SessionEntryExportDTO].self, from: data)
        let existingEntries = try context.fetch(FetchDescriptor<SessionEntry>())
        var existingIDs = Set(existingEntries.map(\.id))

        var imported = 0
        var skipped = 0

        for dto in dtos {
            let entryID = UUID(uuidString: dto.id) ?? UUID()
            if existingIDs.contains(entryID) {
                skipped += 1
                continue
            }

            guard let timestamp = parseDate(dto.timestamp) else {
                skipped += 1
                continue
            }

            let symptoms: [Symptom] = dto.symptoms.compactMap { name in
                Symptom.allCases.first { $0.displayName.caseInsensitiveCompare(name) == .orderedSame || $0.rawValue == name }
            }

            let status = SessionStatus(rawValue: dto.sessionStatus) ?? .completed
            let entry = SessionEntry(
                id: entryID,
                timestamp: timestamp,
                durationMinutes: dto.durationMinutes,
                hitCount: dto.hitCount,
                blinkerCount: dto.blinkerCount,
                subjectiveIntensity: dto.subjectiveIntensity,
                exposureNotes: dto.exposureNotes,
                symptoms: symptoms,
                additionalNotes: dto.additionalNotes,
                createdAt: parseDate(dto.createdAt) ?? timestamp,
                updatedAt: parseDate(dto.updatedAt) ?? timestamp,
                sessionStartDate: dto.sessionStartDate.flatMap(parseDate),
                sessionEndDate: dto.sessionEndDate.flatMap(parseDate),
                elapsedDuration: dto.elapsedDurationSeconds,
                sessionStatus: status,
                accumulatedPausedDuration: dto.pausedDurationSeconds,
                preMood: dto.preMood,
                preStressLevel: dto.preStressLevel,
                preWellbeingNotes: dto.preWellbeingNotes,
                postMood: dto.postMood,
                postExperience: dto.postExperience,
                postObservations: dto.postObservations,
                environment: dto.environment,
                generalActivity: dto.generalActivity,
                tags: dto.tags
            )
            context.insert(entry)

            for eventDTO in dto.timelineEvents {
                guard let eventDate = parseDate(eventDTO.timestamp) else { continue }
                let type = TimelineEventType(rawValue: eventDTO.type) ?? .note
                let event = TimelineEvent(type: type, timestamp: eventDate, detail: eventDTO.detail)
                context.insert(event)
                event.session = entry
            }

            existingIDs.insert(entryID)
            imported += 1
        }

        if imported > 0 {
            try context.save()
        }
        return ImportSummary(importedCount: imported, skippedDuplicateCount: skipped)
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

    private static func parseDate(_ value: String) -> Date? {
        isoFormatter.date(from: value) ?? fallbackISOFormatter.date(from: value)
    }

    private static func csvEscape(_ value: String) -> String {
        let needsQuotes = value.contains(",") || value.contains("\"") || value.contains("\n") || value.contains("\r")
        guard needsQuotes else { return value }
        let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
        return "\"\(escaped)\""
    }
}
