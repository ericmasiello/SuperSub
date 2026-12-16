//
//  PreferredPositionUITests.swift
//  SubTimerUITests
//
//  Created by SubTimer on 12/15/26.
//
//  UI tests for a player's Preferred Position on the current Team (#90): set
//  it from the edit-player sheet, see it on the Settings roster row, change
//  it, and clear it.
//

import XCTest

final class PreferredPositionUITests: XCTestCase {
    /// First player of the fixture roster (sorted by name), so its row is on
    /// screen without scrolling the Settings Form.
    private static let playerName = "Alice Johnson"

    // Standard XCTest UI-test scaffolding; see `SettingsViewUITests.app`.
    // swiftlint:disable:next implicitly_unwrapped_optional
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()

        let settingsTab = app.tabBars.buttons["Settings"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: UITestTimeout.launch))
        settingsTab.tap()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    @MainActor
    func testSetChangeAndClearPreferredPosition() {
        XCTContext.runActivity(named: "A row without a Preferred Position shows only name and status") { _ in
            XCTAssertTrue(app.staticTexts[Self.playerName].waitForExistence(timeout: UITestTimeout.launch))
            XCTAssertFalse(app.staticTexts["Goalie"].exists)
        }

        XCTContext.runActivity(named: "Set a Preferred Position: it shows on the roster row") { _ in
            let field = openEditSheet()
            XCTAssertEqual(field.placeholderValue, "e.g. Goalie")
            field.tap()
            field.typeText("  Goalie ")
            save()
            XCTAssertTrue(
                app.staticTexts["Goalie"].waitForExistence(timeout: UITestTimeout.standard),
                "Trimmed Preferred Position should appear on the roster row"
            )
        }

        XCTContext.runActivity(named: "Change it: the sheet is prefilled and the row updates") { _ in
            let field = openEditSheet()
            XCTAssertEqual(field.value as? String, "Goalie", "Field should be prefilled from the membership")
            replaceText(in: field, with: "Striker")
            save()
            XCTAssertTrue(app.staticTexts["Striker"].waitForExistence(timeout: UITestTimeout.standard))
            XCTAssertFalse(app.staticTexts["Goalie"].exists)
        }

        XCTContext.runActivity(named: "Clear it: the row goes back to name and status only") { _ in
            let field = openEditSheet()
            replaceText(in: field, with: "   ")
            save()
            XCTAssertTrue(waitForNonExistence(of: app.staticTexts["Striker"]))
            XCTAssertTrue(app.staticTexts[Self.playerName].exists)

            let reopened = openEditSheet()
            XCTAssertEqual(
                reopened.value as? String, reopened.placeholderValue,
                "A cleared Preferred Position should reopen as an empty field"
            )
            app.buttons["Cancel"].tap()
        }
    }

    // MARK: - Helpers

    /// Opens the edit sheet for `playerName` and returns its Preferred Position field.
    private func openEditSheet() -> XCUIElement {
        app.buttons["Edit \(Self.playerName)"].tap()
        XCTAssertTrue(app.navigationBars["Edit Player"].waitForExistence(timeout: UITestTimeout.standard))
        let field = app.textFields["editPlayer.preferredPosition"]
        XCTAssertTrue(field.waitForExistence(timeout: UITestTimeout.standard))
        return field
    }

    private func save() {
        app.buttons["Save"].tap()
        XCTAssertTrue(
            waitForNonExistence(of: app.navigationBars["Edit Player"]), "Sheet should dismiss after saving"
        )
    }

    /// Replaces the field's text by tapping at its trailing edge (cursor at
    /// the end) and deleting what's there, as `SettingsViewUITests` does.
    private func replaceText(in field: XCUIElement, with text: String) {
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        let existing = (field.value as? String) ?? ""
        if existing != field.placeholderValue, !existing.isEmpty {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: existing.count))
        }
        field.typeText(text)
    }
}
