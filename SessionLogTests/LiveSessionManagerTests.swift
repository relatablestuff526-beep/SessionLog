import SwiftData
import XCTest
@testable import SessionLog

private final class FakeSessionClock: SessionClockProviding {
    var currentWall: Date
    var currentMono: TimeInterval

    init(start: Date = Date(timeIntervalSince1970: 1_700_000_000), mono: TimeInterval = 1000) {
        self.currentWall = start
        self.currentMono = mono
    }

    func now() -> Date { currentWall }
    func monotonicNow() -> TimeInterval { currentMono }

    func advance(by seconds: TimeInterval) {
        currentWall = currentWall.addingTimeInterval(seconds)
        currentMono += seconds
    }

    func advanceWallOnly(by seconds: TimeInterval) {
        currentWall = currentWall.addingTimeInterval(seconds)
    }
}

final class LiveSessionManagerTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext!
    private var defaults: UserDefaults!
    private var suiteName: String!
    private var clock: FakeSessionClock!

    override func setUpWithError() throws {
        let result = try PersistenceService.makeModelContainer(inMemory: true)
        container = result.container
        context = ModelContext(container)
        suiteName = "SessionLog.LiveTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        clock = FakeSessionClock()
    }

    override func tearDownWithError() throws {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        context = nil
        container = nil
        clock = nil
    }

    func testStartAndEndSessionQueuesSummaryAfterDismiss() throws {
        let manager = LiveSessionManager(defaults: defaults, clock: clock)
        let started = manager.startSession(in: context)

        XCTAssertEqual(manager.status, .active)
        XCTAssertEqual(started.sessionStatus, .active)
        XCTAssertEqual(started.sessionStartDate, clock.now())
        XCTAssertEqual(started.hitCount, 0)
        XCTAssertEqual(started.blinkerCount, 0)
        XCTAssertTrue(manager.isPresentingActiveSession)

        clock.advance(by: 125)
        XCTAssertEqual(manager.currentElapsed(), 125, accuracy: 0.01)

        let completed = manager.endSession(in: context)
        XCTAssertNotNil(completed)
        XCTAssertEqual(completed?.sessionStatus, .completed)
        XCTAssertEqual(completed?.elapsedDuration ?? 0, 125, accuracy: 0.01)
        XCTAssertEqual(completed?.sessionEndDate, clock.now())
        XCTAssertEqual(manager.status, .notStarted)
        XCTAssertFalse(manager.isPresentingActiveSession)
        // Summary is queued until the fullScreenCover finishes dismissing.
        XCTAssertFalse(manager.isPresentingSummary)
        XCTAssertNotNil(manager.pendingSummaryEntry)

        manager.presentPendingSummaryIfNeeded()
        XCTAssertTrue(manager.isPresentingSummary)
        XCTAssertNil(manager.pendingSummaryEntry)
        XCTAssertNil(manager.loadSnapshot())
    }

    func testQuickNoteAndInSessionSymptomPersistOnTimeline() throws {
        let manager = LiveSessionManager(defaults: defaults, clock: clock)
        let entry = manager.startSession(in: context)

        clock.advance(by: 30)
        XCTAssertTrue(manager.recordQuickNote("Seated on couch", in: context))
        clock.advance(by: 15)
        XCTAssertTrue(manager.recordInSessionSymptom(.dryMouth, in: context))
        clock.advance(by: 20)
        manager.endSession(in: context)

        let events = entry.sortedTimelineEvents
        XCTAssertEqual(events.map(\.eventType), [.started, .note, .symptomNoticed, .ended])
        XCTAssertEqual(events[1].detail, "Seated on couch")
        XCTAssertEqual(events[2].detail, "Dry mouth")
        XCTAssertTrue(entry.symptoms.contains(.dryMouth))
    }

    func testDiscardActiveSessionDeletesRecord() throws {
        let manager = LiveSessionManager(defaults: defaults, clock: clock)
        manager.startSession(in: context)
        XCTAssertTrue(manager.discardActiveSession(in: context))
        XCTAssertEqual(manager.status, .notStarted)
        XCTAssertNil(manager.activeEntry)
        XCTAssertTrue(try context.fetch(FetchDescriptor<SessionEntry>()).isEmpty)
    }

    func testCountersIncrementDecrementAndNeverGoNegative() {
        let manager = LiveSessionManager(defaults: defaults, clock: clock)
        manager.startSession(in: context)

        manager.decrementHit(in: context)
        manager.decrementBlinker(in: context)
        XCTAssertEqual(manager.hitCount, 0)
        XCTAssertEqual(manager.blinkerCount, 0)

        manager.incrementHit(in: context)
        manager.incrementHit(in: context)
        manager.incrementBlinker(in: context)
        XCTAssertEqual(manager.hitCount, 2)
        XCTAssertEqual(manager.blinkerCount, 1)

        manager.decrementHit(in: context)
        manager.decrementBlinker(in: context)
        manager.decrementBlinker(in: context)
        XCTAssertEqual(manager.hitCount, 1)
        XCTAssertEqual(manager.blinkerCount, 0)
    }

    func testPauseResumeCalculations() {
        let manager = LiveSessionManager(defaults: defaults, clock: clock)
        manager.startSession(in: context)

        clock.advance(by: 60)
        manager.pauseSession(in: context)
        XCTAssertEqual(manager.status, .paused)
        XCTAssertEqual(manager.currentElapsed(), 60, accuracy: 0.01)

        clock.advance(by: 180)
        XCTAssertEqual(manager.currentElapsed(), 60, accuracy: 0.01)

        manager.resumeSession(in: context)
        XCTAssertEqual(manager.status, .active)

        clock.advance(by: 45)
        XCTAssertEqual(manager.currentElapsed(), 105, accuracy: 0.01)

        manager.pauseSession(in: context)
        clock.advance(by: 120)
        let ended = manager.endSession(in: context)
        XCTAssertEqual(ended?.elapsedDuration ?? 0, 105, accuracy: 0.01)
    }

    func testBackgroundForegroundWallClockRestoration() {
        let manager = LiveSessionManager(defaults: defaults, clock: clock)
        manager.startSession(in: context)

        clock.advanceWallOnly(by: 300)
        manager.recalculateForForeground()

        XCTAssertEqual(manager.currentElapsed(), 300, accuracy: 0.01)
    }

    func testAppTerminationRecovery() {
        let manager1 = LiveSessionManager(defaults: defaults, clock: clock)
        let entry = manager1.startSession(in: context)
        manager1.incrementHit(in: context)
        manager1.incrementBlinker(in: context)
        manager1.incrementBlinker(in: context)

        clock.advance(by: 90)

        let manager2 = LiveSessionManager(defaults: defaults, clock: clock)
        manager2.restoreActiveSession(in: context)

        XCTAssertEqual(manager2.activeEntry?.id, entry.id)
        XCTAssertEqual(manager2.status, .active)
        XCTAssertEqual(manager2.hitCount, 1)
        XCTAssertEqual(manager2.blinkerCount, 2)
        XCTAssertEqual(manager2.currentElapsed(), 90, accuracy: 0.01)
    }

    func testDuplicateActiveSessionAndCompletionPrevention() throws {
        let manager = LiveSessionManager(defaults: defaults, clock: clock)
        let first = manager.startSession(in: context)
        let second = manager.startSession(in: context)

        XCTAssertEqual(first.id, second.id)
        let allAfterStart = try context.fetch(FetchDescriptor<SessionEntry>())
        XCTAssertEqual(allAfterStart.count, 1)

        let endedFirst = manager.endSession(in: context)
        let endedSecond = manager.endSession(in: context)
        XCTAssertNotNil(endedFirst)
        XCTAssertNil(endedSecond)

        let allAfterEnd = try context.fetch(FetchDescriptor<SessionEntry>())
        XCTAssertEqual(allAfterEnd.count, 1)
    }

    func testLegacyRecordSafeDefaults() throws {
        let legacy = SessionEntry(durationMinutes: 15, hitCount: 2, subjectiveIntensity: 4)
        context.insert(legacy)
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<SessionEntry>())
        XCTAssertEqual(fetched.count, 1)
        XCTAssertEqual(fetched.first?.sessionStatus, .completed)
        XCTAssertEqual(fetched.first?.elapsedDuration, 0)
        XCTAssertNil(fetched.first?.blinkerCount)
        XCTAssertEqual(fetched.first?.accumulatedPausedDuration, 0)
        XCTAssertEqual(fetched.first?.effectiveStartDate, legacy.timestamp)
        XCTAssertEqual(fetched.first?.tags, [])
    }
}
