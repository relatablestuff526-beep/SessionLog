import XCTest
@testable import SessionLog

final class PrivacyLockManagerTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!

    override func setUp() {
        suiteName = "SessionLog.Tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
    }

    func testLockStateTransitions() async {
        let manager = PrivacyLockManager(defaults: defaults) { _ in
            .success(true)
        }

        XCTAssertFalse(manager.isLockEnabled)
        XCTAssertFalse(manager.shouldShowLockScreen)

        manager.isLockEnabled = true
        manager.lockIfEnabled()
        XCTAssertTrue(manager.shouldShowLockScreen)

        await manager.unlock()
        XCTAssertFalse(manager.shouldShowLockScreen)
        XCTAssertNil(manager.lastErrorMessage)
    }

    func testFailedAuthenticationKeepsLocked() async {
        let manager = PrivacyLockManager(defaults: defaults) { _ in
            .failure(NSError(domain: "Test", code: 1, userInfo: [NSLocalizedDescriptionKey: "Cancelled"]))
        }

        manager.isLockEnabled = true
        manager.lockIfEnabled()
        await manager.unlock()

        XCTAssertTrue(manager.shouldShowLockScreen)
        XCTAssertEqual(manager.lastErrorMessage, "Cancelled")
    }
}
