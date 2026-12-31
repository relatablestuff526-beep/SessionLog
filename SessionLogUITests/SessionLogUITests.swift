import XCTest

final class SessionLogUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testTabNavigationAndLaunch() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.tabBars.buttons["Dashboard"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.tabBars.buttons["Log Session"].exists)
        XCTAssertTrue(app.tabBars.buttons["History"].exists)

        app.tabBars.buttons["Log Session"].tap()
        XCTAssertTrue(app.navigationBars["Log Session"].waitForExistence(timeout: 3))

        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.navigationBars["History"].waitForExistence(timeout: 3))

        app.tabBars.buttons["Dashboard"].tap()
        XCTAssertTrue(app.staticTexts["Welcome back"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Start a live session"].exists)
    }
}
