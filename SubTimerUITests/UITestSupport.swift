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
