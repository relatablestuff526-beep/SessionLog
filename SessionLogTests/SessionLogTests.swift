import SwiftData
import XCTest
@testable import SessionLog

final class SessionLogTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext!

    override func setUpWithError() throws {
        let result = try PersistenceService.makeModelContainer(inMemory: true)
        container = result.container
        context = ModelContext(container)
    }

    override func tearDownWithError() throws {
        context = nil
        container = nil
    }

    func testCreateAndPersistEntry() throws {
        let entry = SessionEntry(
            durationMinutes: 25,
            hitCount: 3,
            subjectiveIntensity: 6,
            exposureNotes: "Evening",
            symptoms: [.dryMouth, .dizziness],
            additionalNotes: "Calm setting",
            tags: ["Evening", "Quiet"]
        )
        context.insert(entry)
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<SessionEntry>())
        XCTAssertEqual(fetched.count, 1)
        XCTAssertEqual(fetched.first?.durationMinutes, 25)
        XCTAssertEqual(fetched.first?.hitCount, 3)
        XCTAssertEqual(fetched.first?.subjectiveIntensity, 6)
        XCTAssertEqual(fetched.first?.symptoms, [.dizziness, .dryMouth])
        XCTAssertEqual(fetched.first?.tags, ["Evening", "Quiet"])
    }

    func testOnDiskPersistenceSurvivesReopen() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("SessionLogDiskTest-\(UUID().uuidString)")
        let storeURL = tempDir.appendingPathComponent("default.store")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let savedID: UUID
        do {
            let result = try PersistenceService.makeModelContainer(inMemory: false, customURL: storeURL)
            let writeContext = ModelContext(result.container)
            let persistence = PersistenceService()
            persistence.configure(storeURL: storeURL)

            let entry = SessionEntry(
                durationMinutes: 30,
                hitCount: 0,
                blinkerCount: 1,
                subjectiveIntensity: 7,
                exposureNotes: "Disk check",
                symptoms: [.dryMouth],
                additionalNotes: "Should survive relaunch",
                preMood: "Neutral",
                postMood: "Calm",
                tags: ["Solo", "Evening"]
            )
            savedID = entry.id
            writeContext.insert(entry)

            let event = TimelineEvent(type: .note, timestamp: Date(), detail: "Persisted note")
            writeContext.insert(event)
            event.session = entry

            XCTAssertTrue(persistence.save(writeContext, action: "persist disk test entry"))
        }

        // Reopen a brand-new ModelContainer against the exact same SQLite file.
        let reopened = try PersistenceService.makeModelContainer(inMemory: false, customURL: storeURL)
        let readContext = ModelContext(reopened.container)
        let fetched = try readContext.fetch(FetchDescriptor<SessionEntry>())

        XCTAssertEqual(fetched.count, 1)
        let entry = try XCTUnwrap(fetched.first)
        XCTAssertEqual(entry.id, savedID)
        XCTAssertEqual(entry.durationMinutes, 30)
        XCTAssertEqual(entry.hitCount, 0)
        XCTAssertEqual(entry.blinkerCount, 1)
        XCTAssertEqual(entry.subjectiveIntensity, 7)
        XCTAssertEqual(entry.exposureNotes, "Disk check")
        XCTAssertEqual(entry.additionalNotes, "Should survive relaunch")
        XCTAssertEqual(entry.preMood, "Neutral")
        XCTAssertEqual(entry.postMood, "Calm")
        XCTAssertEqual(entry.tags, ["Solo", "Evening"])
        XCTAssertEqual(entry.sortedTimelineEvents.count, 1)
        XCTAssertEqual(entry.sortedTimelineEvents.first?.detail, "Persisted note")
    }

    func testEditEntryWithZeroHitsSucceeds() throws {
        let entry = SessionEntry(durationMinutes: 15, hitCount: 0, subjectiveIntensity: 4, symptoms: [.dryMouth])
        context.insert(entry)
        try context.save()

        let vm = SessionFormViewModel(entry: entry)
        XCTAssertEqual(vm.hitCountText, "0")
        vm.additionalNotes = "Updated note after 0-hit live session"

        XCTAssertNotNil(vm.applyChanges())
        XCTAssertNil(vm.validationError)
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<SessionEntry>())
        XCTAssertEqual(fetched.first?.hitCount, 0)
        XCTAssertEqual(fetched.first?.additionalNotes, "Updated note after 0-hit live session")
    }

    func testEditEntryViaViewModel() throws {
        let entry = SessionEntry(durationMinutes: 15, subjectiveIntensity: 4, symptoms: [.dryMouth])
        context.insert(entry)
        try context.save()

        let vm = SessionFormViewModel(entry: entry)
        vm.durationText = "40"
        vm.hitCountText = "2"
        vm.subjectiveIntensity = 7
        vm.toggleSymptom(.headache)
        vm.customTagInput = "Evening, Outdoors"

        XCTAssertNotNil(vm.applyChanges())
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<SessionEntry>())
        XCTAssertEqual(fetched.first?.durationMinutes, 40)
        XCTAssertEqual(fetched.first?.hitCount, 2)
        XCTAssertEqual(fetched.first?.subjectiveIntensity, 7)
        XCTAssertTrue(fetched.first?.symptoms.contains(.headache) == true)
        XCTAssertEqual(fetched.first?.tags, ["Evening", "Outdoors"])
    }

    func testDeleteEntry() throws {
        let entry = SessionEntry(subjectiveIntensity: 3)
        context.insert(entry)
        try context.save()

        context.delete(entry)
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<SessionEntry>())
        XCTAssertTrue(fetched.isEmpty)
    }

    func testSymptomNoneNoticedIsMutuallyExclusive() {
        var selection: Set<Symptom> = [.anxiety, .dryMouth]
        selection = Symptom.toggle(.noneNoticed, in: selection)
        XCTAssertEqual(selection, [.noneNoticed])

        selection = Symptom.toggle(.headache, in: selection)
        XCTAssertEqual(selection, [.headache])
    }

    func testOptionalFieldHandlingAndValidation() {
        let vm = SessionFormViewModel()
        vm.durationText = "   "
        vm.hitCountText = ""
        vm.exposureNotes = "   \n "
        vm.additionalNotes = ""
        let created = vm.applyChanges()
        XCTAssertNotNil(created)
        XCTAssertNil(created?.durationMinutes)
        XCTAssertNil(created?.hitCount)
        XCTAssertNil(created?.exposureNotes)
        XCTAssertNil(created?.additionalNotes)

        vm.durationText = "0"
        XCTAssertNil(vm.applyChanges())
        XCTAssertNotNil(vm.validationError)

        vm.durationText = "20"
        vm.hitCountText = "-2"
        XCTAssertNil(vm.applyChanges())
        XCTAssertNotNil(vm.validationError)

        vm.hitCountText = "0"
        XCTAssertNotNil(vm.applyChanges())
        XCTAssertNil(vm.validationError)
    }

    func testSearchAndFiltering() {
        let now = Date()
        let calendar = Calendar.current
        let yesterday = calendar.date(byAdding: .day, value: -1, to: now)!
        let oldDate = calendar.date(byAdding: .day, value: -45, to: now)!

        let e1 = SessionEntry(timestamp: now, subjectiveIntensity: 5, exposureNotes: "Indoors", symptoms: [.dryMouth], tags: ["Quiet"])
        let e2 = SessionEntry(timestamp: yesterday, subjectiveIntensity: 7, symptoms: [.racingHeart], additionalNotes: "Restless")
        let e3 = SessionEntry(timestamp: oldDate, subjectiveIntensity: 3, symptoms: [.noneNoticed])

        let entries = [e1, e2, e3]
        let vm = HistoryViewModel()

        vm.dateFilter = .today
        XCTAssertEqual(vm.filteredEntries(from: entries, now: now, calendar: calendar).count, 1)

        vm.dateFilter = .last7Days
        XCTAssertEqual(vm.filteredEntries(from: entries, now: now, calendar: calendar).count, 2)

        vm.dateFilter = .all
        vm.selectedSymptomFilter = .racingHeart
        XCTAssertEqual(vm.filteredEntries(from: entries, now: now, calendar: calendar).map(\.id), [e2.id])

        vm.selectedSymptomFilter = nil
        vm.concerningSymptomsOnly = true
        XCTAssertEqual(vm.filteredEntries(from: entries, now: now, calendar: calendar).map(\.id), [e2.id])

        vm.concerningSymptomsOnly = false
        vm.searchText = "quiet"
        XCTAssertEqual(vm.filteredEntries(from: entries, now: now, calendar: calendar).map(\.id), [e1.id])
    }
}
