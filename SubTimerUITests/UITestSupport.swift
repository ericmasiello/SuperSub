//
//  UITestSupport.swift
//  SubTimerUITests
//
//  Shared timeout scaling and synchronization helpers for the UI test suites.
//

import XCTest

/// Timeouts for event-based waits, scaled up on CI.
///
/// A wait returns the moment its condition holds, so a generous timeout costs
/// nothing when a test passes - it only lengthens a genuine failure. Hosted
/// macOS runners are several times slower than a developer machine, so the
/// local values flake there. CI is detected through `CI`, which `xcodebuild`
/// forwards from `TEST_RUNNER_CI` into the UI test runner process (the runner
/// executes inside the simulator and does not inherit the host environment).
enum UITestTimeout {
    private static let factor: TimeInterval =
        ProcessInfo.processInfo.environment["CI"] == nil ? 1 : 4

    /// A quick UI reaction, e.g. a tap that updates a label.
    static let short: TimeInterval = 2 * factor
    /// A transition, e.g. a sheet presenting or dismissing.
    static let standard: TimeInterval = 3 * factor
    /// First render after launch.
    static let launch: TimeInterval = 8 * factor
}

extension XCTestCase {
    /// Waits for `element` to stop existing (e.g. a sheet dismissing), instead
    /// of sleeping for a fixed duration.
    @discardableResult
    func waitForNonExistence(
        of element: XCUIElement, timeout: TimeInterval = UITestTimeout.standard
    ) -> Bool {
        let predicate = NSPredicate(format: "exists == false")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    /// Waits for `element`'s label to differ from `initialLabel`, instead of
    /// sleeping for a fixed duration and hoping SwiftUI has re-rendered by then.
    @discardableResult
    func waitForLabelChange(
        of element: XCUIElement, from initialLabel: String,
        timeout: TimeInterval = UITestTimeout.standard
    ) -> Bool {
        let predicate = NSPredicate(format: "label != %@", initialLabel)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }
}

// MARK: - Scrolling

extension XCTestCase {
    /// Swipes up until `element` is on screen and hittable, up to
    /// `maxSwipes` times. Returns whether it got there. A `.slow` swipe
    /// moves less, for a row just below the fold.
    ///
    /// The Timer screen's `List` and the Settings `Form` are lazy: a row
    /// below the fold isn't in the accessibility tree at all until it
    /// scrolls into view, so `exists` is false and `waitForExistence` alone
    /// waits for nothing. Reach any row below the fold through this.
    /// SwiftLint's `ui_test_scroll_into_view` rule flags a raw
    /// `app.swipeUp()`/`swipeDown()` elsewhere in the UI tests.
    @discardableResult
    func scrollIntoView(
        _ element: XCUIElement, in app: XCUIApplication, maxSwipes: Int = 8,
        velocity: XCUIGestureVelocity = .default
    ) -> Bool {
        for _ in 0..<maxSwipes {
            if element.waitForExistence(timeout: UITestTimeout.short), element.isHittable {
                return true
            }
            // swiftlint:disable:next ui_test_scroll_into_view
            app.swipeUp(velocity: velocity)
        }
        return element.exists && element.isHittable
    }
}

// MARK: - Timer screen player rows

/// A reorderable Timer screen section; its raw value is the `<status>` in
/// the rows' `player.row.<status>` accessibility identifier.
enum PlayerRowStatus: String {
    case active = "active"
    case bench = "bench"
}

extension XCUIApplication {
    /// The Timer screen's `List` cells in one section, top to bottom. Each row's
    /// `player.row.<status>` identifier lands on the row's texts and
    /// buttons rather than the cell, so this matches the cells that contain
    /// one of them.
    func playerRows(status: PlayerRowStatus) -> XCUIElementQuery {
        cells.containing(NSPredicate(format: "identifier == 'player.row.\(status.rawValue)'"))
    }

    /// The cell of `name`'s row in the `status` section.
    func playerRow(status: PlayerRowStatus, named name: String) -> XCUIElement {
        cells.containing(
            NSPredicate(format: "identifier == 'player.row.\(status.rawValue)' AND label == %@", name)
        ).firstMatch
    }
}

extension XCTestCase {
    /// A swipe action's button, once a swipe has revealed it. SwiftUI puts
    /// these beside the row's cell in the accessibility tree, not inside
    /// it, and only one row's actions show at a time.
    func swipeActionButton(_ action: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == %@", action)).firstMatch
    }

    /// Swipes `row` part-way left to reveal its swipe actions, then taps the
    /// one labelled `action` ("Out" or "Sub Out").
    func tapSwipeAction(
        _ action: String, on row: XCUIElement, in app: XCUIApplication,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        XCTAssertTrue(row.waitForExistence(timeout: UITestTimeout.standard), "Row should exist", file: file, line: line)
        row.swipeLeft()
        let button = swipeActionButton(action, in: app)
        XCTAssertTrue(
            button.waitForExistence(timeout: UITestTimeout.short),
            "Swiping the row should reveal \"\(action)\"", file: file, line: line
        )
        button.tap()
    }

    /// Swipes `row` all the way left, which fires its first swipe action.
    func fullSwipe(_ row: XCUIElement) {
        let start = row.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5))
        let end = row.coordinate(withNormalizedOffset: CGVector(dx: 0.0, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .fast, thenHoldForDuration: 0)
    }
}
