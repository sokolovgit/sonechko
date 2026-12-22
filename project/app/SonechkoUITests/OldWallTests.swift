import XCTest

/// An afternoon at the old wall with real fingers: merging in the pit, rubbing a find clean and choosing a colour.
final class OldWallTests: XCTestCase {
    private var app: XCUIApplication!
    private let shots = ProcessInfo.processInfo.environment["SHOTS"] ?? "/tmp"

    @MainActor private func shot(_ name: String) { try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(shots)/wall-\(name).png")) }
    @MainActor private func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)) }

    @MainActor private func launch(_ commands: String) {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-fresh", "-remote", "wait 1;skip;scene 1 3;" + commands]
        app.launch()
    }

    /// The middle of a cell, worked out from what's around the pit.
    @MainActor private func cell(_ spot: Int) -> XCUICoordinate {
        let side = (app.frame.width + 12) / 7.88, bottom = app.buttons["Undo"].frame.minY - 7 - side * 0.44
        return point(-6 + side * (CGFloat(spot % 7) + 0.94), bottom - side * (CGFloat(5 - spot / 7) + 0.5))
    }

    @MainActor func testTheCardTheWayAndTheFirstMerge() throws {
        launch("wait 0.1")
        XCTAssert(app.buttons["The postbox"].waitForExistence(timeout: 30))
        app.buttons["The postbox"].tap()
        XCTAssert(app.buttons["Let's go"].waitForExistence(timeout: 10))
        app.buttons["Let's go"].tap()
        XCTAssert(app.buttons["Robin"].waitForExistence(timeout: 10))
        app.buttons["Robin"].tap()
        app.buttons["Biscuit"].tap()
        app.buttons["Let's go"].tap()
        XCTAssert(app.buttons["Skip"].waitForExistence(timeout: 10))
        app.buttons["Skip"].tap()
        XCTAssert(app.buttons["Undo"].waitForExistence(timeout: 10))
        sleep(1)
        shot("arrived")
        // Taps on the sieve give sherds around it, and undo takes the last one back.
        for _ in 0..<4 { cell(41).tap() }
        usleep(600_000)
        shot("tapped")
        XCTAssert(app.buttons["Undo"].isEnabled)
        app.buttons["Undo"].tap()
        app.buttons["Go home. Everything stays as it is"].tap()
        XCTAssert(app.buttons["Make things"].waitForExistence(timeout: 10))
        sleep(1)
        shot("home")
    }

    @MainActor func testMergingBesideTheEarthLoosensIt() throws {
        launch("wall open;wall out a cat;wall next;wall put 30 sherd.1 31 sherd.1;wait 1")
        let before = app.staticTexts["Put two of the same together, right beside the earth. A layer comes loose."], after = app.staticTexts["The light bits in the earth show where something lies."]
        XCTAssert(before.waitForExistence(timeout: 30))
        sleep(1)
        shot("before")
        cell(30).press(forDuration: 0.05, thenDragTo: cell(31), withVelocity: 600, thenHoldForDuration: 0.05)
        XCTAssert(after.waitForExistence(timeout: 5), "earth has come loose")
        shot("loosened")
        app.buttons["Undo"].tap()
        XCTAssert(before.waitForExistence(timeout: 5), "and undo puts it back")
    }

    @MainActor func testRubbingTakesAFewSecondsAndCantGoWrong() throws {
        launch("wall open;wall find 3;wait 1")
        let dirt = app.buttons["Honey jar, covered in earth"]
        XCTAssert(dirt.waitForExistence(timeout: 30))
        sleep(1)
        let middle = CGPoint(x: app.frame.midX, y: app.frame.height * 0.52), mend = app.buttons["Mend it"], start = Date()
        var strokes = 0
        while !mend.exists, strokes < 30 {
            let y = middle.y + CGFloat(strokes % 5 - 2) * 44
            point(middle.x - 110, y).press(forDuration: 0, thenDragTo: point(middle.x + 110, y), withVelocity: 800, thenHoldForDuration: 0)
            strokes += 1
            if strokes == 3 { shot("rubbing") }
        }
        XCTAssert(mend.waitForExistence(timeout: 3), "clean after \(strokes) strokes")
        print("Rubbed clean with \(strokes) strokes in \(Date().timeIntervalSince(start)) s")
        XCTAssert((4...16).contains(strokes), "\(strokes) strokes")
        mend.tap()
        XCTAssert(app.buttons["Plum"].waitForExistence(timeout: 5))
        app.buttons["Plum"].tap()
        app.buttons["Teal"].tap()
        sleep(1)
        shot("mended")
        app.buttons["That's the one"].tap()
        XCTAssert(app.buttons["Undo"].waitForExistence(timeout: 5))
    }
}
