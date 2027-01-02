import SwiftData
import XCTest
@testable import SessionLog

final class V3FeaturesTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext!
    private var defaults: UserDefaults!
    private var suiteName: String!

    override func setUpWithError() throws {
        let result = try PersistenceService.makeModelContainer(inMemory: true)
        container = result.container
        context = ModelContext(container)
        suiteName = "SessionLog.V3Tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
    }

    override func tearDownWithError() throws {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        context = nil
        container = nil
    }

    func testTimelineEventsPersistAcrossLifecycle() throws {
        let manager = LiveSessionManager(defaults: defaults)
        let entry = manager.startSession(in: context)
        manager.pauseSession(in: context)
        manager.resumeSession(in: context)
        manager.endSession(in: context)

        let descriptor = FetchDescriptor<TimelineEvent>(sortBy: [SortDescriptor(\.timestamp)])
        let events = try context.fetch(descriptor)

        XCTAssertEqual(events.count, 4)
        XCTAssertEqual(events.map(\.eventType), [.started, .paused, .resumed, .ended])
        XCTAssertEqual(entry.sortedTimelineEvents.count, 4)
    }

    func testCalendarGroupingAndMonthlySummary() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 1

        let day1 = calendar.date(from: DateComponents(year: 2026, month: 12, day: 10, hour: 9))!
        let day1Later = calendar.date(from: DateComponents(year: 2026, month: 12, day: 10, hour: 21))!
        let day2 = calendar.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 14))!
        let otherMonth = calendar.date(from: DateComponents(year: 2026, month: 11, day: 5, hour: 12))!

        let entries = [
            SessionEntry(timestamp: day1, durationMinutes: 20, subjectiveIntensity: 4),
            SessionEntry(timestamp: day1Later, durationMinutes: 30, subjectiveIntensity: 6),
            SessionEntry(timestamp: day2, durationMinutes: 15, subjectiveIntensity: 5),
            SessionEntry(timestamp: otherMonth, durationMinutes: 10, subjectiveIntensity: 3)
        ]

        let grouped = CalendarService.entriesGroupedByDay(from: entries, calendar: calendar)
        XCTAssertEqual(CalendarService.entries(on: day1, from: grouped, calendar: calendar).count, 2)

        let summary = CalendarService.monthlySummary(for: day1, from: entries, calendar: calendar)
        XCTAssertEqual(summary.sessionCount, 3)
        XCTAssertEqual(summary.activeDays, 2)
        XCTAssertEqual(summary.totalDurationSeconds, 65 * 60, accuracy: 0.1)

        let grid = CalendarService.monthDays(for: day1, grouped: grouped, calendar: calendar)
        XCTAssertEqual(grid.count % 7, 0)
    }

    func testAnalyticsTimeRangesCoOccurrenceAndTimeOfDay() {
        let now = Date()
        let calendar = Calendar.current
        let tenDaysAgo = calendar.date(byAdding: .day, value: -10, to: now)!
        let hundredDaysAgo = calendar.date(byAdding: .day, value: -100, to: now)!

        let entries = [
            SessionEntry(timestamp: now, durationMinutes: 20, subjectiveIntensity: 5, symptoms: [.dryMouth, .dizziness]),
            SessionEntry(timestamp: tenDaysAgo, durationMinutes: 40, subjectiveIntensity: 7, symptoms: [.dryMouth, .dizziness, .anxiety]),
            SessionEntry(timestamp: hundredDaysAgo, durationMinutes: 30, subjectiveIntensity: 3, symptoms: [.dryMouth])
        ]

        XCTAssertEqual(AnalyticsTimeRange.sevenDays.filter(entries, now: now, calendar: calendar).count, 1)
        XCTAssertEqual(AnalyticsTimeRange.thirtyDays.filter(entries, now: now, calendar: calendar).count, 2)
        XCTAssertEqual(AnalyticsTimeRange.allTime.filter(entries, now: now, calendar: calendar).count, 3)

        let avgInt = AnalyticsService.averageIntensity(from: entries) ?? 0
        XCTAssertEqual(avgInt, 5.0, accuracy: 0.01)

        let avgDur = AnalyticsService.averageDurationMinutes(from: entries) ?? 0
        XCTAssertEqual(avgDur, 30.0, accuracy: 0.01)

        let coOcc = AnalyticsService.symptomCoOccurrences(from: entries)
        XCTAssertEqual(coOcc.first?.count, 2)

        let tod = AnalyticsService.timeOfDayBreakdown(from: entries, calendar: calendar)
        XCTAssertEqual(tod.count, 4)
        XCTAssertEqual(tod.reduce(0) { $0 + $1.count }, 3)
    }

    func testShareSummaryContainsDisclaimer() {
        let entry = SessionEntry(durationMinutes: 20, hitCount: 2, subjectiveIntensity: 5, symptoms: [.dryMouth], tags: ["Evening"])
        let summary = entry.formattedShareSummary()
        XCTAssertTrue(summary.contains("SessionLog Entry Summary"))
        XCTAssertTrue(summary.contains("Evening"))
        XCTAssertTrue(summary.contains("Not medical measurements"))
    }

    func testHistoryIntensityFilterAndSortOrder() {
        let now = Date()
        let earlier = now.addingTimeInterval(-3600)
        let e1 = SessionEntry(timestamp: earlier, subjectiveIntensity: 2, preMood: "Tired", environment: "Bedroom")
        let e2 = SessionEntry(timestamp: now, subjectiveIntensity: 9, postMood: "Alert", environment: "Patio")

        let vm = HistoryViewModel()
        vm.intensityFilter = .high
        XCTAssertEqual(vm.filteredEntries(from: [e1, e2], now: now).map(\.id), [e2.id])

        vm.intensityFilter = .all
        vm.sortOrder = .oldestFirst
        XCTAssertEqual(vm.filteredEntries(from: [e1, e2], now: now).map(\.id), [e1.id, e2.id])

        vm.searchText = "patio"
        XCTAssertEqual(vm.filteredEntries(from: [e1, e2], now: now).map(\.id), [e2.id])
    }

    func testLargeDatasetPerformance() {
        let now = Date()
        let entries = (0..<500).map { index in
            SessionEntry(
                timestamp: now.addingTimeInterval(Double(-index * 3600)),
                durationMinutes: 15 + (index % 45),
                subjectiveIntensity: (index % 10) + 1,
                symptoms: index.isMultiple(of: 2) ? [.dryMouth] : [.dryMouth, .anxiety]
            )
        }

        let start = Date()
        _ = AnalyticsService.weeklySessionCounts(from: entries, weeksBack: 12, now: now)
        _ = AnalyticsService.monthlySessionCounts(from: entries, monthsBack: 6, now: now)
        _ = AnalyticsService.symptomCoOccurrences(from: entries)
        _ = AnalyticsService.timeOfDayBreakdown(from: entries)
        _ = CalendarService.entriesGroupedByDay(from: entries)
        let elapsed = Date().timeIntervalSince(start)

        XCTAssertLessThan(elapsed, 2.0)
    }
}
