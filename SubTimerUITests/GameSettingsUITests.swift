//
//  GameSettingsUITests.swift
//  SubTimerUITests
//
//  Created by SubTimer on 12/15/26.
//
//  UI tests for the Timer screen's "This Game" sheet (#94): overriding
//  Preferred Play Time and Active Players Count for the open Game only.
//  The `--uitesting` fixture's Team defaults are 2:00 / 5 Active, and its open
//  Game starts with the same values and 5 participating players.
//

import XCTest

final class GameSettingsUITests: XCTestCase {
    // Standard XCTest UI-test scaffolding: `app` is always assigned in
    // `setUpWithError` before any test method runs.
    // swiftlint:disable:next implicitly_unwrapped_optional
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()

        let timerTab = app.tabBars.buttons["Timer"]
        if timerTab.exists {
            timerTab.tap()
        }
        XCTAssertTrue(app.staticTexts["Active Players"].waitForExistence(timeout: UITestTimeout.launch))
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - Helpers

    private func openThisGameSheet() {
        app.buttons["timer.gameSettings"].tap()
        XCTAssertTrue(
            app.navigationBars["This Game"].waitForExistence(timeout: UITestTimeout.standard),
            "This Game sheet should appear"
        )
    }

    private func closeThisGameSheet() {
        app.navigationBars["This Game"].buttons["Done"].tap()
        // Dismissing this sheet also re-renders the Timer for the new Game
        // settings, which can outlast `standard` on a loaded machine. A longer
        // wait costs nothing when the sheet goes away promptly.
        XCTAssertTrue(
            waitForNonExistence(of: app.navigationBars["This Game"], timeout: UITestTimeout.launch),
            "Sheet should dismiss"
        )
    }

    private func preferredTimeButton() -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Preferred Play Time'")).firstMatch
    }

    /// Asserts the Preferred Play Time and Active Players Count controls on
    /// screen show `time` and `count`, waiting for them to render first.
    private func assertGameSettingsControls(time: String, count: String) {
        let control = preferredTimeButton()
        XCTAssertTrue(control.waitForExistence(timeout: UITestTimeout.standard), "Preferred time control should exist")
        XCTAssertEqual(control.label, "Preferred Play Time, \(time)")
        let stepper = app.steppers.firstMatch
        XCTAssertTrue(stepper.waitForExistence(timeout: UITestTimeout.standard), "Active Players stepper should exist")
        XCTAssertEqual(stepper.value as? String, count)
    }

    private func choosePreferredTime(_ option: String) {
        let control = preferredTimeButton()
        XCTAssertTrue(control.waitForExistence(timeout: UITestTimeout.short), "Preferred time control should exist")
        let initialLabel = control.label
        control.tap()
        let item = app.buttons[option]
        XCTAssertTrue(item.waitForExistence(timeout: UITestTimeout.short), "Time option menu should appear")
        item.tap()
        XCTAssertTrue(
            waitForLabelChange(of: preferredTimeButton(), from: initialLabel),
            "Preferred time control should reflect the new selection"
        )
    }

    private func goToSettings() {
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: UITestTimeout.standard))
    }

    private func goToTimer() {
        app.tabBars.buttons["Timer"].tap()
        XCTAssertTrue(app.staticTexts["Active Players"].waitForExistence(timeout: UITestTimeout.standard))
    }

    // MARK: - Tests

    /// The sheet opens prefilled from the open Game, a new Preferred Play Time
    /// reaches the Timer display immediately, and Active Players Count is
    /// bounded by the Game's participants; Settings' Team defaults stay as
    /// they were.
    @MainActor
    func testOverrideChangesThisGameButNotTeamDefaults() {
        XCTContext.runActivity(named: "Sheet is prefilled from the open Game") { _ in
            openThisGameSheet()
            assertGameSettingsControls(time: "2:00", count: "5")
        }

        XCTContext.runActivity(named: "Active Players Count is bounded by the 5 participants") { _ in
            let stepper = app.steppers.firstMatch
            stepper.buttons["Increment"].tap()
            XCTAssertEqual(stepper.value as? String, "5", "Count can't exceed the Game's participants")
            stepper.buttons["Decrement"].tap()
            stepper.buttons["Decrement"].tap()
            XCTAssertEqual(stepper.value as? String, "3")
        }

        XCTContext.runActivity(named: "A new Preferred Play Time updates the Timer immediately") { _ in
            choosePreferredTime("1:00")
            closeThisGameSheet()
            XCTAssertTrue(
                app.staticTexts["Preferred: 1:00"].waitForExistence(timeout: UITestTimeout.short),
                "Timer display should use the Game's new Preferred Play Time"
            )
        }

        XCTContext.runActivity(named: "Lowering the count below the Active players benches nobody") { _ in
            // The fixture has 2 Active players; lowering to 1 keeps both.
            openThisGameSheet()
            app.steppers.firstMatch.buttons["Decrement"].tap()
            app.steppers.firstMatch.buttons["Decrement"].tap()
            XCTAssertEqual(app.steppers.firstMatch.value as? String, "1")
            closeThisGameSheet()
            let activeRows = app.buttons.matching(
                NSPredicate(format: "identifier == 'player.row.active' AND label == 'More'")
            )
            XCTAssertEqual(activeRows.count, 2, "No Active player should be benched automatically")
        }

        XCTContext.runActivity(named: "Settings' Team defaults are unchanged") { _ in
            goToSettings()
            XCTAssertTrue(
                app.staticTexts["Team Defaults for New Games"].waitForExistence(timeout: UITestTimeout.standard),
                "Team Defaults section should exist"
            )
            assertGameSettingsControls(time: "2:00", count: "5")
        }
    }

    /// After "Clear Current Session" ends the overridden Game, the next Game
    /// starts from the Team's defaults rather than the previous override.
    @MainActor
    func testNextGameAfterClearingStartsFromTeamDefaults() {
        openThisGameSheet()
        choosePreferredTime("1:00")
        closeThisGameSheet()
        XCTAssertTrue(app.staticTexts["Preferred: 1:00"].waitForExistence(timeout: UITestTimeout.short))

        goToSettings()
        // Settings is a lazy Form; scroll until the row is materialized.
        let clearButton = app.buttons["Clear Current Session"]
        for _ in 0 ..< 3 where !clearButton.isHittable {
            app.swipeUp()
        }
        clearButton.tap()
        let alert = app.alerts["Clear Current Session"]
        XCTAssertTrue(alert.waitForExistence(timeout: UITestTimeout.short), "Confirmation alert should appear")
        alert.buttons["Clear"].tap()
        XCTAssertTrue(waitForNonExistence(of: alert))

        goToTimer()
        XCTAssertTrue(
            app.staticTexts["Preferred: 2:00"].waitForExistence(timeout: UITestTimeout.standard),
            "The next Game should start from the Team's default Preferred Play Time"
        )
        openThisGameSheet()
        assertGameSettingsControls(time: "2:00", count: "5")
    }
}
