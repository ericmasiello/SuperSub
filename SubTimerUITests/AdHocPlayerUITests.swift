//
//  AdHocPlayerUITests.swift
//  SubTimerUITests
//
//  Created by SubTimer on 12/15/26.
//
//  Covers adding an Ad-hoc Player from the Timer screen (#93): they join the
//  back of the Bench, can be subbed in like a Roster player, never show up in
//  Settings' Roster, and are left behind when the next Game starts.
//

import XCTest

final class AdHocPlayerUITests: XCTestCase {
    private static let adHocName = "Sam Guest"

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

    private func adHocNameText() -> XCUIElement {
        app.staticTexts.matching(
            NSPredicate(
                format: "elementType == \(XCUIElement.ElementType.staticText.rawValue) AND label == %@",
                Self.adHocName
            )
        ).firstMatch
    }

    @MainActor
    // swiftlint:disable:next function_body_length
    func testAddAdHocPlayerSubInAndKeepOffRoster() {
        XCTContext.runActivity(named: "Add an Ad-hoc Player by name from the Bench header") { _ in
            let addButton = app.buttons["timer.addAdHocPlayer"]
            XCTAssertTrue(addButton.waitForExistence(timeout: UITestTimeout.launch), "Add player button should exist")
            addButton.tap()

            let nameField = app.textFields["adHocPlayer.name"]
            XCTAssertTrue(nameField.waitForExistence(timeout: UITestTimeout.standard), "Name sheet should appear")
            nameField.tap()
            nameField.typeText(Self.adHocName)
            app.buttons["Add"].tap()
            XCTAssertTrue(waitForNonExistence(of: nameField), "Name sheet should dismiss after adding")
        }

        XCTContext.runActivity(named: "They are at the back of the Bench, marked as a guest") { _ in
            let name = adHocNameText()
            XCTAssertTrue(name.waitForExistence(timeout: UITestTimeout.short), "Ad-hoc Player should be listed")
            XCTAssertTrue(app.staticTexts["Guest for this Game"].exists, "Ad-hoc Player's row should be marked")

            // Fixture Bench is Charlie Brown, Diana Prince; the new player joins after them.
            let lastRosterBenchPlayer = app.staticTexts["Diana Prince"]
            XCTAssertGreaterThan(
                name.frame.minY, lastRosterBenchPlayer.frame.minY, "Ad-hoc Player should be at the back of the Bench"
            )
        }

        XCTContext.runActivity(named: "Sub them in for an Active player") { _ in
            let activeMoreButtons = app.buttons.matching(
                NSPredicate(format: "identifier == 'player.row.active' AND label == 'More'")
            )
            XCTAssertTrue(activeMoreButtons.firstMatch.waitForExistence(timeout: UITestTimeout.standard))
            activeMoreButtons.element(boundBy: 0).tap()

            let substituteOut = app.buttons["Substitute Out"]
            XCTAssertTrue(substituteOut.waitForExistence(timeout: UITestTimeout.standard))
            substituteOut.tap()

            let sheetTitle = app.navigationBars["Select Player to Sub In"]
            XCTAssertTrue(sheetTitle.waitForExistence(timeout: UITestTimeout.standard))
            // The sheet's rows combine name and "Total:"; that keeps the match off the
            // Timer's own bench row controls, which also carry the player's name.
            let option = app.buttons.matching(
                NSPredicate(format: "label CONTAINS %@ AND label CONTAINS 'Total:'", Self.adHocName)
            ).firstMatch
            XCTAssertTrue(option.waitForExistence(timeout: UITestTimeout.standard), "Ad-hoc Player should be offered")
            option.tap()
            XCTAssertTrue(waitForNonExistence(of: sheetTitle), "Substitution sheet should dismiss")

            let benchHeader = app.staticTexts["Bench"]
            XCTAssertTrue(adHocNameText().waitForExistence(timeout: UITestTimeout.short))
            XCTAssertLessThan(
                adHocNameText().frame.minY, benchHeader.frame.minY, "Ad-hoc Player should now be Active"
            )
            XCTAssertTrue(app.staticTexts["Guest for this Game"].exists, "Active row should stay marked")
        }

        XCTContext.runActivity(named: "They never appear in Settings' Roster") { _ in
            app.tabBars.buttons["Settings"].tap()
            XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: UITestTimeout.standard))
            XCTAssertTrue(app.staticTexts["Alice Johnson"].waitForExistence(timeout: UITestTimeout.short))
            XCTAssertFalse(adHocNameText().exists, "Ad-hoc Player should not be on the Roster")
        }

        XCTContext.runActivity(named: "After Clear Current Session, the next Game leaves them out") { _ in
            // Settings is a lazy Form; scroll until the row is materialized.
            let clearButton = app.buttons["Clear Current Session"]
            for _ in 0..<5 where !clearButton.isHittable {
                app.swipeUp()
            }
            clearButton.tap()
            let alert = app.alerts["Clear Current Session"]
            XCTAssertTrue(alert.waitForExistence(timeout: UITestTimeout.short))
            alert.buttons["Clear"].tap()
            XCTAssertTrue(waitForNonExistence(of: alert))

            app.tabBars.buttons["Timer"].tap()
            XCTAssertTrue(app.staticTexts["Alice Johnson"].waitForExistence(timeout: UITestTimeout.standard))
            XCTAssertTrue(waitForNonExistence(of: adHocNameText()), "Next Game should not include the Ad-hoc Player")
        }
    }
}
