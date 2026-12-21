import XCTest

/// Comes home, changes the front of the house and names it, with real touches.
final class FrontTests: XCTestCase {
    private let shots = ProcessInfo.processInfo.environment["SHOTS"] ?? "/tmp"

    @MainActor private func shot(_ name: String) { try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(shots)/front-\(name).png")) }

    @MainActor func testHerOwnFront() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-fresh"]
        app.launch()
        func tap(_ name: String) {
            XCTAssert(app.buttons[name].waitForExistence(timeout: 15), name)
            app.buttons[name].tap()
        }

        // The first time the door waits for her, however long it takes.
        XCTAssert(app.buttons["Move in"].waitForExistence(timeout: 30))
        sleep(4)
        tap("Move in")
        for _ in 0..<2 { tap("That's the one") }
        tap("Skip")

        tap("In front of the house")
        XCTAssert(app.buttons["Go in"].waitForExistence(timeout: 15))
        sleep(2)
        // A finger on the door of the first house points the brush at it.
        let width = app.frame.width
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: width * 0.69, dy: app.frame.height * 0.8 - 151 / 508 * width)).tap()
        XCTAssert(app.staticTexts["Door"].waitForExistence(timeout: 10), "The door should be found by touch")
        tap("Panels")
        XCTAssert(app.buttons["Panels"].isSelected)
        tap("Undo")
        XCTAssert(app.buttons["Round window"].isSelected)
        tap("Cherry")
        sleep(1)
        shot("door")
        // Not enough coins yet, so nothing changes.
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Half door'")).firstMatch.tap()
        XCTAssert(app.buttons["Round window"].isSelected)
        tap("Done")

        tap("Name")
        let field = app.textFields["The name of the house"]
        XCTAssert(field.waitForExistence(timeout: 10))
        field.typeText("The Nest")
        shot("name")
        tap("Put it up")
        sleep(1)
        shot("named")
        tap("Go in")
        XCTAssert(app.buttons["Make things"].waitForExistence(timeout: 15))
    }
}
