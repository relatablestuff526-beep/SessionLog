import SwiftData
import XCTest
@testable import SessionLog

final class V6PlatformTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext!
    private var defaults: UserDefaults!
    private var suiteName: String!

    override func setUpWithError() throws {
        let result = try PersistenceService.makeModelContainer(inMemory: true)
        container = result.container
        context = ModelContext(container)
        suiteName = "SessionLog.V6Tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
    }

    override func tearDownWithError() throws {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        context = nil
        container = nil
    }

    func testCounterUndoAndCorrectionHistory() {
        let manager = LiveSessionManager(defaults: defaults)
        manager.startSession(in: context)

        manager.incrementHit(in: context)
        manager.incrementHit(in: context)
        manager.incrementBlinker(in: context)
        XCTAssertEqual(manager.hitCount, 2)
        XCTAssertEqual(manager.blinkerCount, 1)
        XCTAssertEqual(manager.counterHistory.count, 3)

        XCTAssertTrue(manager.undoLastCounterChange(in: context))
        XCTAssertEqual(manager.blinkerCount, 0)
        XCTAssertTrue(manager.undoLastCounterChange(in: context))
        XCTAssertEqual(manager.hitCount, 1)
    }

    func testEncryptedBackupRoundTripAndSecurityRejection() throws {
        let entry = SessionEntry(durationMinutes: 20, hitCount: 1, subjectiveIntensity: 5, additionalNotes: "Private note")
        let plaintext = try ExportService.makeJSON(from: [entry])

        let encrypted = try CryptoBackupService.encrypt(plaintext: plaintext, passphrase: "correct-horse-battery")
        XCTAssertFalse(String(data: encrypted, encoding: .utf8)?.contains("Private note") == true)

        let decrypted = try CryptoBackupService.decrypt(envelopeData: encrypted, passphrase: "correct-horse-battery")
        XCTAssertEqual(decrypted, plaintext)

        // Wrong passphrase must fail cleanly.
        XCTAssertThrowsError(try CryptoBackupService.decrypt(envelopeData: encrypted, passphrase: "wrong-passphrase"))

        // Empty passphrase must fail.
        XCTAssertThrowsError(try CryptoBackupService.encrypt(plaintext: plaintext, passphrase: "   "))
    }

    func testReportGeneratorProducesValidPDFCSVAndJSON() throws {
        let session = SessionEntry(durationMinutes: 25, hitCount: 2, subjectiveIntensity: 6)
        let note = JournalNote(title: "Evening reflection", body: "Calm evening", category: "Reflection", tags: ["Quiet"])
        let sym = SymptomEntry(categoryRawValue: Symptom.dryMouth.rawValue, severity: 3, durationMinutes: 10)
        let brk = BreakRecord(startDate: Date().addingTimeInterval(-86_400 * 3), endDate: Date(), reasons: "Reset")
        let well = WellnessEntry(mood: "Calm", stressLevel: 3, hydrationCups: 4)
        let slp = SleepEntry(durationHours: 8.0, qualityRating: 4)

        for kind in ReportKind.allCases {
            let payload = try ReportGeneratorService.buildPayload(
                kind: kind,
                sessions: [session],
                notes: [note],
                symptoms: [sym],
                breaks: [brk],
                wellness: [well],
                sleep: [slp]
            )
            XCTAssertFalse(payload.lines.isEmpty)
            XCTAssertFalse(payload.csv.isEmpty)
            XCTAssertFalse(payload.jsonData.isEmpty)

            let pdf = ReportGeneratorService.renderPDF(from: payload)
            let header = String(data: pdf.prefix(5), encoding: .ascii)
            XCTAssertEqual(header, "%PDF-")
        }
    }

    func testJournalNoteRevisionHistory() {
        let note = JournalNote(title: "First Title", body: "First Body")
        XCTAssertTrue(note.revisions.isEmpty)

        note.recordRevisionBeforeUpdate(newTitle: "Second Title", newBody: "Second Body")
        XCTAssertEqual(note.title, "Second Title")
        XCTAssertEqual(note.body, "Second Body")
        XCTAssertEqual(note.revisions.count, 1)
        XCTAssertEqual(note.revisions.first?.title, "First Title")
        XCTAssertEqual(note.revisions.first?.body, "First Body")
    }

    func testGlobalSearchAcrossAllScopes() {
        let session = SessionEntry(subjectiveIntensity: 5, exposureNotes: "Quiet porch", tags: ["Outdoors"])
        let note = JournalNote(title: "Porch thoughts", body: "Listening to rain")
        let sym = SymptomEntry(categoryRawValue: "custom", customName: "Mild eye dryness", severity: 2)
        let brk = BreakRecord(startDate: Date(), reasons: "Porch rest week")

        let allResults = GlobalSearchService.search(
            query: "porch",
            scope: .all,
            sessions: [session],
            notes: [note],
            symptoms: [sym],
            breaks: [brk]
        )
        XCTAssertEqual(allResults.count, 3)

        let knowledgeResults = GlobalSearchService.search(
            query: "endocannabinoid",
            scope: .knowledge,
            sessions: [],
            notes: [],
            symptoms: [],
            breaks: []
        )
        XCTAssertFalse(knowledgeResults.isEmpty)
    }

    func testKnowledgeRepositoryHasAllRequiredTopicsWithUncertainty() {
        XCTAssertEqual(KnowledgeRepository.articles.count, 12)
        for article in KnowledgeRepository.articles {
            XCTAssertFalse(article.summary.isEmpty)
            XCTAssertFalse(article.uncertaintyNote.isEmpty)
            XCTAssertFalse(article.jurisdictionAndDate.isEmpty)
        }
    }

    func testAutoLockTimeoutBehavior() {
        let manager = PrivacyLockManager(defaults: defaults) { _ in .success(true) }
        manager.isLockEnabled = true
        manager.isUnlocked = true

        let t0 = Date(timeIntervalSince1970: 1_700_000_000)
        manager.handleBackgrounded(timeout: .oneMinute, now: t0)
        XCTAssertTrue(manager.isUnlocked)

        // Returning after 30s stays unlocked.
        manager.handleForegrounded(timeout: .oneMinute, now: t0.addingTimeInterval(30))
        XCTAssertTrue(manager.isUnlocked)

        // Returning after 90s locks automatically.
        manager.handleBackgrounded(timeout: .oneMinute, now: t0)
        manager.handleForegrounded(timeout: .oneMinute, now: t0.addingTimeInterval(90))
        XCTAssertTrue(manager.shouldShowLockScreen)
    }

    func testAllTenModelsPersistOnDisk() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("SessionLogV6Disk-\(UUID().uuidString)")
        let storeURL = tempDir.appendingPathComponent("default.store")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        do {
            let res = try PersistenceService.makeModelContainer(inMemory: false, customURL: storeURL)
            let ctx = ModelContext(res.container)
            let session = SessionEntry(subjectiveIntensity: 5)
            ctx.insert(session)
            let event = TimelineEvent(type: .started, timestamp: Date())
            ctx.insert(event)
            event.session = session
            ctx.insert(SymptomEntry(categoryRawValue: "fatigue", severity: 4))
            ctx.insert(JournalNote(title: "Test", body: "Body"))
            ctx.insert(CustomTag(name: "Calm"))
            ctx.insert(BreakRecord(reasons: "Rest"))
            ctx.insert(WellnessEntry(mood: "Calm", stressLevel: 3, hydrationCups: 2))
            ctx.insert(SleepEntry(durationHours: 7.5, qualityRating: 4))
            ctx.insert(UserPreference(key: "density", value: "compact"))
            ctx.insert(BackupMetadata(format: "AES-GCM", isEncrypted: true, entryCount: 1, fileName: "test.slbackup"))
            try ctx.save()
        }

        let reopened = try PersistenceService.makeModelContainer(inMemory: false, customURL: storeURL)
        let readCtx = ModelContext(reopened.container)
        XCTAssertEqual(try readCtx.fetch(FetchDescriptor<SessionEntry>()).count, 1)
        XCTAssertEqual(try readCtx.fetch(FetchDescriptor<TimelineEvent>()).count, 1)
        XCTAssertEqual(try readCtx.fetch(FetchDescriptor<SymptomEntry>()).count, 1)
        XCTAssertEqual(try readCtx.fetch(FetchDescriptor<JournalNote>()).count, 1)
        XCTAssertEqual(try readCtx.fetch(FetchDescriptor<CustomTag>()).count, 1)
        XCTAssertEqual(try readCtx.fetch(FetchDescriptor<BreakRecord>()).count, 1)
        XCTAssertEqual(try readCtx.fetch(FetchDescriptor<WellnessEntry>()).count, 1)
        XCTAssertEqual(try readCtx.fetch(FetchDescriptor<SleepEntry>()).count, 1)
        XCTAssertEqual(try readCtx.fetch(FetchDescriptor<UserPreference>()).count, 1)
        XCTAssertEqual(try readCtx.fetch(FetchDescriptor<BackupMetadata>()).count, 1)
    }

    func testDashboardWidgetCustomizationPersists() {
        let store1 = AppSettingsStore(defaults: defaults)
        store1.toggleWidget(.privacyStatus)
        store1.dashboardLayout = .focus
        store1.addSavedSearch("evening")

        let store2 = AppSettingsStore(defaults: defaults)
        XCTAssertTrue(store2.hiddenWidgets.contains(.privacyStatus))
        XCTAssertEqual(store2.dashboardLayout, .focus)
        XCTAssertEqual(store2.savedSearches, ["evening"])
    }
}
