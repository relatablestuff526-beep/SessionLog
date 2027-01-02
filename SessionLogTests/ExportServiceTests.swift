import SwiftData
import XCTest
@testable import SessionLog

final class ExportServiceTests: XCTestCase {
    func testJSONExport() throws {
        let entry = SessionEntry(
            durationMinutes: 30,
            hitCount: 2,
            blinkerCount: 1,
            subjectiveIntensity: 5,
            exposureNotes: "Evening note",
            symptoms: [.dryMouth],
            additionalNotes: "Quiet",
            preMood: "Calm",
            preStressLevel: 3,
            postMood: "Relaxed",
            environment: "Home",
            tags: ["Evening", "Quiet"]
        )

        let data = try ExportService.makeJSON(from: [entry])
        let decoded = try JSONDecoder().decode([SessionEntryExportDTO].self, from: data)

        XCTAssertEqual(decoded.count, 1)
        XCTAssertEqual(decoded.first?.durationMinutes, 30)
        XCTAssertEqual(decoded.first?.hitCount, 2)
        XCTAssertEqual(decoded.first?.blinkerCount, 1)
        XCTAssertEqual(decoded.first?.subjectiveIntensity, 5)
        XCTAssertEqual(decoded.first?.symptoms, ["Dry mouth"])
        XCTAssertEqual(decoded.first?.preMood, "Calm")
        XCTAssertEqual(decoded.first?.preStressLevel, 3)
        XCTAssertEqual(decoded.first?.postMood, "Relaxed")
        XCTAssertEqual(decoded.first?.environment, "Home")
        XCTAssertEqual(decoded.first?.tags, ["Evening", "Quiet"])
    }

    func testJSONImportRoundTripAndDeduplication() throws {
        let result = try PersistenceService.makeModelContainer(inMemory: true)
        let context = ModelContext(result.container)

        let entry = SessionEntry(
            durationMinutes: 22,
            hitCount: 1,
            subjectiveIntensity: 6,
            symptoms: [.dryMouth],
            additionalNotes: "Imported backup test",
            tags: ["Solo"]
        )
        let event = TimelineEvent(type: .note, timestamp: entry.timestamp, detail: "Check-in")
        context.insert(entry)
        context.insert(event)
        event.session = entry
        try context.save()

        let json = try ExportService.makeJSON(from: [entry])

        // Re-importing into same store skips duplicate.
        let dupSummary = try ExportService.importJSON(from: json, into: context)
        XCTAssertEqual(dupSummary.importedCount, 0)
        XCTAssertEqual(dupSummary.skippedDuplicateCount, 1)

        // Importing into fresh store restores entry + timeline event.
        let fresh = try PersistenceService.makeModelContainer(inMemory: true)
        let freshContext = ModelContext(fresh.container)
        let summary = try ExportService.importJSON(from: json, into: freshContext)
        XCTAssertEqual(summary.importedCount, 1)
        XCTAssertEqual(summary.skippedDuplicateCount, 0)

        let restored = try freshContext.fetch(FetchDescriptor<SessionEntry>())
        XCTAssertEqual(restored.count, 1)
        XCTAssertEqual(restored.first?.id, entry.id)
        XCTAssertEqual(restored.first?.tags, ["Solo"])
        XCTAssertEqual(restored.first?.sortedTimelineEvents.count, 1)
    }

    func testCSVExportEscapesQuotesAndCommas() {
        let entry = SessionEntry(
            subjectiveIntensity: 6,
            exposureNotes: "Note, with \"quotes\"",
            symptoms: [.dryMouth, .dizziness],
            environment: "Living room",
            tags: ["Evening", "Quiet"]
        )

        let csv = ExportService.makeCSV(from: [entry])
        let lines = csv.components(separatedBy: "\n")

        XCTAssertEqual(lines.count, 2)
        XCTAssertTrue(lines[0].hasPrefix("id,timestamp,session_status,session_start_date,session_end_date,elapsed_duration_seconds,paused_duration_seconds,duration_minutes,hit_count,blinker_count,subjective_intensity"))
        XCTAssertTrue(lines[0].hasSuffix(",tags"))
        XCTAssertTrue(lines[1].contains("\"Note, with \"\"quotes\"\"\""))
        XCTAssertTrue(lines[1].contains("Dizziness; Dry mouth"))
        XCTAssertTrue(lines[1].contains("Living room"))
        XCTAssertTrue(lines[1].contains("Evening; Quiet"))
    }
}
