import XCTest

final class SessionLogUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testFiveTabNavigationAndSaveSessionToHistory() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.tabBars.buttons["History"].exists)
        XCTAssertTrue(app.tabBars.buttons["Tools"].exists)
        XCTAssertTrue(app.tabBars.buttons["Insights"].exists)
        XCTAssertTrue(app.tabBars.buttons["Settings"].exists)
        XCTAssertTrue(app.buttons["Start a live session"].exists)

        // Log a past session and confirm it saves and appears in History.
        app.buttons["Log a retrospective session"].tap()
        XCTAssertTrue(app.navigationBars["Log Session"].waitForExistence(timeout: 3))
        app.navigationBars["Log Session"].buttons["Save"].tap()

        XCTAssertTrue(app.navigationBars["History"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["No Sessions Recorded"].exists)

        // Verify Tools hub, Insights, and Settings tabs open cleanly.
        app.tabBars.buttons["Tools"].tap()
        XCTAssertTrue(app.navigationBars["Tools & Hub"].waitForExistence(timeout: 3))

        app.tabBars.buttons["Insights"].tap()
        XCTAssertTrue(app.navigationBars["Insights"].waitForExistence(timeout: 3))

        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 3))

        app.tabBars.buttons["Home"].tap()
        XCTAssertTrue(app.buttons["Start a live session"].waitForExistence(timeout: 3))
    }
}
