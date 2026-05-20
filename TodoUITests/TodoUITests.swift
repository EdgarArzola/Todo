import XCTest

/// Smoke-level UI tests. Each test launches the app fresh, so the persistent
/// store reflects whatever was on disk from prior runs — assertions are kept
/// state-independent (presence of UI affordances, not specific row content).
final class TodoUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func test_launch_showsTodosScreen() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.navigationBars["Todos"].waitForExistence(timeout: 5),
                      "expected the Todos navigation bar after launch")
        XCTAssertTrue(app.buttons["Add Todo"].exists, "Add Todo button should be visible")
        XCTAssertTrue(app.buttons["Categories"].exists, "Categories button should be visible")
    }

    @MainActor
    func test_addTodoFlow_presentsSheetAndCreatesRow() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.navigationBars["Todos"].waitForExistence(timeout: 5))

        app.buttons["Add Todo"].tap()

        let titleField = app.textFields["Todo title"]
        XCTAssertTrue(titleField.waitForExistence(timeout: 2), "New Todo sheet should present a title field")

        let unique = "UITest \(UUID().uuidString.prefix(6))"
        titleField.tap()
        titleField.typeText(unique)

        app.buttons["Add"].tap()

        // Sheet dismisses and the new row should appear in the list.
        XCTAssertTrue(app.staticTexts[unique].waitForExistence(timeout: 2),
                      "newly added todo should appear in the list")
    }

    @MainActor
    func test_categoriesScreen_opensFromToolbar() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.navigationBars["Todos"].waitForExistence(timeout: 5))

        app.buttons["Categories"].tap()
        XCTAssertTrue(app.navigationBars["Categories"].waitForExistence(timeout: 2))
    }
}
