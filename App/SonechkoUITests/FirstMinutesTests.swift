import XCTest

/// Plays the first minutes with real touches: what the engine tests and the remote can't check.
final class FirstMinutesTests: XCTestCase {
    private var app: XCUIApplication!
    private let shots = ProcessInfo.processInfo.environment["SHOTS"] ?? "/tmp"

    @MainActor private func shot(_ name: String) { try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(shots)/touch-\(name).png")) }
    @MainActor private func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)) }

    @MainActor override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-fresh"]
        app.launch()
    }

    @MainActor func testFirstMinutes() throws {
        XCTAssert(app.buttons["Move in"].waitForExistence(timeout: 12))
        app.buttons["Move in"].tap()
        for _ in 0..<2 {
            XCTAssert(app.buttons["That's the one"].waitForExistence(timeout: 5))
            app.buttons["Surprise me"].tap()
            app.buttons["That's the one"].tap()
        }
        XCTAssert(app.buttons["Skip"].waitForExistence(timeout: 5))
        point(200, 700).tap()
        point(200, 700).tap()
        shot("talk")
        app.buttons["Skip"].tap()
        XCTAssert(app.buttons["Make things"].waitForExistence(timeout: 5))
        shot("home")
        app.buttons["Make things"].tap()
        XCTAssert(app.buttons["Cupboard"].waitForExistence(timeout: 5))
        sleep(1)

        // Work out where the cells are from the controls around the board.
        let home = app.buttons["Home"].frame, width = app.frame.width
        let cell = (width - 10) / 7.32, bottom = home.minY - 6, top = bottom - cell * 9.32
        func at(_ spot: Int) -> XCUICoordinate { point(5 + cell * (CGFloat(spot % 7) + 0.66), top + cell * (CGFloat(spot / 7) + 0.66)) }

        shot("board")
        at(31).press(forDuration: 0.05, thenDragTo: at(40), withVelocity: 700, thenHoldForDuration: 0.05)
        usleep(700_000)
        shot("merged")
        at(40).press(forDuration: 0.05, thenDragTo: at(30), withVelocity: 700, thenHoldForDuration: 0.05)
        usleep(700_000)
        let ready = app.buttons.matching(NSPredicate(format: "label CONTAINS 'ready'")).firstMatch
        XCTAssert(ready.waitForExistence(timeout: 3), "The first project should be ready after two merges")

        // Dragging to an empty cell moves, tapping a producer spawns.
        at(30).press(forDuration: 0.05, thenDragTo: at(45), withVelocity: 900, thenHoldForDuration: 0.05)
        for _ in 0..<6 { at(39).tap() }
        usleep(500_000)
        shot("spawned")
        // Putting something in the cupboard by dragging it there.
        let cupboard = app.buttons["Cupboard"].frame
        at(52).press(forDuration: 0.05, thenDragTo: point(cupboard.midX, cupboard.midY), withVelocity: 700, thenHoldForDuration: 0.05)
        usleep(600_000)
        app.buttons["Cupboard"].tap()
        usleep(600_000)
        shot("cupboard")
        app.buttons["Close"].firstMatch.tap()
        usleep(400_000)

        ready.tap()
        XCTAssert(app.buttons["Build it"].waitForExistence(timeout: 6))
        usleep(900_000)
        app.buttons["Painted sage"].tap()
        usleep(400_000)
        shot("choosing")
        app.buttons["Build it"].tap()
        XCTAssert(app.buttons["Skip"].waitForExistence(timeout: 10))
        shot("built")
        app.buttons["Skip"].tap()
        XCTAssert(app.buttons["Make things"].waitForExistence(timeout: 5))
        // Look around the house.
        point(200, 420).press(forDuration: 0.05, thenDragTo: point(330, 520), withVelocity: 500, thenHoldForDuration: 0)
        sleep(1)
        shot("looked")
        for name in ["Album", "Shop", "Settings"] {
            app.buttons[name].tap()
            usleep(700_000)
            XCTAssert(app.buttons["Close"].waitForExistence(timeout: 3))
            shot(name.lowercased())
            app.buttons["Close"].tap()
            usleep(500_000)
        }
    }
}
