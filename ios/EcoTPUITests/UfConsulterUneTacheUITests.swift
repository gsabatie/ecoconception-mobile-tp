import XCTest

/// UF « Consulter une tâche » (défiler jusqu'à la 10e tâche, ouvrir la 3e, revenir à la liste), en XCUITest natif.
final class UfConsulterUneTacheUITests: XCTestCase {

    @MainActor
    func testConsulterUneTache() throws {
        let app = XCUIApplication()
        app.launch()

        let list = app.descendants(matching: .any)["task-list"]
        XCTAssertTrue(list.waitForExistence(timeout: 30))

        let cell10 = app.descendants(matching: .any)["task-cell-10"]
        var swipes = 0
        while !(cell10.exists && cell10.isHittable) && swipes < 10 {
            list.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(cell10.isHittable)

        let cell3 = app.descendants(matching: .any)["task-cell-3"]
        swipes = 0
        while !(cell3.exists && cell3.isHittable) && swipes < 10 {
            list.swipeDown()
            swipes += 1
        }
        cell3.tap()

        XCTAssertTrue(app.descendants(matching: .any)["task-detail"].waitForExistence(timeout: 30))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(cell3.waitForExistence(timeout: 30))
    }
}
