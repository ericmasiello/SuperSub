//
//  ActiveClockStyleTests.swift
//  SubTimerTests
//

import Foundation
@testable import SubTimer
import Testing

struct ActiveClockStyleTests {
    @Test func nextOutUnderPreferredTimeIsNextOutTone() {
        let style = ActiveClockStyle(stint: 120, preferredPlayTimeSeconds: 180, isNextOut: true)

        #expect(style.tone == .nextOut)
        #expect(style.caption == "Stint")
    }

    @Test func otherActivePlayerUnderPreferredTimeIsStandard() {
        let style = ActiveClockStyle(stint: 120, preferredPlayTimeSeconds: 180, isNextOut: false)

        #expect(style.tone == .standard)
        #expect(style.caption == "Stint")
    }

    @Test func exactlyAtPreferredTimeIsNotYetOvertime() {
        let style = ActiveClockStyle(stint: 180, preferredPlayTimeSeconds: 180, isNextOut: false)

        #expect(style.tone == .standard)
    }

    @Test func overtimeChangesTheCaptionNotJustTheColor() {
        let style = ActiveClockStyle(stint: 181, preferredPlayTimeSeconds: 180, isNextOut: false)

        #expect(style.tone == .overtime)
        #expect(style.caption == "Overtime")
    }

    @Test func overtimeWinsOverNextOut() {
        let style = ActiveClockStyle(stint: 200, preferredPlayTimeSeconds: 180, isNextOut: true)

        #expect(style.tone == .overtime)
    }

    @Test func noPreferredPlayTimeIsNeverOvertime() {
        let style = ActiveClockStyle(stint: 10_000, preferredPlayTimeSeconds: 0, isNextOut: false)

        #expect(style.tone == .standard)
    }
}
