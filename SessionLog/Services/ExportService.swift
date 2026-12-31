import Foundation

enum ExportFormat: String, CaseIterable, Identifiable {
    case json = "JSON"
    case csv = "CSV"

    var id: String { rawValue }
    var fileExtension: String { rawValue.lowercased() }
}

struct SessionEntryExportDTO: Codable, Equatable {
    let id: String
    let timestamp: String
    let durationMinutes: Int?
    let hitCount: Int?
    let subjectiveIntensity: Int
    let exposureNotes: String?
    let symptoms: [String]
    let additionalNotes: String?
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
                durationMinutes: entry.durationMinutes,
                hitCount: entry.hitCount,
                subjectiveIntensity: entry.subjectiveIntensity,
                exposureNotes: entry.exposureNotes,
                symptoms: entry.symptoms.map(\.displayName),
                additionalNotes: entry.additionalNotes,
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
            "id,timestamp,duration_minutes,hit_count,subjective_intensity,exposure_notes,symptoms,additional_notes"
        ]

        for entry in sorted {
            let fields: [String] = [
                csvEscape(entry.id.uuidString),
                csvEscape(isoFormatter.string(from: entry.timestamp)),
                entry.durationMinutes.map(String.init) ?? "",
                entry.hitCount.map(String.init) ?? "",
                String(entry.subjectiveIntensity),
                csvEscape(entry.exposureNotes ?? ""),
                csvEscape(entry.symptoms.map(\.displayName).joined(separator: "; ")),
                csvEscape(entry.additionalNotes ?? "")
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
