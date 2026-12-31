import SwiftData
import XCTest
@testable import SessionLog

final class SessionLogTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext!

    override func setUpWithError() throws {
        let schema = Schema([SessionEntry.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        container = try ModelContainer(for: schema, configurations: [configuration])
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
            additionalNotes: "Calm setting"
        )
        context.insert(entry)
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<SessionEntry>())
        XCTAssertEqual(fetched.count, 1)
        XCTAssertEqual(fetched.first?.durationMinutes, 25)
        XCTAssertEqual(fetched.first?.hitCount, 3)
        XCTAssertEqual(fetched.first?.subjectiveIntensity, 6)
        XCTAssertEqual(fetched.first?.symptoms, [.dizziness, .dryMouth])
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

        XCTAssertNotNil(vm.applyChanges())
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<SessionEntry>())
        XCTAssertEqual(fetched.first?.durationMinutes, 40)
        XCTAssertEqual(fetched.first?.hitCount, 2)
        XCTAssertEqual(fetched.first?.subjectiveIntensity, 7)
        XCTAssertTrue(fetched.first?.symptoms.contains(.headache) == true)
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
    }

    func testSearchAndFiltering() {
        let now = Date()
        let calendar = Calendar.current
        let yesterday = calendar.date(byAdding: .day, value: -1, to: now)!
        let oldDate = calendar.date(byAdding: .day, value: -45, to: now)!

        let e1 = SessionEntry(timestamp: now, subjectiveIntensity: 5, exposureNotes: "Indoors", symptoms: [.dryMouth])
        let e2 = SessionEntry(timestamp: yesterday, subjectiveIntensity: 7, symptoms: [.anxiety], additionalNotes: "Restless")
        let e3 = SessionEntry(timestamp: oldDate, subjectiveIntensity: 3, symptoms: [.noneNoticed])

        let entries = [e1, e2, e3]
        let vm = HistoryViewModel()

        vm.dateFilter = .today
        XCTAssertEqual(vm.filteredEntries(from: entries, now: now, calendar: calendar).count, 1)

        vm.dateFilter = .last7Days
        XCTAssertEqual(vm.filteredEntries(from: entries, now: now, calendar: calendar).count, 2)

        vm.dateFilter = .all
        vm.selectedSymptomFilter = .anxiety
        XCTAssertEqual(vm.filteredEntries(from: entries, now: now, calendar: calendar).map(\.id), [e2.id])

        vm.selectedSymptomFilter = nil
        vm.searchText = "indoors"
        XCTAssertEqual(vm.filteredEntries(from: entries, now: now, calendar: calendar).map(\.id), [e1.id])
    }
}
