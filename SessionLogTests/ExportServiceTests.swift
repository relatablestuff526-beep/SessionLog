import XCTest
@testable import SessionLog

final class ExportServiceTests: XCTestCase {
    func testJSONExport() throws {
        let entry = SessionEntry(
            durationMinutes: 30,
            hitCount: 2,
            subjectiveIntensity: 5,
            exposureNotes: "Evening note",
            symptoms: [.dryMouth],
            additionalNotes: "Quiet"
        )

        let data = try ExportService.makeJSON(from: [entry])
        let decoded = try JSONDecoder().decode([SessionEntryExportDTO].self, from: data)

        XCTAssertEqual(decoded.count, 1)
        XCTAssertEqual(decoded.first?.durationMinutes, 30)
        XCTAssertEqual(decoded.first?.hitCount, 2)
        XCTAssertEqual(decoded.first?.subjectiveIntensity, 5)
        XCTAssertEqual(decoded.first?.symptoms, ["Dry mouth"])
    }

    func testCSVExportEscapesQuotesAndCommas() {
        let entry = SessionEntry(
            subjectiveIntensity: 6,
            exposureNotes: "Note, with \"quotes\"",
            symptoms: [.dryMouth, .dizziness]
        )

        let csv = ExportService.makeCSV(from: [entry])
        let lines = csv.components(separatedBy: "\n")

        XCTAssertEqual(lines.count, 2)
        XCTAssertTrue(lines[0].hasPrefix("id,timestamp,duration_minutes,hit_count,subjective_intensity"))
        XCTAssertTrue(lines[1].contains("\"Note, with \"\"quotes\"\"\""))
        XCTAssertTrue(lines[1].contains("Dizziness; Dry mouth"))
    }
}
