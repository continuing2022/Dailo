import XCTest

final class SmokeTests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testCheckInUpdatesHero() {
        let app = launch(seedHabit: true)
        let completed = app.otherElements["hero.completed"]
        XCTAssertTrue(completed.waitForExistence(timeout: 3))
        XCTAssertEqual(completed.value as? String, "0/1")

        let status = app.buttons["today.status.晨间散步"]
        XCTAssertTrue(status.waitForExistence(timeout: 3))
        status.tap()

        waitForValue("1/1", element: completed)
        let streak = app.otherElements["hero.streak"]
        XCTAssertTrue(streak.waitForExistence(timeout: 3))
        waitForValue("1", element: streak)
    }

    func testCreateTaskAppearsInList() {
        let app = launch(seedHabit: false)
        let add = app.buttons["today.add"]
        XCTAssertTrue(add.waitForExistence(timeout: 3))
        add.tap()

        let title = app.textFields["editor.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 3))
        title.tap()
        title.typeText("喝水")
        let save = app.buttons["editor.save"]
        XCTAssertTrue(save.waitForExistence(timeout: 3))
        reveal(save, in: app)
        save.tap()

        XCTAssertTrue(app.otherElements["today.row.喝水"].waitForExistence(timeout: 3))
    }

    func testDeleteTaskFromEditor() {
        let app = launch(seedHabit: true)
        let row = app.otherElements["today.row.晨间散步"]
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        row.press(forDuration: 1)
        let edit = app.buttons["编辑"]
        XCTAssertTrue(edit.waitForExistence(timeout: 3))
        edit.tap()

        let delete = app.buttons["editor.delete"]
        XCTAssertTrue(delete.waitForExistence(timeout: 3))
        reveal(delete, in: app)
        delete.tap()
        let confirm = app.sheets.buttons["删除"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 3))
        confirm.tap()

        XCTAssertFalse(row.waitForExistence(timeout: 3))
    }

    private func launch(seedHabit: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test-reset"]
        if seedHabit { app.launchArguments.append("--ui-test-seed=habit") }
        app.launch()
        return app
    }

    private func waitForValue(_ value: String, element: XCUIElement) {
        let predicate = NSPredicate(format: "value == %@", value)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 3), .completed)
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<3 where !element.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(element.isHittable)
    }
}
