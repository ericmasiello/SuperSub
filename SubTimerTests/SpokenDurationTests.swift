//
//  SpokenDurationTests.swift
//  SubTimerTests
//

import Foundation
@testable import SubTimer
import Testing

struct SpokenDurationTests {
    @Test(arguments: [
        (0.0, "0 seconds"),
        (1.0, "1 second"),
        (59.9, "59 seconds"),
        (60.0, "1 minute"),
        (135.0, "2 minutes 15 seconds"),
        (3605.0, "1 hour 5 seconds"),
        (7322.0, "2 hours 2 minutes 2 seconds"),
        (-5.0, "0 seconds")
    ])
    func speaksWholeUnitsAndSkipsZeroParts(interval: TimeInterval, expected: String) {
        #expect(SpokenDuration.text(interval) == expected)
    }
}
