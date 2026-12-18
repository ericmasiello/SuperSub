//
//  StintPositionUITests.swift
//  SubTimerUITests
//
//  Created by SubTimer on 12/15/26.
//
//  UI tests for the position an Active player is covering on their current
//  Stint (#91): it shows on the Active row, and a new Stint starts without
//  one. A position is set when the player comes in through a Manual
//  Substitution; changing it mid-Stint went with the player actions sheet
//  (ADR-0017).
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

    /// Any position label shown on an Active row.
    private var anyRowPositionLabel: XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Position: '")).firstMatch
    }

    private func rowPositionLabel(_ position: String) -> XCUIElement {
        app.staticTexts["Position: \(position)"]
    }

    /// Substitutes `outgoingName` (Active) out for the bench player named
    /// `incomingName`, via the Active row's "Sub Out" swipe action, typing
    /// `position` for the incoming player when given.
    private func manuallySubstitute(outgoingName: String, incomingName: String, position: String? = nil) {
        tapSwipeAction("Sub Out", on: app.playerRow(status: "active", named: outgoingName), in: app)

        let sheetTitle = app.navigationBars["Select Player to Sub In"]
        XCTAssertTrue(
            sheetTitle.waitForExistence(timeout: UITestTimeout.standard),
            "Manual substitution sheet should appear"
        )
        if let position {
            let field = app.textFields["manualSubstitution.position"]
            XCTAssertTrue(field.waitForExistence(timeout: UITestTimeout.short), "Sheet should offer a Position field")
            field.tap()
            field.typeText("\(position)\n")
        }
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

    /// A position belongs to one Stint: subbing the player out and back in
    /// opens a new Stint, whose row shows no position. The `--uitesting`
    /// fixture seeds Alice Johnson and Bob Smith as Active, and Charlie
    /// Brown then Diana Prince on the Bench.
    @MainActor
    func testNewStintAfterSubbingBackInHasNoPosition() {
        XCTAssertTrue(
            app.playerRows(status: "active").firstMatch.waitForExistence(timeout: UITestTimeout.launch),
            "Expected Active rows from the seeded fixture"
        )
        XCTAssertFalse(anyRowPositionLabel.exists, "Active rows should show no position until one is set")

        XCTContext.runActivity(named: "Sub Charlie in for Alice as Goalie") { _ in
            manuallySubstitute(outgoingName: "Alice Johnson", incomingName: "Charlie", position: "Goalie")
            XCTAssertTrue(
                rowPositionLabel("Goalie").waitForExistence(timeout: UITestTimeout.short),
                "Charlie's Active row should show his position"
            )
        }

        XCTContext.runActivity(named: "Subbing Charlie out removes the position from the Active rows") { _ in
            manuallySubstitute(outgoingName: "Charlie Brown", incomingName: "Diana")
            XCTAssertTrue(
                waitForNonExistence(of: rowPositionLabel("Goalie"), timeout: UITestTimeout.short),
                "A benched player's row shows no position"
            )
        }

        XCTContext.runActivity(named: "Subbing Charlie back in starts a Stint with no position") { _ in
            manuallySubstitute(outgoingName: "Bob Smith", incomingName: "Charlie")
            XCTAssertTrue(
                app.playerRow(status: "active", named: "Charlie Brown").waitForExistence(
                    timeout: UITestTimeout.short
                ),
                "Charlie should be Active again"
            )
            XCTAssertFalse(anyRowPositionLabel.exists, "Charlie's new Stint shouldn't inherit the old position")
        }
    }
}
