//
//  IncomingPositionUITests.swift
//  SubTimerUITests
//
//  Created by SubTimer on 12/15/26.
//
//  UI tests for the optional position offered when activating a benched
//  player or picking the incoming player of a Manual Substitution (#92):
//  a typed position or a tapped Preferred Position suggestion lands on the
//  new Stint, and skipping the field opens the Stint with no position.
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

    private func rowActionButtons(status: String) -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "identifier == 'player.row.\(status)' AND label == 'More'"))
    }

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

    /// Opens the Manual Substitution sheet for the first Active player.
    private func openManualSubstitutionSheet() {
        let activeButton = rowActionButtons(status: "active").firstMatch
        XCTAssertTrue(
            activeButton.waitForExistence(timeout: UITestTimeout.launch),
            "Expected Active rows from the seeded fixture"
        )
        activeButton.tap()
        let substituteOut = app.buttons["Substitute Out"]
        XCTAssertTrue(substituteOut.waitForExistence(timeout: UITestTimeout.standard))
        substituteOut.tap()
        XCTAssertTrue(
            manualSubstitutionTitle.waitForExistence(timeout: UITestTimeout.standard),
            "Manual substitution sheet should appear"
        )
    }

    /// Opens the actions sheet of the bench player at `index`, titled `name`.
    private func openBenchActionsSheet(at index: Int, named name: String) {
        let button = rowActionButtons(status: "bench").element(boundBy: index)
        XCTAssertTrue(
            button.waitForExistence(timeout: UITestTimeout.launch),
            "Expected a bench row at index \(index) from the seeded fixture"
        )
        button.tap()
        XCTAssertTrue(
            app.navigationBars[name].waitForExistence(timeout: UITestTimeout.standard),
            "Bench row \(index) should be \(name)"
        )
    }

    /// Taps Activate Player and waits for the sheet to dismiss.
    private func activateFromActionsSheet() {
        let activateButton = app.buttons["Activate Player"]
        XCTAssertTrue(activateButton.waitForExistence(timeout: UITestTimeout.short))
        activateButton.tap()
        XCTAssertTrue(waitForNonExistence(of: activateButton), "Actions sheet should dismiss")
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

        XCTAssertEqual(rowActionButtons(status: "active").count, 2, "Charlie should have replaced Alice")
        XCTAssertFalse(anyRowPositionLabel.exists, "The Preferred Position must not be applied unless tapped")
    }

    // MARK: - Activate from the player actions sheet

    @MainActor
    func testActivateWithPreferredPositionSuggestion() {
        openBenchActionsSheet(at: 0, named: Self.charlie)

        let field = app.textFields["player.actions.incomingPosition"]
        XCTAssertTrue(field.waitForExistence(timeout: UITestTimeout.short), "Sheet should offer a Position field")
        XCTAssertNotEqual(
            field.value as? String, Self.charliePreferredPosition,
            "The Preferred Position must not be filled in automatically"
        )
        let suggestion = app.buttons["Use Preferred Position \(Self.charliePreferredPosition)"]
        XCTAssertTrue(suggestion.exists, "Charlie's Preferred Position should be offered as a suggestion")
        suggestion.tap()
        XCTAssertEqual(field.value as? String, Self.charliePreferredPosition, "Tapping the suggestion fills the field")

        activateFromActionsSheet()
        XCTAssertTrue(
            rowPositionLabel(Self.charliePreferredPosition).waitForExistence(timeout: UITestTimeout.short),
            "Charlie's new Active row should show the suggested position"
        )
    }

    @MainActor
    func testActivateWithTypedPosition() {
        openBenchActionsSheet(at: 1, named: Self.diana)

        let field = app.textFields["player.actions.incomingPosition"]
        XCTAssertTrue(field.waitForExistence(timeout: UITestTimeout.short), "Sheet should offer a Position field")
        XCTAssertFalse(
            app.buttons["incomingPosition.suggestion"].exists,
            "A player without a Preferred Position gets no suggestion"
        )
        field.tap()
        field.typeText("Goalie\n")

        activateFromActionsSheet()
        XCTAssertTrue(
            rowPositionLabel("Goalie").waitForExistence(timeout: UITestTimeout.short),
            "Diana's new Active row should show the typed position"
        )
    }

    @MainActor
    func testActivateSkippingPositionOpensStintWithNoPosition() {
        openBenchActionsSheet(at: 0, named: Self.charlie)
        activateFromActionsSheet()

        XCTAssertTrue(
            rowActionButtons(status: "active").element(boundBy: 2).waitForExistence(timeout: UITestTimeout.short),
            "Charlie should now be Active"
        )
        XCTAssertFalse(anyRowPositionLabel.exists, "The Preferred Position must not be applied unless tapped")
    }
}
