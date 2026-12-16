//
//  StintPositionUITests.swift
//  SubTimerUITests
//
//  Created by SubTimer on 12/15/26.
//
//  UI tests for the position an Active player is covering on their current
//  Stint (#91): set/change/clear it from the player actions sheet, see it on
//  the Active row, and confirm a new Stint starts without one.
//

import XCTest

final class StintPositionUITests: XCTestCase {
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
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - Helpers

    /// The "More" button of each Active row, top to bottom. The `--uitesting`
    /// fixture seeds Alice Johnson then Bob Smith as Active, in that order.
    private var activeRowActionButtons: XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "identifier == 'player.row.active' AND label == 'More'"))
    }

    private var positionField: XCUIElement {
        app.textFields["player.actions.position"]
    }

    /// Any position label shown on an Active row.
    private var anyRowPositionLabel: XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Position: '")).firstMatch
    }

    private func rowPositionLabel(_ position: String) -> XCUIElement {
        app.staticTexts["Position: \(position)"]
    }

    private func openActionsSheetForActiveRow(at index: Int) {
        let button = activeRowActionButtons.element(boundBy: index)
        XCTAssertTrue(
            button.waitForExistence(timeout: UITestTimeout.launch),
            "Expected an Active row at index \(index) from the seeded fixture"
        )
        button.tap()
        XCTAssertTrue(
            positionField.waitForExistence(timeout: UITestTimeout.standard),
            "An Active player's actions sheet should offer a Position field"
        )
    }

    private func closeActionsSheet() {
        let closeButton = app.buttons["Close"]
        closeButton.tap()
        XCTAssertTrue(waitForNonExistence(of: closeButton), "Actions sheet should dismiss")
    }

    private func typePosition(_ position: String) {
        positionField.tap()
        positionField.typeText(position)
    }

    /// Substitutes out the Active player at `activeIndex` for the bench player
    /// named `incomingName`, via the actions sheet's "Substitute Out".
    private func manuallySubstitute(activeIndex: Int, incomingName: String) {
        openActionsSheetForActiveRow(at: activeIndex)
        app.buttons["Substitute Out"].tap()

        let sheetTitle = app.navigationBars["Select Player to Sub In"]
        XCTAssertTrue(
            sheetTitle.waitForExistence(timeout: UITestTimeout.standard),
            "Manual substitution sheet should appear"
        )
        let incomingRow = app.buttons.matching(
            NSPredicate(format: "label CONTAINS %@ AND label CONTAINS[c] 'Total:'", incomingName)
        ).firstMatch
        XCTAssertTrue(
            incomingRow.waitForExistence(timeout: UITestTimeout.standard),
            "\(incomingName) should be offered as a bench player to sub in"
        )
        incomingRow.tap()
        XCTAssertTrue(waitForNonExistence(of: sheetTitle), "Manual substitution sheet should dismiss")
    }

    // MARK: - Tests

    /// Set, change and clear an Active player's position from the actions
    /// sheet, checking the row each time. Rows start without any position.
    @MainActor
    func testSetChangeAndClearPositionFromActionsSheet() {
        XCTAssertTrue(
            activeRowActionButtons.firstMatch.waitForExistence(timeout: UITestTimeout.launch),
            "Expected Active rows from the seeded fixture"
        )
        XCTAssertFalse(anyRowPositionLabel.exists, "Active rows should show no position until one is set")

        XCTContext.runActivity(named: "Setting a position shows it on the Active row") { _ in
            openActionsSheetForActiveRow(at: 0)
            typePosition("Goalie")
            closeActionsSheet()
            XCTAssertTrue(
                rowPositionLabel("Goalie").waitForExistence(timeout: UITestTimeout.short),
                "Active row should show the position just set"
            )
        }

        XCTContext.runActivity(named: "Changing the position replaces it on the row") { _ in
            openActionsSheetForActiveRow(at: 0)
            XCTAssertEqual(positionField.value as? String, "Goalie", "Position field should be prefilled")
            app.buttons["Clear Position"].tap()
            typePosition("Striker")
            closeActionsSheet()
            XCTAssertTrue(
                rowPositionLabel("Striker").waitForExistence(timeout: UITestTimeout.short),
                "Active row should show the changed position"
            )
            XCTAssertFalse(rowPositionLabel("Goalie").exists, "The old position should be gone")
        }

        XCTContext.runActivity(named: "Clearing the position removes it from the row") { _ in
            openActionsSheetForActiveRow(at: 0)
            app.buttons["Clear Position"].tap()
            closeActionsSheet()
            XCTAssertTrue(
                waitForNonExistence(of: anyRowPositionLabel, timeout: UITestTimeout.short),
                "Active row should show no position once cleared"
            )
        }
    }

    /// A position belongs to one Stint: subbing the player out and back in
    /// opens a new Stint, whose row shows no position.
    @MainActor
    func testNewStintAfterSubbingBackInHasNoPosition() {
        XCTContext.runActivity(named: "Set a position for Alice (first Active row)") { _ in
            openActionsSheetForActiveRow(at: 0)
            typePosition("Goalie")
            closeActionsSheet()
            XCTAssertTrue(
                rowPositionLabel("Goalie").waitForExistence(timeout: UITestTimeout.short),
                "Active row should show the position just set"
            )
        }

        XCTContext.runActivity(named: "Subbing Alice out removes the position from the Active rows") { _ in
            manuallySubstitute(activeIndex: 0, incomingName: "Charlie")
            XCTAssertTrue(
                waitForNonExistence(of: rowPositionLabel("Goalie"), timeout: UITestTimeout.short),
                "A benched player's row shows no position"
            )
        }

        XCTContext.runActivity(named: "Subbing Alice back in starts a Stint with no position") { _ in
            // Active order is now Bob, Charlie: sub Bob out for Alice.
            manuallySubstitute(activeIndex: 0, incomingName: "Alice")
            XCTAssertEqual(activeRowActionButtons.count, 2, "Alice should be Active again")
            XCTAssertFalse(anyRowPositionLabel.exists, "Alice's new Stint should have no position")

            // Active order is now Charlie, Alice.
            openActionsSheetForActiveRow(at: 1)
            XCTAssertTrue(app.navigationBars["Alice Johnson"].exists, "Second Active row should be Alice")
            XCTAssertNotEqual(
                positionField.value as? String, "Goalie",
                "Alice's new Stint shouldn't inherit her previous Stint's position"
            )
            closeActionsSheet()
        }
    }
}
