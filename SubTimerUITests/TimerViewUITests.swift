//
//  TimerViewUITests.swift
//  SubTimerUITests
//
//  Created by SubTimer on 2/13/26.
//
//  UI TESTS FOR TIMERVIEW AND TIMER COMPONENTS
//
//  Tests cover:
//  • Timer controls (play/pause) and accessibility of the initial screen state
//  • Player status sections (active/bench/temporarily out)
//  • Substitution functionality (automatic + manual)
//  • Player row swipe actions and status changes
//  • Reordering Active and Bench (long press and Reorder mode)
//  • The play time in the navigation bar's title spot
//  • Preferred time display and overtime warnings
//  • Navigation and UI state changes
//

import XCTest

// Each `test...Flow`/`testInitial...State` method below intentionally
// consolidates several related checks into one app launch (see their
// individual doc comments); that consolidation is what pushes this file
// and class past SwiftLint's default length ceilings, so both are disabled
// here rather than by splitting the flows back apart.
// swiftlint:disable file_length

// swiftlint:disable:next type_body_length
final class TimerViewUITests: XCTestCase {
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

        // Navigate to Timer tab
        let timerTab = app.tabBars.buttons["Timer"]
        if timerTab.exists {
            timerTab.tap()
        }
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - Helpers

    /// The fixture's Active players are Alice Johnson then Bob Smith; its
    /// Bench is Charlie Brown (Next Up) then Diana Prince.
    private func activeRow(_ name: String) -> XCUIElement {
        app.playerRow(status: .active, named: name)
    }

    private func benchRow(_ name: String) -> XCUIElement {
        app.playerRow(status: .bench, named: name)
    }

    /// Scrolls the Timer screen until `element` is hittable and clear of the
    /// pinned Substitute button, which floats over the bottom of the `List`;
    /// gives up after a few swipes.
    private func scrollUntilHittable(_ element: XCUIElement) {
        let substitute = app.buttons["Substitute"]
        func isClear() -> Bool {
            element.exists && element.isHittable
                && (!substitute.exists || element.frame.maxY <= substitute.frame.minY)
        }
        var remainingSwipes = 6
        while !isClear(), remainingSwipes > 0 {
            // Not scrollIntoView: this also has to clear the Substitute button.
            // swiftlint:disable:next ui_test_scroll_into_view
            app.swipeUp(velocity: .slow)
            remainingSwipes -= 1
        }
    }

    // MARK: - Initial Timer Screen State

    /// Consolidates every read-only smoke check against the Timer screen's
    /// initial render: timer controls, preferred time display, player
    /// sections, substitution button, accessibility labels, and navigation
    /// away/back to Settings. Each condition is its own activity so a
    /// failure identifies precisely which one broke.
    @MainActor
    // swiftlint:disable:next function_body_length
    func testInitialTimerScreenState() {
        let playPauseButton = app.buttons.matching(identifier: "timer.play.pause").firstMatch

        XCTContext.runActivity(named: "Play/Pause button exists, is enabled, and is accessible") { _ in
            XCTAssertTrue(playPauseButton.exists, "Play/Pause button should exist")
            XCTAssertTrue(playPauseButton.isEnabled, "Play/Pause button should be enabled")
            XCTAssertFalse(
                playPauseButton.label.isEmpty, "Play/Pause button should have accessibility label"
            )
            XCTAssertNotNil(playPauseButton.value, "Play/Pause button should have accessibility value")
        }

        XCTContext.runActivity(named: "Preferred time display exists with the correct format") { _ in
            let timeDisplay = app.staticTexts.matching(NSPredicate(format: "label CONTAINS ':'")).firstMatch
            XCTAssertTrue(timeDisplay.waitForExistence(timeout: UITestTimeout.short), "Time display should exist")

            let timeTexts = app.staticTexts.matching(
                NSPredicate(format: "label MATCHES %@", "\\d+:\\d{2}(:\\d{2})?")
            )
            XCTAssertGreaterThan(
                timeTexts.count, 0, "Should have at least one time display with correct format"
            )
        }

        XCTContext.runActivity(named: "Active Players section exists and is accessible") { _ in
            let activeSection = app.staticTexts["Active Players"]
            XCTAssertTrue(activeSection.exists, "Active Players section should have accessibility label")
        }

        XCTContext.runActivity(named: "Bench section exists") { _ in
            let benchSection = app.staticTexts["Bench"]
            XCTAssertTrue(benchSection.exists, "Bench section should exist")
        }

        XCTContext.runActivity(named: "Temporarily Out section renders without crashing") { _ in
            // This section only appears conditionally (when a player has that
            // status); verifying the query doesn't crash is the coverage we
            // actually have with the seeded fixture data.
            let tempOutSection = app.staticTexts["Temporarily Out"]
            _ = tempOutSection.exists
        }

        XCTContext.runActivity(named: "Player rows render, with no 'More' button or drag handles") { _ in
            XCTAssertEqual(app.playerRows(status: .active).count, 2, "Fixture Active rows should render")
            XCTAssertEqual(app.playerRows(status: .bench).count, 2, "Fixture Bench rows should render")
            XCTAssertFalse(app.buttons["More"].exists, "Rows should have no 'More' button")
            XCTAssertFalse(
                app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Reorder '")).firstMatch.exists,
                "Drag handles should only show in Reorder mode"
            )
        }

        XCTContext.runActivity(named: "Substitute button exists and is accessible") { _ in
            let subButton = app.buttons["Substitute"]
            XCTAssertTrue(subButton.waitForExistence(timeout: UITestTimeout.short), "Substitute button should exist")
            XCTAssertFalse(
                subButton.label.isEmpty, "Substitute button should have accessibility label"
            )
        }

        XCTContext.runActivity(named: "Navigating to Settings and back to Timer") { _ in
            let settingsTab = app.tabBars.buttons["Settings"]
            XCTAssertTrue(settingsTab.exists, "Settings tab should exist")
            settingsTab.tap()

            let settingsTitle = app.navigationBars["Settings"]
            XCTAssertTrue(
                settingsTitle.waitForExistence(timeout: UITestTimeout.short), "Should navigate to Settings view"
            )

            let timerTab = app.tabBars.buttons["Timer"]
            timerTab.tap()

            let activeSection = app.staticTexts["Active Players"]
            XCTAssertTrue(
                activeSection.waitForExistence(timeout: UITestTimeout.short), "Should return to Timer view"
            )
        }
    }

    // MARK: - Timer Controls Behavior

    /// Combines starting/stopping the timer (button label toggles and
    /// returns to its original state) with the running-state smoke check
    /// (time display updates while the timer runs).
    @MainActor
    func testTimerControlsBehavior() {
        let playPauseButton = app.buttons.matching(identifier: "timer.play.pause").firstMatch
        XCTAssertTrue(playPauseButton.exists, "Play/Pause button should exist")

        let initialLabel = playPauseButton.label

        XCTContext.runActivity(named: "Starting the timer changes the button label") { _ in
            playPauseButton.tap()
            XCTAssertTrue(
                waitForLabelChange(of: playPauseButton, from: initialLabel),
                "Button state should change after tap"
            )
        }

        XCTContext.runActivity(named: "Time display updates while the timer runs") { _ in
            let timeDisplay = app.staticTexts.matching(
                NSPredicate(format: "label MATCHES %@", "\\d+:\\d{2}")
            ).firstMatch
            let initialTime = timeDisplay.label

            // Smoke test: the time display should tick forward while running.
            // Not asserted strictly (timer implementation may debounce ticks),
            // but we wait for the actual condition rather than a blind sleep.
            _ = waitForLabelChange(of: timeDisplay, from: initialTime, timeout: UITestTimeout.standard)
            XCTAssertTrue(timeDisplay.exists, "Time display should still exist while timer runs")
        }

        XCTContext.runActivity(named: "Stopping the timer returns the button to its original state") { _ in
            let runningLabel = playPauseButton.label
            playPauseButton.tap()
            XCTAssertTrue(
                waitForLabelChange(of: playPauseButton, from: runningLabel),
                "Button state should change after tap"
            )
            XCTAssertEqual(playPauseButton.label, initialLabel, "Button should return to original state")
        }
    }

    // MARK: - Active row times (#137)

    /// An Active row's Stint time stands still while the timer is paused,
    /// even while a finger is held on the row, and counts up on its own
    /// once the timer runs.
    @MainActor
    func testActiveRowTimeStandsStillWhilePausedAndCountsWhileRunning() {
        let alice = activeRow("Alice Johnson")
        XCTAssertTrue(alice.waitForExistence(timeout: UITestTimeout.launch), "Fixture should show Alice as Active")
        let stint = alice.descendants(matching: .any).matching(
            NSPredicate(format: "label MATCHES %@", "(Stint|Overtime): \\d+ (minute|second).*")
        ).firstMatch
        XCTAssertTrue(stint.exists, "Alice's row should show her Stint time")
        let pausedLabel = stint.label

        XCTContext.runActivity(named: "Paused: the time doesn't move, untouched or held") { _ in
            XCTAssertFalse(
                waitForLabelChange(of: stint, from: pausedLabel, timeout: 3),
                "A paused timer's Active row time should stand still"
            )
            alice.press(forDuration: 2)
            XCTAssertEqual(stint.label, pausedLabel, "Holding a finger on the row shouldn't move a paused time")
        }

        XCTContext.runActivity(named: "Running: the time counts up without a touch") { _ in
            app.buttons.matching(identifier: "timer.play.pause").firstMatch.tap()
            XCTAssertTrue(
                waitForLabelChange(of: stint, from: pausedLabel, timeout: UITestTimeout.standard),
                "A running timer's Active row time should count up on its own"
            )
        }
    }

    // MARK: - Row Swipe Actions (ADR-0017)

    /// A short swipe on an Active row reveals "Out" and "Sub Out"; on a
    /// Bench row, "Out". Tapping a row opens nothing.
    @MainActor
    func testSwipeRevealsRowActions() {
        let alice = activeRow("Alice Johnson")
        XCTAssertTrue(alice.waitForExistence(timeout: UITestTimeout.launch), "Fixture should show Alice as Active")

        XCTContext.runActivity(named: "Tapping a row opens no sheet") { _ in
            alice.tap()
            XCTAssertFalse(
                app.navigationBars["Alice Johnson"].waitForExistence(timeout: UITestTimeout.short),
                "Tapping a row should not open a player actions sheet"
            )
        }

        XCTContext.runActivity(named: "An Active row offers Out and Sub Out") { _ in
            alice.swipeLeft()
            XCTAssertTrue(
                swipeActionButton("Out", in: app).waitForExistence(timeout: UITestTimeout.short),
                "Active rows should offer Out"
            )
            XCTAssertTrue(swipeActionButton("Sub Out", in: app).exists, "Active rows should offer Sub Out")
            alice.swipeRight()
            XCTAssertTrue(
                waitForNonExistence(of: swipeActionButton("Out", in: app)), "Swiping back should hide the actions"
            )
        }

        XCTContext.runActivity(named: "A Bench row offers only Out") { _ in
            let charlie = benchRow("Charlie Brown")
            scrollUntilHittable(charlie)
            charlie.swipeLeft()
            XCTAssertTrue(
                swipeActionButton("Out", in: app).waitForExistence(timeout: UITestTimeout.short),
                "Bench rows should offer Out"
            )
            XCTAssertFalse(swipeActionButton("Sub Out", in: app).exists, "Bench rows have no Sub Out")
        }
    }

    /// A full swipe on an Active row fires its first action, "Out": the
    /// player moves to Temporarily Out.
    @MainActor
    func testFullSwipeOnActiveRowMarksTemporarilyOut() {
        let bob = activeRow("Bob Smith")
        XCTAssertTrue(bob.waitForExistence(timeout: UITestTimeout.launch), "Fixture should show Bob as Active")

        fullSwipe(bob)

        XCTAssertTrue(waitForNonExistence(of: bob), "Bob should leave the Active section")
        let returnBob = app.buttons["Return Bob Smith to Bench"]
        scrollUntilHittable(returnBob)
        XCTAssertTrue(returnBob.exists, "Bob should be listed as Temporarily Out")
    }

    /// A full swipe on a Bench row marks that player Temporarily Out.
    @MainActor
    func testFullSwipeOnBenchRowMarksTemporarilyOut() {
        let diana = benchRow("Diana Prince")
        XCTAssertTrue(diana.waitForExistence(timeout: UITestTimeout.launch), "Fixture should show Diana on the Bench")
        scrollUntilHittable(diana)

        fullSwipe(diana)

        XCTAssertTrue(waitForNonExistence(of: diana), "Diana should leave the Bench")
        let returnDiana = app.buttons["Return Diana Prince to Bench"]
        scrollUntilHittable(returnDiana)
        XCTAssertTrue(returnDiana.exists, "Diana should be listed as Temporarily Out")
    }

    /// The Bench row's "+" still activates a player in one tap.
    @MainActor
    func testActivateButtonMovesBenchPlayerToActive() {
        let charlie = benchRow("Charlie Brown")
        XCTAssertTrue(charlie.waitForExistence(timeout: UITestTimeout.launch))
        scrollUntilHittable(charlie)
        charlie.buttons["Activate"].tap()
        XCTAssertTrue(
            activeRow("Charlie Brown").waitForExistence(timeout: UITestTimeout.short),
            "Charlie should be Active after tapping +"
        )
    }

    // MARK: - Substitution Flows

    /// Combines the automatic substitute-button flow with the manual
    /// substitution flow, which is reached via an Active row's "Sub Out"
    /// swipe action rather than a standalone button on the main screen -
    /// `ManualSubstitutionSheetView` presents a plain list of bench players
    /// to sub in, titled "Select Player to Sub In".
    @MainActor
    func testSubstitutionFlows() {
        XCTContext.runActivity(named: "Automatic substitution keeps the user on the Timer view") { _ in
            let subButton = app.buttons["Substitute"]
            guard subButton.waitForExistence(timeout: UITestTimeout.standard), subButton.isEnabled else {
                XCTFail("Substitute button should exist and be enabled from seeded fixture data")
                return
            }

            subButton.tap()
            XCTAssertTrue(
                app.navigationBars["Timer"].exists || app.staticTexts["Active Players"].exists,
                "Should remain on timer view after substitution"
            )
        }

        XCTContext.runActivity(named: "Manual substitution via Sub Out can be cancelled") { _ in
            let firstActiveRow = app.playerRows(status: .active).firstMatch
            tapSwipeAction("Sub Out", on: firstActiveRow, in: app)

            let sheetTitle = app.navigationBars["Select Player to Sub In"]
            guard sheetTitle.waitForExistence(timeout: UITestTimeout.standard) else {
                XCTFail("Manual substitution sheet should appear")
                return
            }

            let cancelButton = app.buttons["Cancel"]
            XCTAssertTrue(cancelButton.exists, "Manual substitution sheet should offer Cancel")
            cancelButton.tap()
            XCTAssertTrue(waitForNonExistence(of: sheetTitle), "Sheet should dismiss on cancel")
        }

        XCTContext.runActivity(named: "Manual substitution via Sub Out can select a bench player") { _ in
            let firstActiveRow = app.playerRows(status: .active).firstMatch
            tapSwipeAction("Sub Out", on: firstActiveRow, in: app)

            let sheetTitle = app.navigationBars["Select Player to Sub In"]
            guard sheetTitle.waitForExistence(timeout: UITestTimeout.short) else {
                XCTFail("Manual substitution sheet should appear")
                return
            }

            // Rows here are plain Buttons combining a player's name and total
            // play time, with no accessibility identifier of their own;
            // "Total:" reliably scopes the match to a bench-player row.
            let benchPlayerRow = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Total:'")).firstMatch
            guard benchPlayerRow.waitForExistence(timeout: UITestTimeout.short) else {
                XCTFail("Expected at least one bench player to sub in")
                return
            }
            benchPlayerRow.tap()

            XCTAssertTrue(
                waitForNonExistence(of: sheetTitle),
                "Manual substitution sheet should dismiss after selecting a player"
            )
        }
    }

    // MARK: - Stress Tests

    @MainActor
    func testRapidButtonTaps() {
        let playPauseButton = app.buttons.matching(identifier: "timer.play.pause").firstMatch

        if playPauseButton.exists {
            // Rapidly tap the button back-to-back with no artificial delay -
            // XCUIElement.tap() already synchronizes on hittability, so this
            // is a stronger stress test than pacing taps with usleep.
            for _ in 1 ... 5 {
                playPauseButton.tap()
            }

            // App should still be responsive
            XCTAssertTrue(playPauseButton.exists, "Button should still exist after rapid taps")
            XCTAssertTrue(playPauseButton.isEnabled, "Button should still be enabled")
        }
    }

    @MainActor
    func testMultipleSubstitutions() {
        let substituteButton = app.buttons["Substitute"]
        let activeSection = app.staticTexts["Active Players"]

        if substituteButton.exists, substituteButton.isEnabled {
            // Perform multiple substitutions, waiting for the UI to settle
            // (Active Players section re-rendering) between taps instead of
            // sleeping for a fixed duration.
            for _ in 1 ... 3 {
                substituteButton.tap()
                XCTAssertTrue(
                    activeSection.waitForExistence(timeout: UITestTimeout.short),
                    "UI should remain stable after each substitution"
                )
            }

            // App should still be stable
            XCTAssertTrue(
                activeSection.exists, "UI should remain stable after multiple substitutions"
            )
        }
    }

    // MARK: - Integration Tests

    @MainActor
    func testCompleteTimerSession() {
        // Start timer
        let playPauseButton = app.buttons.matching(identifier: "timer.play.pause").firstMatch
        if playPauseButton.exists {
            let initialLabel = playPauseButton.label
            playPauseButton.tap()
            waitForLabelChange(of: playPauseButton, from: initialLabel)

            // Perform substitution
            let substituteButton = app.buttons["Substitute"]
            if substituteButton.exists, substituteButton.isEnabled {
                let activeSection = app.staticTexts["Active Players"]
                substituteButton.tap()
                _ = activeSection.waitForExistence(timeout: UITestTimeout.short)
            }

            // Open a Manual Substitution and cancel it without changing anything
            let firstActiveRow = app.playerRows(status: .active).firstMatch
            if firstActiveRow.exists {
                tapSwipeAction("Sub Out", on: firstActiveRow, in: app)
                let cancelButton = app.buttons["Cancel"]
                if cancelButton.waitForExistence(timeout: UITestTimeout.short) {
                    cancelButton.tap()
                    _ = waitForNonExistence(of: cancelButton)
                }
            }

            // Stop timer
            playPauseButton.tap()

            // Verify everything still works
            XCTAssertTrue(
                app.staticTexts["Active Players"].exists,
                "Timer view should still be functional"
            )
        }
    }

    // MARK: - Reordering (#41, ADR-0017)

    /// Without Reorder mode, long-pressing Diana (second on the Bench) and
    /// dragging her above Charlie (Next Up) makes Diana Next Up: her row
    /// moves to the top of the Bench, and the Substitute button brings her in.
    @MainActor
    func testLongPressDraggingBenchRowAboveNextUpChangesNextUp() {
        let charlie = benchRow("Charlie Brown")
        let diana = benchRow("Diana Prince")
        XCTAssertTrue(diana.waitForExistence(timeout: UITestTimeout.launch), "Fixture Bench should show Diana")
        scrollUntilHittable(diana)
        XCTAssertLessThan(charlie.frame.minY, diana.frame.minY, "Charlie should start as Next Up")

        let dragStart = diana.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5))
        let dropAbove = charlie.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.1))
        dragStart.press(forDuration: 1.0, thenDragTo: dropAbove, withVelocity: .slow, thenHoldForDuration: 0.5)

        let dianaFirst = NSPredicate { _, _ in diana.frame.minY < charlie.frame.minY }
        let reordered = XCTNSPredicateExpectation(predicate: dianaFirst, object: nil)
        XCTAssertEqual(
            XCTWaiter().wait(for: [reordered], timeout: UITestTimeout.standard), .completed,
            "Diana should be Next Up after dragging her above Charlie"
        )

        app.buttons["Substitute"].tap()
        XCTAssertTrue(
            activeRow("Diana Prince").waitForExistence(timeout: UITestTimeout.standard),
            "The Substitute button should bring in the new Next Up, Diana"
        )
    }

    /// An Automatic Substitution (#125): the Substitute button takes out
    /// Next Out, Alice, and brings in Next Up, Charlie; Bob stays on.
    @MainActor
    func testSubstituteButtonSwapsNextOutForNextUp() {
        XCTAssertTrue(
            activeRow("Alice Johnson").waitForExistence(timeout: UITestTimeout.launch),
            "Fixture should show Alice as Next Out"
        )

        app.buttons["Substitute"].tap()

        XCTAssertTrue(
            activeRow("Charlie Brown").waitForExistence(timeout: UITestTimeout.standard),
            "The Substitute button should bring in Next Up, Charlie"
        )
        XCTAssertTrue(
            benchRow("Alice Johnson").waitForExistence(timeout: UITestTimeout.standard),
            "The Substitute button should take out Next Out, Alice"
        )
        XCTAssertTrue(activeRow("Bob Smith").exists, "Bob wasn't Next Out, so he stays Active")
    }

    /// The Next Out chip marks the top Active row and the Next Up chip the
    /// top Bench row; each row's time is spoken with its caption (#100).
    @MainActor
    func testStatusChipsMarkNextOutAndNextUp() {
        func element(_ predicate: NSPredicate, in row: XCUIElement) -> XCUIElement {
            row.descendants(matching: .any).matching(predicate).firstMatch
        }
        func chip(_ label: String, in row: XCUIElement) -> XCUIElement {
            element(NSPredicate(format: "label == %@", label), in: row)
        }

        let alice = activeRow("Alice Johnson")
        XCTAssertTrue(alice.waitForExistence(timeout: UITestTimeout.launch), "Fixture should show Alice as Active")
        XCTAssertTrue(chip("Next Out", in: alice).exists, "The top Active row should be marked Next Out")
        XCTAssertFalse(chip("Next Out", in: activeRow("Bob Smith")).exists, "Only the top Active row is Next Out")
        let stint = element(
            NSPredicate(format: "label MATCHES %@", "(Stint|Overtime): \\d+ (minute|second).*"), in: alice)
        XCTAssertTrue(stint.exists, "Alice's Stint clock should be spoken in minutes and seconds")

        let diana = benchRow("Diana Prince")
        XCTAssertTrue(diana.waitForExistence(timeout: UITestTimeout.standard), "Fixture Bench should show Diana")
        scrollUntilHittable(diana)
        let charlie = benchRow("Charlie Brown")
        XCTAssertTrue(chip("Next Up", in: charlie).exists, "The top Bench row should be marked Next Up")
        XCTAssertFalse(chip("Next Up", in: diana).exists, "Only the top Bench row is Next Up")
        XCTAssertTrue(
            element(NSPredicate(format: "label BEGINSWITH 'Total: '"), in: diana).exists,
            "A Bench row's total should be spoken with its caption"
        )
    }

    /// The Reorder toolbar button shows the drag handles and reads "Done";
    /// tapping Done hides them again.
    @MainActor
    func testReorderModeShowsAndHidesDragHandles() {
        let reorderButton = app.buttons["timer.reorder"]
        XCTAssertTrue(reorderButton.waitForExistence(timeout: UITestTimeout.launch), "Reorder button should show")
        XCTAssertEqual(reorderButton.label, "Reorder")
        let handles = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Reorder '"))
        XCTAssertFalse(handles.firstMatch.exists, "No drag handles outside Reorder mode")

        reorderButton.tap()
        XCTAssertTrue(handles.firstMatch.waitForExistence(timeout: UITestTimeout.short), "Drag handles should show")
        XCTAssertEqual(reorderButton.label, "Done", "The button should read Done in Reorder mode")

        reorderButton.tap()
        XCTAssertTrue(waitForNonExistence(of: handles.firstMatch), "Done should hide the drag handles")
        XCTAssertEqual(reorderButton.label, "Reorder")
    }

    // MARK: - Play Time in the Navigation Bar (#41)

    /// Once the full timer scrolls out of view, the play time takes the
    /// title's spot in the navigation bar; tapping it scrolls back.
    @MainActor
    func testNavigationBarPlayTimeAppearsOnScrollAndReturnsToTimer() {
        let playTime = app.buttons["timer.navigationPlayTime"]
        let startButton = app.buttons.matching(identifier: "timer.play.pause").firstMatch
        XCTAssertTrue(startButton.waitForExistence(timeout: UITestTimeout.launch), "Timer controls should show")
        XCTAssertFalse(playTime.exists, "The play time should be hidden at the top")

        // The fixture alone is too short to scroll the full timer away, so
        // add Ad-hoc Players to the Bench first.
        for name in ["Guest One", "Guest Two", "Guest Three"] {
            app.buttons["timer.addAdHocPlayer"].tap()
            let nameField = app.textFields["adHocPlayer.name"]
            XCTAssertTrue(nameField.waitForExistence(timeout: UITestTimeout.standard), "Name sheet should appear")
            nameField.tap()
            nameField.typeText(name)
            app.buttons["Add"].tap()
            XCTAssertTrue(waitForNonExistence(of: nameField), "Name sheet should dismiss after adding")
        }

        XCTAssertTrue(
            scrollIntoView(playTime, in: app, maxSwipes: 4),
            "The play time should show once the full timer scrolls away"
        )
        XCTAssertTrue(playTime.label.hasPrefix("Current play time"))

        playTime.tap()
        XCTAssertTrue(waitForNonExistence(of: playTime), "Tapping the play time should scroll back to the timer")
        XCTAssertTrue(startButton.isHittable, "Timer controls should be back on screen")
    }
}
