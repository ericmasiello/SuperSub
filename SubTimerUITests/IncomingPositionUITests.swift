//
//  IncomingPositionUITests.swift
//  SubTimerUITests
//
//  Created by SubTimer on 12/15/26.
//
//  UI tests for the optional position offered when picking the incoming
//  player of a Manual Substitution (#92): a typed position or a tapped
//  Preferred Position suggestion lands on the new Stint, and skipping the
//  field opens the Stint with no position. Activating with the Bench row's
//  "+" opens the Stint with no position: choosing one there went with the
//  player actions sheet (ADR-0017).
//

import XCTest

final class IncomingPositionUITests: XCTestCase {
    // Standard XCTest UI-test scaffolding: `app` is always assigned in
    // `setUpWithError` before any test method runs.
    // swiftlint:disable:next implicitly_unwrapped_optional
    var app: XCUIApplication!

    /// The `--uitesting` fixture seeds Alice Johnson and Bob Smith as Active,
    /// then Charlie Brown (Preferred Position "Defender") and Diana Prince
    /// (none) on the bench, in that order, with room for more Active players.
    private static let charlie = "Charlie Brown"
    private static let charliePreferredPosition = "Defender"
    private static let diana = "Diana Prince"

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

    private var anyRowPositionLabel: XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Position: '")).firstMatch
    }

    private func rowPositionLabel(_ position: String) -> XCUIElement {
        app.staticTexts["Position: \(position)"]
    }

    private var manualSubstitutionTitle: XCUIElement {
        app.navigationBars["Select Player to Sub In"]
    }

    private func benchPlayerRow(named name: String) -> XCUIElement {
        app.buttons.matching(
            NSPredicate(format: "label CONTAINS %@ AND label CONTAINS[c] 'Total:'", name)
        ).firstMatch
    }

    /// Opens the Manual Substitution sheet for the first Active player, from
    /// its row's "Sub Out" swipe action.
    private func openManualSubstitutionSheet() {
        let activeRow = app.playerRows(status: .active).firstMatch
        XCTAssertTrue(
            activeRow.waitForExistence(timeout: UITestTimeout.launch),
            "Expected Active rows from the seeded fixture"
        )
        tapSwipeAction("Sub Out", on: activeRow, in: app)
        XCTAssertTrue(
            manualSubstitutionTitle.waitForExistence(timeout: UITestTimeout.standard),
            "Manual substitution sheet should appear"
        )
    }

    // MARK: - Manual Substitution

    @MainActor
    func testManualSubstitutionWithTypedPositionShowsItOnIncomingActiveRow() {
        openManualSubstitutionSheet()

        let field = app.textFields["manualSubstitution.position"]
        XCTAssertTrue(field.waitForExistence(timeout: UITestTimeout.short), "Sheet should offer a Position field")
        field.tap()
        field.typeText("Striker\n")

        let dianaRow = benchPlayerRow(named: Self.diana)
        XCTAssertTrue(dianaRow.waitForExistence(timeout: UITestTimeout.short))
        dianaRow.tap()
        XCTAssertTrue(waitForNonExistence(of: manualSubstitutionTitle), "Sheet should dismiss")

        XCTAssertTrue(
            rowPositionLabel("Striker").waitForExistence(timeout: UITestTimeout.short),
            "Diana's new Active row should show the typed position"
        )
    }

    @MainActor
    func testManualSubstitutionUsingPreferredPositionSuggestion() {
        openManualSubstitutionSheet()

        let suggestion = app.buttons["Sub in \(Self.charlie) as \(Self.charliePreferredPosition)"]
        XCTAssertTrue(
            suggestion.waitForExistence(timeout: UITestTimeout.short),
            "Charlie's Preferred Position should be offered as a suggestion"
        )
        XCTAssertFalse(
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Sub in \(Self.diana)'")).firstMatch.exists,
            "A player without a Preferred Position gets no suggestion"
        )
        suggestion.tap()
        XCTAssertTrue(waitForNonExistence(of: manualSubstitutionTitle), "Sheet should dismiss")

        XCTAssertTrue(
            rowPositionLabel(Self.charliePreferredPosition).waitForExistence(timeout: UITestTimeout.short),
            "Charlie's new Active row should show the suggested position"
        )
    }

    /// Tapping the row of a player who has a Preferred Position, without
    /// touching the field or the suggestion, opens the Stint with no position.
    @MainActor
    func testManualSubstitutionSkippingPositionDoesNotApplyPreferredPosition() {
        openManualSubstitutionSheet()

        let charlieRow = benchPlayerRow(named: Self.charlie)
        XCTAssertTrue(charlieRow.waitForExistence(timeout: UITestTimeout.short))
        charlieRow.tap()
        XCTAssertTrue(waitForNonExistence(of: manualSubstitutionTitle), "Sheet should dismiss")

        XCTAssertEqual(app.playerRows(status: .active).count, 2, "Charlie should have replaced Alice")
        XCTAssertFalse(anyRowPositionLabel.exists, "The Preferred Position must not be applied unless tapped")
    }

    /// The restyled sheet (#101) names the player going out, shows a Preferred
    /// Position as the row's secondary text, and ends with a note on what a
    /// tap does. The row stays one element read with "Total:".
    @MainActor
    func testManualSubstitutionSheetNamesOutgoingPlayerAndShowsPreferredPosition() {
        // The fixture's first Active row, whose Sub Out opens the sheet.
        let outgoing = "Alice Johnson"
        openManualSubstitutionSheet()

        XCTAssertTrue(
            app.staticTexts["Subbing out \(outgoing)"].waitForExistence(timeout: UITestTimeout.short),
            "The sheet should name the player going out"
        )
        XCTAssertTrue(
            app.staticTexts["Tap a player to sub them in for \(outgoing). Their new Stint starts at 0:00."].exists,
            "The sheet should explain what tapping a player does"
        )
        let charlieRow = benchPlayerRow(named: Self.charlie)
        XCTAssertTrue(charlieRow.waitForExistence(timeout: UITestTimeout.short))
        XCTAssertTrue(
            charlieRow.label.contains(Self.charliePreferredPosition),
            "Charlie's row should show his Preferred Position, not only the chip"
        )
        XCTAssertFalse(
            benchPlayerRow(named: Self.diana).label.contains(Self.charliePreferredPosition),
            "A player without a Preferred Position shows none"
        )

        app.buttons["Cancel"].tap()
        XCTAssertTrue(waitForNonExistence(of: manualSubstitutionTitle), "Cancel should dismiss the sheet")
    }

    // MARK: - Activate with "+"

    @MainActor
    func testActivateOpensStintWithNoPosition() {
        let charlieRow = app.playerRow(status: .bench, named: Self.charlie)
        XCTAssertTrue(charlieRow.waitForExistence(timeout: UITestTimeout.launch), "Fixture Bench should show Charlie")
        scrollIntoView(charlieRow.buttons["Activate"], in: app, maxSwipes: 3, velocity: .slow)
        charlieRow.buttons["Activate"].tap()

        XCTAssertTrue(
            app.playerRow(status: .active, named: Self.charlie).waitForExistence(timeout: UITestTimeout.short),
            "Charlie should now be Active"
        )
        XCTAssertFalse(anyRowPositionLabel.exists, "The Preferred Position must not be applied")
    }
}
