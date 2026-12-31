import XCTest
@testable import SessionLog

final class AnalyticsServiceTests: XCTestCase {
    func testWeeklyCountsAndTodayCount() {
        let calendar = Calendar(identifier: .gregorian)
        let now = Date()
        let lastWeek = calendar.date(byAdding: .weekOfYear, value: -1, to: now)!

        let entries = [
            SessionEntry(timestamp: now, durationMinutes: 20, subjectiveIntensity: 5, symptoms: [.dryMouth]),
            SessionEntry(timestamp: now, subjectiveIntensity: 6, symptoms: [.dryMouth, .anxiety]),
            SessionEntry(timestamp: lastWeek, durationMinutes: 35, subjectiveIntensity: 4, symptoms: [.noneNoticed]),
            // Active session should not be counted in completed analytics
            SessionEntry(timestamp: now, subjectiveIntensity: 5, sessionStatus: .active)
        ]

        XCTAssertEqual(AnalyticsService.sessionsToday(from: entries, now: now, calendar: calendar), 2)

        let buckets = AnalyticsService.weeklySessionCounts(from: entries, weeksBack: 4, now: now, calendar: calendar)
        XCTAssertEqual(buckets.count, 4)
        XCTAssertEqual(buckets.last?.count, 2)
    }

    func testSymptomFrequenciesAndHistories() {
        let e1 = SessionEntry(timestamp: Date(timeIntervalSince1970: 1000), durationMinutes: 20, subjectiveIntensity: 4, symptoms: [.dryMouth, .anxiety])
        let e2 = SessionEntry(timestamp: Date(timeIntervalSince1970: 2000), subjectiveIntensity: 8, symptoms: [.dryMouth])
        let e3 = SessionEntry(timestamp: Date(timeIntervalSince1970: 3000), subjectiveIntensity: 3, symptoms: [.noneNoticed])

        let freqs = AnalyticsService.symptomFrequencies(from: [e1, e2, e3])
        XCTAssertEqual(freqs.first?.symptom, .dryMouth)
        XCTAssertEqual(freqs.first?.count, 2)

        let intensity = AnalyticsService.intensityHistory(from: [e2, e1])
        XCTAssertEqual(intensity.map(\.intensity), [4, 8])

        let durations = AnalyticsService.durationHistory(from: [e1, e2])
        XCTAssertEqual(durations.count, 1)
        XCTAssertEqual(durations.first?.durationMinutes, 20)
    }
}
