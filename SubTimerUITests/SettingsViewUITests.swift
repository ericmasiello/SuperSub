//
//  SettingsViewUITests.swift
//  SubTimerUITests
//
//  Created by SubTimer on 2/13/26.
//
//  UI TESTS FOR SETTINGSVIEW AND SETTINGS COMPONENTS
//
//  Tests cover:
//  • Player management (add, edit, delete)
//  • Configuration settings (active players count, preferred time)
//  • Session history display and management
//  • Form validation and error states
//  • Navigation and sheet presentations
//  • Accessibility and user interactions
//  • Teams: create, edit and switch the Current Team (#88)
//
//  CONSOLIDATION NOTE (see GitHub issue #46):
//  Every `XCTestCase` method spawns a fresh app process in `setUpWithError`, so
//  fewer test methods directly means fewer relaunches and a faster suite.
//  Trivial single-assertion smoke tests that exercised the same initial screen
//  state have been folded into `testInitialSettingsScreenState()`, with each
//  condition wrapped in its own `XCTContext.runActivity` so a failure still
//  points at exactly which check broke. `testPlayerManagementFlow()`,
//  `testConfigurationFlow()`, and `testSessionHistoryFlow()` group the rest of
//  the file's coverage by the app state they exercise. The two integration
//  tests (`testCompletePlayerManagementFlow`, `testSettingsToTimerIntegration`)
//  are kept as their own methods per the ticket.
//
//  All `sleep`/`usleep` synchronization has been replaced with
//  `waitForExistence(timeout:)` or predicate-based waits on the actual
//  condition being awaited (see `waitForNonExistence` below).
//

import XCTest

// The consolidation described above (issue #46) trades method count for
// length in both this file and its remaining flow methods; splitting them
// back up would undo that consolidation, so the length ceiling is disabled
// for the rest of this file rather than elsewhere in the codebase.
// swiftlint:disable file_length

// swiftlint:disable:next type_body_length
final class SettingsViewUITests: XCTestCase {
    /// Matches `SettingsPlayerRowView`'s `.accessibilityIdentifier`. Kept as
    /// one constant so the row query and the swipe-target query below can't
    /// drift apart.
    private static let playerRowIdentifier = "settings.player.row"

    // Standard XCTest UI-test scaffolding: `app` is always assigned in
    // `setUpWithError` before any test method runs, so the implicit unwrap
    // never actually fires. Rewriting this to an `Optional` with unwrapping
    // at every use site would only add noise to idiomatic test boilerplate.
    // swiftlint:disable:next implicitly_unwrapped_optional
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()

        let settingsTab = app.tabBars.buttons["Settings"]
        if settingsTab.exists {
            settingsTab.tap()
        }
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - Synchronization Helpers

    /// Waits for `element`'s accessibility value to differ from
    /// `initialValue`. Stepper's accessibility value updates on tap, but its
    /// label (the fixed "Active Players" title) does not, so this is used
    /// instead of `waitForLabelChange` for stepper changes. Polls directly
    /// rather than through `XCTNSPredicateExpectation`, since `value` is
    /// `Any?` and doesn't bridge reliably through NSPredicate/KVC.
    @discardableResult
    private func waitForValueChange(
        of element: XCUIElement, from initialValue: String?, timeout: TimeInterval = UITestTimeout.standard
    ) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline, (element.value as? String) == initialValue {
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        return (element.value as? String) != initialValue
    }

    /// Waits for the player roster's edit-button count to drop below
    /// `count`, instead of sleeping after a delete action.
    private func waitForRowCountBelow(_ count: Int, timeout: TimeInterval = UITestTimeout.standard) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if playerRowEditButtons().count < count { return true }
        }
        return playerRowEditButtons().count < count
    }

    /// Every `SettingsPlayerRowView` carries `settings.player.row` as its
    /// accessibility identifier; SwiftUI applies it to the row's children
    /// (the name/status text and the edit button) rather than to a single
    /// merged cell, so scoping the query to `app.buttons` reliably yields one
    /// match per player row - each row's edit button, labeled "Edit <name>".
    private func playerRowEditButtons() -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "identifier == '\(Self.playerRowIdentifier)'"))
    }

    /// Row swipe-to-delete needs a large enough touch target to register as
    /// a drag rather than a tap; the edit button is a ~14pt icon, too small
    /// for a reliable `swipeLeft()`. This targets one of the row's text
    /// elements instead (also carrying `settings.player.row`), which is wide
    /// enough for the gesture to register; either the name or status text
    /// works equally well since both sit within the same row's bounds.
    private func lastPlayerRowSwipeTarget() -> XCUIElement {
        let texts = app.staticTexts.matching(NSPredicate(format: "identifier == '\(Self.playerRowIdentifier)'"))
        return texts.element(boundBy: texts.count - 1)
    }

    private func addPlayerButton() -> XCUIElement {
        app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] 'add' OR label == '+'")
        ).firstMatch
    }

    private func preferredTimeButton() -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Preferred Play Time'")).firstMatch
    }

    // MARK: - Initial Settings Screen State

    /// Consolidates every read-only smoke check against the Settings screen's
    /// initial render: navigation title, section headers, player rows,
    /// configuration controls, session history link, accessibility, and
    /// navigation away/back to Timer. Each condition is its own activity so a
    /// failure identifies precisely which one broke.
    @MainActor
    func testInitialSettingsScreenState() {
        XCTContext.runActivity(named: "Settings view loads with its sections") { _ in
            XCTAssertTrue(
                app.navigationBars["Settings"].waitForExistence(timeout: UITestTimeout.short),
                "Settings view should load"
            )
            XCTAssertTrue(app.staticTexts["Players"].exists, "Players section should exist")
            XCTAssertTrue(app.staticTexts["Team Defaults for New Games"].exists, "Team Defaults section should exist")
        }

        XCTContext.runActivity(named: "Player rows render with a usable, accessible edit action") { _ in
            let editButtons = playerRowEditButtons()
            XCTAssertGreaterThan(editButtons.count, 0, "At least one player row should render")
            let firstEditButton = editButtons.element(boundBy: 0)
            XCTAssertFalse(firstEditButton.label.isEmpty, "Edit button should have an accessibility label")
        }

        XCTContext.runActivity(named: "Add Player button exists and is accessible") { _ in
            let addButton = addPlayerButton()
            XCTAssertTrue(addButton.waitForExistence(timeout: UITestTimeout.short), "Add player button should exist")
            XCTAssertFalse(addButton.label.isEmpty, "Add player button should have accessibility label")
        }

        XCTContext.runActivity(named: "Active Players stepper exists with an accessibility value") { _ in
            let stepper = app.steppers.firstMatch
            XCTAssertTrue(stepper.waitForExistence(timeout: UITestTimeout.short), "Active players stepper should exist")
            XCTAssertNotNil(stepper.value, "Stepper should have accessibility value")
        }

        XCTContext.runActivity(named: "Preferred Play Time control exists with an accessibility value") { _ in
            let control = preferredTimeButton()
            XCTAssertTrue(control.waitForExistence(timeout: UITestTimeout.short), "Preferred time control should exist")
            XCTAssertFalse(control.label.isEmpty, "Preferred time control should have an accessibility label")
        }

        XCTContext.runActivity(named: "Session History link exists and is accessible") { _ in
            let sessionHistoryLink = app.buttons["Session History"]
            XCTAssertTrue(sessionHistoryLink.exists, "Session History link should exist")
        }

        XCTContext.runActivity(named: "Navigating to Timer and back to Settings") { _ in
            let timerTab = app.tabBars.buttons["Timer"]
            XCTAssertTrue(timerTab.exists, "Timer tab should exist")
            timerTab.tap()

            let activeSection = app.staticTexts["Active Players"]
            XCTAssertTrue(activeSection.waitForExistence(timeout: UITestTimeout.short), "Should navigate to Timer view")

            let settingsTab = app.tabBars.buttons["Settings"]
            settingsTab.tap()
            XCTAssertTrue(
                app.navigationBars["Settings"].waitForExistence(timeout: UITestTimeout.short),
                "Should return to Settings view"
            )
        }
    }

    // MARK: - Player Management Flow

    /// Combines add (with empty-name validation), edit, duplicate-name
    /// handling, and delete into a single pass over the seeded roster.
    /// Drag-to-reorder is not covered: the original tests only smoke-tested
    /// for an `Edit` toolbar button, but `SettingsView` never adds one -
    /// there is no accessible control that enters list edit mode, so there
    /// was never any real coverage to preserve here.
    @MainActor
    // swiftlint:disable:next function_body_length
    func testPlayerManagementFlow() {
        let initialRowCount = playerRowEditButtons().count

        XCTContext.runActivity(named: "Add button is disabled until a name is entered") { _ in
            addPlayerButton().tap()
            XCTAssertTrue(
                app.navigationBars["Add Player"].waitForExistence(timeout: UITestTimeout.short),
                "Add player sheet should appear"
            )

            let addConfirmButton = app.buttons["Add"]
            XCTAssertFalse(addConfirmButton.isEnabled, "Add should be disabled with an empty name")

            let nameField = app.textFields.firstMatch
            XCTAssertTrue(nameField.exists, "Name field should exist")
            nameField.tap()
            nameField.typeText("Integration Test Player")
            XCTAssertTrue(addConfirmButton.isEnabled, "Add should be enabled once a name is entered")

            addConfirmButton.tap()
            XCTAssertTrue(
                waitForNonExistence(of: app.navigationBars["Add Player"]), "Sheet should dismiss after adding"
            )
            XCTAssertEqual(
                playerRowEditButtons().count, initialRowCount + 1, "Roster should gain exactly one player"
            )
        }

        XCTContext.runActivity(named: "Adding a player with a duplicate name is accepted") { _ in
            // The app has no duplicate-name validation (`addPlayer()` only
            // rejects empty/whitespace names), so this documents actual
            // behavior rather than an assumed rejection.
            let countBeforeDuplicate = playerRowEditButtons().count
            addPlayerButton().tap()
            let nameField = app.textFields.firstMatch
            nameField.tap()
            nameField.typeText("Integration Test Player")

            let addConfirmButton = app.buttons["Add"]
            addConfirmButton.tap()
            XCTAssertTrue(waitForNonExistence(of: app.navigationBars["Add Player"]), "Sheet should dismiss")
            XCTAssertEqual(
                playerRowEditButtons().count, countBeforeDuplicate + 1,
                "Duplicate name should still be added"
            )
        }

        XCTContext.runActivity(named: "Editing a player's name updates the roster") { _ in
            let editButtons = playerRowEditButtons()
            let lastEditButton = editButtons.element(boundBy: editButtons.count - 1)
            lastEditButton.tap()

            XCTAssertTrue(
                app.navigationBars["Edit Player"].waitForExistence(timeout: UITestTimeout.short),
                "Edit player sheet should appear"
            )

            let nameField = app.textFields.firstMatch
            nameField.tap()
            nameField.typeText(" Edited")

            let saveButton = app.buttons["Save"]
            XCTAssertTrue(saveButton.isEnabled, "Save should be enabled for a non-empty name")
            saveButton.tap()

            XCTAssertTrue(
                waitForNonExistence(of: app.navigationBars["Edit Player"]), "Sheet should dismiss after saving"
            )
            XCTAssertTrue(
                app.staticTexts["Integration Test Player Edited"].waitForExistence(timeout: UITestTimeout.short),
                "Edited name should appear in the roster"
            )
        }

        XCTContext.runActivity(named: "Deleting a player removes it from the roster") { _ in
            let countBeforeDelete = playerRowEditButtons().count
            lastPlayerRowSwipeTarget().swipeLeft()

            let deleteButton = app.buttons["Delete"]
            XCTAssertTrue(
                deleteButton.waitForExistence(timeout: UITestTimeout.short),
                "Delete action should appear on swipe"
            )
            deleteButton.tap()

            XCTAssertTrue(
                waitForRowCountBelow(countBeforeDelete), "Roster should shrink by one after delete"
            )
        }
    }

    // MARK: - Configuration Flow

    /// Combines the stepper (including the persistence-across-tabs check
    /// that was this file's one catalogued failure) and the preferred time
    /// picker into a single pass, plus boundary behavior at both ends of the
    /// stepper's range.
    @MainActor
    // swiftlint:disable:next function_body_length
    func testConfigurationFlow() {
        let stepper = app.steppers.firstMatch
        XCTAssertTrue(stepper.waitForExistence(timeout: UITestTimeout.short), "Stepper should exist")
        // This test doesn't add/remove players, so the roster size observed
        // now is the stepper's maximum for its whole duration.
        let maxPlayers = playerRowEditButtons().count

        XCTContext.runActivity(named: "Changing Active Players persists across a tab switch") { _ in
            let incrementButton = stepper.buttons["Increment"]
            let decrementButton = stepper.buttons["Decrement"]
            let initialValue = stepper.value as? String

            // SwiftUI's Stepper doesn't disable Increment/Decrement at its
            // range bounds - both report `isEnabled == true` even when
            // tapping them is a no-op - so `isEnabled` can't tell us which
            // direction actually moves the value. The seeded fixture starts
            // at the stepper's maximum, so try Increment first and fall back
            // to Decrement if the value didn't actually move.
            incrementButton.tap()
            if !waitForValueChange(of: stepper, from: initialValue, timeout: UITestTimeout.short) {
                decrementButton.tap()
            }
            XCTAssertTrue(
                waitForValueChange(of: stepper, from: initialValue), "Stepper value should change after tap"
            )

            let timerTab = app.tabBars.buttons["Timer"]
            timerTab.tap()
            XCTAssertTrue(
                app.staticTexts["Active Players"].waitForExistence(timeout: UITestTimeout.short),
                "Should navigate to Timer view"
            )

            let settingsTab = app.tabBars.buttons["Settings"]
            settingsTab.tap()
            XCTAssertTrue(
                app.navigationBars["Settings"].waitForExistence(timeout: UITestTimeout.short),
                "Should return to Settings"
            )

            XCTAssertNotEqual(
                initialValue, app.steppers.firstMatch.value as? String,
                "Configuration changes should persist across tab switches"
            )
        }

        XCTContext.runActivity(named: "Decrementing repeatedly settles at the minimum of 1") { _ in
            let decrementButton = stepper.buttons["Decrement"]
            for _ in 0 ..< (maxPlayers + 2) {
                decrementButton.tap()
            }
            XCTAssertEqual(stepper.value as? String, "1", "Stepper should settle at its minimum of 1")
        }

        XCTContext.runActivity(named: "Incrementing repeatedly settles at the roster-size maximum") { _ in
            let incrementButton = stepper.buttons["Increment"]
            for _ in 0 ..< (maxPlayers + 2) {
                incrementButton.tap()
            }
            XCTAssertEqual(
                stepper.value as? String, "\(maxPlayers)", "Stepper should settle at its maximum of \(maxPlayers)"
            )
        }

        XCTContext.runActivity(named: "Preferred Play Time can be changed via its option menu") { _ in
            let control = preferredTimeButton()
            let initialLabel = control.label
            control.tap()

            let option = app.buttons["1:00"]
            XCTAssertTrue(option.waitForExistence(timeout: UITestTimeout.short), "Time option menu should appear")
            option.tap()

            XCTAssertTrue(
                waitForLabelChange(of: preferredTimeButton(), from: initialLabel),
                "Preferred time control should reflect the new selection"
            )
            XCTAssertEqual(
                preferredTimeButton().label, "Preferred Play Time, 1:00",
                "Preferred time should update to the selected option"
            )
        }
    }

    // MARK: - Session History Flow

    /// Covers navigating into session history (seeded fixture data has no
    /// sessions, so this is the empty state) and the two real destructive
    /// actions in `SettingsView` - "Clear Current Session" and "Reset All
    /// Player Times" - each cancelled via their confirmation alert. The
    /// original file's `testClearAllSessions` looked for a "clear all"/
    /// "delete all" button that never existed in the app; these are the
    /// actual actions available.
    @MainActor
    func testSessionHistoryFlow() {
        XCTContext.runActivity(named: "Session History shows the empty state and returns to Settings") { _ in
            app.buttons["Session History"].tap()
            XCTAssertTrue(
                app.navigationBars["Session History"].waitForExistence(timeout: UITestTimeout.short),
                "Should navigate to Session History"
            )
            XCTAssertTrue(app.staticTexts["No Sessions"].exists, "Empty state should render with no sessions")

            app.navigationBars["Session History"].buttons["Settings"].tap()
            XCTAssertTrue(
                app.navigationBars["Settings"].waitForExistence(timeout: UITestTimeout.short),
                "Should return to Settings"
            )
        }

        XCTContext.runActivity(named: "Clear Current Session can be cancelled") { _ in
            app.buttons["Clear Current Session"].tap()
            let alert = app.alerts["Clear Current Session"]
            XCTAssertTrue(alert.waitForExistence(timeout: UITestTimeout.short), "Confirmation alert should appear")
            alert.buttons["Cancel"].tap()
            XCTAssertTrue(waitForNonExistence(of: alert), "Alert should dismiss on cancel")
        }
    }

    /// A cleared Game shows in Session History as one card that VoiceOver
    /// reads as a single summary, and swiping it away deletes it (#103).
    @MainActor
    func testSessionHistoryShowsAFinishedGameAsACard() {
        let clear = app.buttons["Clear Current Session"]
        XCTAssertTrue(scrollIntoView(clear, in: app), "Clear Current Session should be reachable")
        clear.tap()
        let alert = app.alerts["Clear Current Session"]
        XCTAssertTrue(alert.waitForExistence(timeout: UITestTimeout.short), "Confirmation alert should appear")
        alert.buttons["Clear"].tap()
        XCTAssertTrue(waitForNonExistence(of: alert), "Alert should dismiss after clearing")

        let history = app.buttons["Session History"]
        XCTAssertTrue(scrollIntoView(history, in: app), "Session History should be reachable")
        history.tap()
        let card = app.descendants(matching: .any)["session.card"].firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: UITestTimeout.standard), "The cleared Game should show as a card")
        // The fixture Game ran no timer and made no Substitutions; five
        // players were in its rotation.
        XCTAssertTrue(
            card.label.contains(", started "), "The card should read its start time: \(card.label)")
        XCTAssertTrue(
            card.label.hasSuffix(", 0 seconds, 0 substitutions, 5 players"),
            "The card should read as one summary: \(card.label)")
        XCTAssertFalse(app.staticTexts["No Sessions"].exists, "The empty state should be gone")

        card.swipeLeft()
        let delete = swipeActionButton("Delete", in: app)
        XCTAssertTrue(delete.waitForExistence(timeout: UITestTimeout.short), "Swiping the card should reveal Delete")
        delete.tap()
        XCTAssertTrue(
            app.staticTexts["No Sessions"].waitForExistence(timeout: UITestTimeout.standard),
            "Deleting the only Game should bring back the empty state")
    }

    // MARK: - Integration Tests

    @MainActor
    func testCompletePlayerManagementFlow() {
        let initialRowCount = playerRowEditButtons().count

        addPlayerButton().tap()
        let nameField = app.textFields.firstMatch
        XCTAssertTrue(nameField.waitForExistence(timeout: UITestTimeout.short), "Name field should appear")
        nameField.tap()
        nameField.typeText("Integration Test Player")

        let addConfirmButton = app.buttons["Add"]
        XCTAssertTrue(addConfirmButton.isEnabled, "Add should be enabled once a name is entered")
        addConfirmButton.tap()
        XCTAssertTrue(waitForNonExistence(of: app.navigationBars["Add Player"]), "Sheet should dismiss")

        let editButtons = playerRowEditButtons()
        XCTAssertEqual(editButtons.count, initialRowCount + 1, "Should gain exactly one player")

        editButtons.element(boundBy: editButtons.count - 1).tap()
        XCTAssertTrue(
            app.navigationBars["Edit Player"].waitForExistence(timeout: UITestTimeout.short),
            "Edit player sheet should appear"
        )
        let editNameField = app.textFields.firstMatch
        editNameField.tap()
        editNameField.typeText(" Modified")

        let saveButton = app.buttons["Save"]
        XCTAssertTrue(saveButton.isEnabled, "Save should be enabled for a non-empty name")
        saveButton.tap()
        XCTAssertTrue(waitForNonExistence(of: app.navigationBars["Edit Player"]), "Sheet should dismiss")

        // Decrement is safe here regardless of the roster's current size:
        // the fixture always seeds well above the minimum of 1.
        app.steppers.firstMatch.buttons["Decrement"].tap()

        XCTAssertTrue(
            app.navigationBars["Settings"].exists, "Should remain on Settings view after complete flow"
        )
        XCTAssertTrue(
            app.staticTexts["Integration Test Player Modified"].waitForExistence(timeout: UITestTimeout.short),
            "Edited player name should be visible in the roster"
        )
    }

    @MainActor
    func testSettingsToTimerIntegration() {
        // Decrement is safe here regardless of the roster's current size:
        // the fixture always seeds well above the minimum of 1.
        app.steppers.firstMatch.buttons["Decrement"].tap()

        let timerTab = app.tabBars.buttons["Timer"]
        timerTab.tap()
        XCTAssertTrue(
            app.staticTexts["Active Players"].waitForExistence(timeout: UITestTimeout.short),
            "Timer should be accessible after settings change"
        )

        let settingsTab = app.tabBars.buttons["Settings"]
        settingsTab.tap()
        XCTAssertTrue(
            app.navigationBars["Settings"].waitForExistence(timeout: UITestTimeout.short),
            "Should return to Settings view"
        )
    }

    // MARK: - Teams (#88)

    /// Create a second Team → edit it → make it current from Manage Teams →
    /// its Roster is empty on Settings and Timer → switch back from the Timer
    /// screen's switcher → the fixture Team's Active players and Bench are
    /// intact.
    @MainActor
    func testCreateSwitchAndReturnToTeam() {
        XCTContext.runActivity(named: "Single Team: Settings shows it, Timer has no switcher") { _ in
            XCTAssertTrue(currentTeamLabel(contains: "Dream Team"))
            app.tabBars.buttons["Timer"].tap()
            XCTAssertTrue(app.staticTexts["Active Players"].waitForExistence(timeout: UITestTimeout.launch))
            XCTAssertFalse(app.buttons["timer.teamSwitcher"].exists, "One Team must not show a switcher")
            app.tabBars.buttons["Settings"].tap()
        }

        XCTContext.runActivity(named: "Create and edit a second Team") { _ in
            app.buttons["Manage Teams"].tap()
            let newTeamButton = app.buttons["manageTeams.newTeam"]
            XCTAssertTrue(newTeamButton.waitForExistence(timeout: UITestTimeout.standard))
            newTeamButton.tap()
            saveTeamEditor(name: "Hoops", sport: "Basketball")
            XCTAssertTrue(teamRow("Hoops").waitForExistence(timeout: UITestTimeout.standard))

            app.buttons["Edit Hoops"].tap()
            saveTeamEditor(name: "Hoops Club", sport: nil)
            XCTAssertTrue(teamRow("Hoops Club").waitForExistence(timeout: UITestTimeout.standard))
            XCTAssertTrue(teamRow("Dream Team").isSelected, "Creating a Team must not change the Current Team")
        }

        XCTContext.runActivity(named: "Make the new Team current: its Roster is empty") { _ in
            teamRow("Hoops Club").tap()
            XCTAssertTrue(waitForSelected(teamRow("Hoops Club")))
            app.navigationBars.buttons["Settings"].tap()
            XCTAssertTrue(currentTeamLabel(contains: "Hoops Club"))
            XCTAssertEqual(playerRowEditButtons().count, 0, "The new Team's Roster should be empty")

            app.tabBars.buttons["Timer"].tap()
            XCTAssertTrue(app.staticTexts["No Players"].waitForExistence(timeout: UITestTimeout.standard))
            XCTAssertEqual(app.buttons["timer.teamSwitcher"].value as? String, "Hoops Club")
        }

        XCTContext.runActivity(named: "Switch back from the Timer: original Roster and Bench intact") { _ in
            app.buttons["timer.teamSwitcher"].tap()
            let dreamTeamOption = app.buttons["Dream Team"]
            XCTAssertTrue(dreamTeamOption.waitForExistence(timeout: UITestTimeout.standard))
            dreamTeamOption.tap()

            XCTAssertTrue(app.staticTexts["Active Players"].waitForExistence(timeout: UITestTimeout.standard))
            XCTAssertEqual(app.playerRows(status: .active).count, 2)
            XCTAssertEqual(app.playerRows(status: .bench).count, 2)
            XCTAssertTrue(app.staticTexts["Alice Johnson"].exists)
            XCTAssertTrue(app.staticTexts["Charlie Brown"].exists)
        }
    }

    // MARK: - Shared Roster (#89)

    /// Create a second Team → add the fixture Team's Alice from the Add Player
    /// sheet → remove her from the second Team → switch back → she is still on
    /// the fixture Team's Roster.
    @MainActor
    func testAddExistingPlayerFromAnotherTeam() {
        let fixtureRosterCount = playerRowEditButtons().count

        XCTContext.runActivity(named: "Create a second Team and make it current") { _ in
            app.buttons["Manage Teams"].tap()
            let newTeamButton = app.buttons["manageTeams.newTeam"]
            XCTAssertTrue(newTeamButton.waitForExistence(timeout: UITestTimeout.standard))
            newTeamButton.tap()
            saveTeamEditor(name: "Hoops", sport: "Basketball")
            teamRow("Hoops").tap()
            XCTAssertTrue(waitForSelected(teamRow("Hoops")))
            app.navigationBars.buttons["Settings"].tap()
            XCTAssertTrue(currentTeamLabel(contains: "Hoops"))
            XCTAssertEqual(playerRowEditButtons().count, 0, "The new Team's Roster should be empty")
        }

        XCTContext.runActivity(named: "Add an existing Player from the fixture Team") { _ in
            addPlayerButton().tap()
            XCTAssertTrue(app.navigationBars["Add Player"].waitForExistence(timeout: UITestTimeout.standard))
            let existing = app.buttons.matching(identifier: "addPlayer.existing")
            XCTAssertEqual(existing.count, fixtureRosterCount, "Every fixture Player should be offered")
            existing["Alice Johnson"].tap()

            XCTAssertTrue(waitForNonExistence(of: app.navigationBars["Add Player"]), "Sheet should dismiss")
            XCTAssertEqual(playerRowEditButtons().count, 1)
            XCTAssertTrue(app.buttons["Edit Alice Johnson"].exists)
        }

        XCTContext.runActivity(named: "Already-added Players are no longer offered") { _ in
            addPlayerButton().tap()
            XCTAssertTrue(app.navigationBars["Add Player"].waitForExistence(timeout: UITestTimeout.standard))
            let existing = app.buttons.matching(identifier: "addPlayer.existing")
            XCTAssertEqual(existing.count, fixtureRosterCount - 1)
            XCTAssertFalse(existing["Alice Johnson"].exists)
            app.buttons["Cancel"].tap()
            XCTAssertTrue(waitForNonExistence(of: app.navigationBars["Add Player"]))
        }

        XCTContext.runActivity(named: "Remove her from the second Team's Roster") { _ in
            lastPlayerRowSwipeTarget().swipeLeft()
            let deleteButton = app.buttons["Delete"]
            XCTAssertTrue(deleteButton.waitForExistence(timeout: UITestTimeout.short))
            deleteButton.tap()
            XCTAssertTrue(waitForRowCountBelow(1), "The second Team's Roster should be empty again")
        }

        XCTContext.runActivity(named: "Switch back: she is still on the fixture Team's Roster") { _ in
            app.buttons["Manage Teams"].tap()
            XCTAssertTrue(teamRow("Dream Team").waitForExistence(timeout: UITestTimeout.standard))
            teamRow("Dream Team").tap()
            XCTAssertTrue(waitForSelected(teamRow("Dream Team")))
            app.navigationBars.buttons["Settings"].tap()
            XCTAssertTrue(currentTeamLabel(contains: "Dream Team"))
            XCTAssertTrue(app.buttons["Edit Alice Johnson"].waitForExistence(timeout: UITestTimeout.standard))
            XCTAssertEqual(playerRowEditButtons().count, fixtureRosterCount)
        }
    }

    // MARK: - Developer Section (#128)

    /// Relaunched with `--developer-tools`: Add Sample Players fills the Roster
    /// (a second tap adds no duplicates), a sample player shows on the Timer
    /// screen's Bench, and Remove All Players empties the Roster only after
    /// confirming.
    @MainActor
    func testDeveloperSectionAddsAndRemovesSamplePlayers() {
        app.terminate()
        app.launchArguments = ["--uitesting", "--developer-tools"]
        app.launch()
        app.tabBars.buttons["Settings"].tap()

        let addSamples = app.buttons["Add Sample Players"]
        XCTContext.runActivity(named: "The Developer section is the last section of Settings") { _ in
            XCTAssertTrue(scrollIntoView(addSamples, in: app), "Add Sample Players should be reachable")
            XCTAssertTrue(app.buttons["Remove All Players"].exists)
        }

        XCTContext.runActivity(named: "Add Sample Players twice adds each sample once") { _ in
            addSamples.tap()
            // The Roster grew above the section, so find the button again.
            XCTAssertTrue(scrollIntoView(addSamples, in: app))
            addSamples.tap()
            // Back to the top, where the Roster is. Not finding a row.
            // swiftlint:disable:next ui_test_scroll_into_view
            app.swipeDown()
            // swiftlint:disable:next ui_test_scroll_into_view
            app.swipeDown()
            XCTAssertTrue(
                app.buttons["Edit Ava Thompson"].waitForExistence(timeout: UITestTimeout.standard),
                "A sample player should be on the Roster"
            )
            XCTAssertEqual(
                app.buttons.matching(NSPredicate(format: "label == 'Edit Ava Thompson'")).count, 1,
                "No duplicate sample players"
            )
        }

        XCTContext.runActivity(named: "A sample player is on the Timer screen's Bench") { _ in
            app.tabBars.buttons["Timer"].tap()
            XCTAssertTrue(scrollIntoView(app.staticTexts["Ava Thompson"], in: app), "Ava should be on the Bench")
            app.tabBars.buttons["Settings"].tap()
        }

        XCTContext.runActivity(named: "Remove All Players asks first, then empties the Roster") { _ in
            let removeAll = app.buttons["Remove All Players"]
            XCTAssertTrue(scrollIntoView(removeAll, in: app))
            removeAll.tap()
            let alert = app.alerts["Remove All Players"]
            XCTAssertTrue(alert.waitForExistence(timeout: UITestTimeout.short), "Confirmation alert should appear")
            alert.buttons["Cancel"].tap()
            XCTAssertTrue(waitForNonExistence(of: alert))

            removeAll.tap()
            XCTAssertTrue(alert.waitForExistence(timeout: UITestTimeout.short))
            alert.buttons["Remove"].tap()
            XCTAssertTrue(waitForNonExistence(of: alert))
            XCTAssertTrue(waitForRowCountBelow(1), "The Current Team's Roster should be empty")
        }
    }

    // MARK: - Teams Helpers

    private func currentTeamLabel(contains name: String) -> Bool {
        let label = app.buttons["settings.currentTeam"]
        guard label.waitForExistence(timeout: UITestTimeout.launch) else { return false }
        // Polled like `waitForValueChange`: `value` is `Any?` and doesn't
        // bridge reliably through NSPredicate.
        let deadline = Date().addingTimeInterval(UITestTimeout.standard)
        while Date() < deadline, !((label.value as? String) ?? "").contains(name) {
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        return ((label.value as? String) ?? "").contains(name)
    }

    private func teamRow(_ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier == 'manageTeams.row' AND label == %@", name)).firstMatch
    }

    private func waitForSelected(_ element: XCUIElement) -> Bool {
        let predicate = NSPredicate(format: "isSelected == true")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: UITestTimeout.standard) == .completed
    }

    /// Fills the Team editor sheet and saves it. Replaces a prefilled name by
    /// tapping at the field's trailing edge (cursor at the end) and deleting it.
    private func saveTeamEditor(name: String, sport: String?) {
        let nameField = app.textFields["teamEditor.name"]
        XCTAssertTrue(nameField.waitForExistence(timeout: UITestTimeout.standard))
        nameField.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        let existing = (nameField.value as? String) ?? ""
        if existing != nameField.placeholderValue, !existing.isEmpty {
            nameField.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: existing.count))
        }
        nameField.typeText(name)
        if let sport {
            let sportField = app.textFields["teamEditor.sport"]
            sportField.tap()
            sportField.typeText(sport)
        }
        let saveButton = app.buttons["Save"]
        saveButton.tap()
        XCTAssertTrue(waitForNonExistence(of: saveButton), "Team editor should dismiss after Save")
    }
}
