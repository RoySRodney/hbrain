import XCTest

final class HanabiMemoryUITests: XCTestCase {
    @MainActor private func startGame() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["HANABI_UI_TEST"] = UUID().uuidString
        app.launch()
        XCTAssertTrue(app.buttons["Continue current game"].waitForExistence(timeout: 8))
        app.buttons["Continue current game"].tap()
        XCTAssertTrue(app.item("card.0").waitForExistence(timeout: 8))
        return app
    }

    @MainActor func testHistory() {
        let app = startGame()
        app.buttons["Give hint"].tap()
        app.buttons["Show history"].tap()
        XCTAssertTrue(app.staticTexts["Start of round 2"].waitForExistence(timeout: 5))
        app.buttons["Round 1"].tap()
        app.buttons["Gave hint"].tap()
        XCTAssertTrue(app.staticTexts["You gave a hint"].exists)
        app.buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts["Round 2"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.item("card.0").isHittable)
    }

    @MainActor func testSwitchCardsAndReopenNotes() {
        let app = startGame()
        let frame = app.item("card.2").frame
        let next = app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: frame.midX, dy: frame.midY))
        app.item("card.0").tap()
        let note = app.item("note.1.1")
        note.tap()
        XCTAssertTrue(note.isSelected)
        app.item("close.0").tap()
        next.tap()
        XCTAssertTrue(app.item("close.2").waitForExistence(timeout: 3))
        XCTAssertFalse(note.isSelected)
        app.item("close.2").tap()
        app.item("card.0").tap()
        XCTAssertTrue(note.isSelected)
    }

    @MainActor func testDragFocusedCardAndSaveNotes() {
        let app = startGame()
        let card = app.item("card.0")
        card.tap()
        let note = app.item("note.1.1")
        note.tap()
        let detail = app.item("focusedCard.0")
        let center = detail.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        center.press(forDuration: 0.4, thenDragTo: center.withOffset(CGVector(dx: -30, dy: 0)))
        XCTAssertTrue(detail.isHittable)
        center.press(forDuration: 0.4, thenDragTo: center.withOffset(CGVector(dx: -120, dy: 0)))
        XCTAssertTrue(card.waitForExistence(timeout: 3))
        card.tap()
        XCTAssertTrue(note.isSelected)
        detail.tap()
        XCTAssertTrue(card.waitForExistence(timeout: 3))
    }

    @MainActor func testCancelSwipeThenPlayAndUndo() {
        let app = startGame()
        let card = app.item("card.1")
        let start = card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -35)))
        XCTAssertTrue(card.isHittable)
        XCTAssertFalse(app.item("close.1").exists)
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -215)))
        XCTAssertTrue(app.item("card.4").waitForExistence(timeout: 3))
        XCTAssertFalse(card.exists)
        app.buttons["Undo"].tap()
        app.item("confirmUndo").tap()
        XCTAssertTrue(card.waitForExistence(timeout: 3))
        XCTAssertFalse(app.item("card.4").exists)
    }

    @MainActor func testQuickHintByDragging() {
        let app = startGame()
        let hint = app.item("hint.Rank hint: two")
        hint.press(forDuration: 0.4)
        XCTAssertFalse(app.item("select.0").exists)
        XCTAssertFalse(app.buttons["Undo"].exists)

        hint.press(forDuration: 0.22, thenDragTo: app.item("card.2"))
        XCTAssertTrue(app.buttons["Undo"].waitForExistence(timeout: 3))
        hint.tap()
        XCTAssertTrue(app.item("select.2").isSelected)
        XCTAssertFalse(app.item("select.0").isEnabled)
    }

    @MainActor func testImmediateHintCancellation() {
        let app = startGame()
        app.item("hint.Rank hint: two").doubleTap()
        XCTAssertTrue(app.item("hint.Rank hint: five").waitForExistence(timeout: 2))
        XCTAssertFalse(app.buttons["Confirm hint"].exists)
        XCTAssertFalse(app.buttons["Undo"].exists)
    }

    @MainActor func testHintCountAndBackgroundCancellation() {
        let app = startGame()
        let hint = app.item("hint.Rank hint: two")
        let initialX = hint.frame.midX
        hint.tap()
        let confirm = app.buttons["Confirm hint"]
        XCTAssertGreaterThan(hint.frame.midX, initialX)
        XCTAssertEqual(confirm.frame.midX, app.frame.midX, accuracy: 3)
        XCTAssertEqual(confirm.label, "Hint no cards")
        app.item("select.0").tap()
        XCTAssertEqual(confirm.label, "Hint 1 card")
        app.item("select.1").tap()
        XCTAssertEqual(confirm.label, "Hint 2 cards")

        let gap = (hint.frame.minX - confirm.frame.maxX) / 2
        XCTAssertGreaterThan(gap, 0)
        confirm.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0.5))
            .withOffset(CGVector(dx: gap, dy: 0)).tap()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 2))
        XCTAssertFalse(app.buttons["Undo"].exists)
    }

    @MainActor func testDoubleConfirmationRecordsOnlyOneHint() {
        let app = startGame()
        app.item("hint.Rank hint: two").tap()
        app.item("select.0").tap()
        app.buttons["Confirm hint"].doubleTap()
        XCTAssertFalse(app.buttons["Confirm hint"].exists)
        let undo = app.buttons["Undo"]
        XCTAssertTrue(undo.waitForExistence(timeout: 3))
        undo.tap()
        app.item("confirmUndo").tap()
        XCTAssertTrue(undo.waitForNonExistence(timeout: 3))
    }

    @MainActor func testCancelAndConfirmHint() {
        let app = startGame()
        let hint = app.item("hint.Rank hint: two")
        hint.tap()
        let selection = app.item("select.0")
        selection.tap()
        XCTAssertTrue(selection.isSelected)
        hint.tap()
        XCTAssertFalse(app.buttons["Undo"].exists)
        hint.tap()
        XCTAssertFalse(selection.isSelected)
        selection.tap()
        app.buttons["Confirm hint"].tap()
        XCTAssertTrue(app.buttons["Undo"].waitForExistence(timeout: 3))
        hint.tap()
        XCTAssertTrue(selection.isSelected)
        XCTAssertFalse(app.item("select.1").isEnabled)
    }

    @MainActor func testRestoreAndCancelNewGame() {
        let app = startGame()
        app.buttons["Give hint"].tap()
        XCTAssertTrue(app.staticTexts["Round 2"].waitForExistence(timeout: 3))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["Continue current game"].waitForExistence(timeout: 8))
        app.buttons["Continue current game"].tap()
        XCTAssertTrue(app.staticTexts["Round 2"].waitForExistence(timeout: 8))
        app.buttons["New game"].tap()
        app.buttons["5 Cards (2 - 3 players)"].tap()
        XCTAssertTrue(app.buttons["Start new game"].waitForExistence(timeout: 3))
        if app.buttons["Cancel"].exists {
            app.buttons["Cancel"].tap()
        } else {
            // Landscape popovers dismiss when the player taps outside.
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.12, dy: 0.5)).tap()
        }
        XCTAssertTrue(app.buttons["Start new game"].waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Round 2"].exists)
        XCTAssertFalse(app.item("card.4").exists)
    }

    @MainActor func testReverseOrderAndChangeVariants() {
        let app = startGame()
        let first = app.item("card.0")
        let last = app.item("card.3")
        XCTAssertGreaterThan(first.frame.midX, last.frame.midX)
        app.buttons["Settings"].tap()
        app.item("cardOrder").tap()
        app.buttons["Chop left, draw right"].tap()
        app.swipeUp()
        for name in ["Multi variant", "Black variant"] {
            let toggle = app.switches[name]
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        }
        app.buttons["Dismiss settings"].tap()
        XCTAssertLessThan(first.frame.midX, last.frame.midX)
        first.tap()
        XCTAssertTrue(app.item("note.7.1").exists)
        XCTAssertFalse(app.item("note.6.1").exists)
    }
}

private extension XCUIApplication {
    func item(_ identifier: String) -> XCUIElement {
        descendants(matching: .any)[identifier].firstMatch
    }
}
