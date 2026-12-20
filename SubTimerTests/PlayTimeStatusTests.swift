//
//  PlayTimeStatusTests.swift
//  SubTimerTests
//
//  Created by SubTimer on 12/15/26.
//

import Foundation
@testable import SubTimer
import Testing

struct PlayTimeStatusTests {
    private let now = Date(timeIntervalSinceReferenceDate: 1_000_000)

    // MARK: - Under / at / over the Preferred Play Time

    @Test func underPreferredTimeIsNotOvertime() {
        let status = PlayTimeStatus(elapsed: 120, preferredPlayTimeSeconds: 180)

        #expect(status.isOvertime == false)
        #expect(status.remaining == 60)
        #expect(status.overBy == 0)
        #expect(status.displayText == "Preferred: 3:00")
    }

    @Test func exactlyAtPreferredTimeIsNotOvertime() {
        let status = PlayTimeStatus(elapsed: 180, preferredPlayTimeSeconds: 180)

        #expect(status.isOvertime == false)
        #expect(status.remaining == 0)
        #expect(status.overBy == 0)
        #expect(status.displayText == "Preferred: 3:00")
    }

    @Test func justPastPreferredTimeIsOvertime() {
        let status = PlayTimeStatus(elapsed: 180.5, preferredPlayTimeSeconds: 180)

        #expect(status.isOvertime)
        #expect(status.overBy == 0.5)
    }

    @Test func overPreferredTimeReportsOverBy() {
        let status = PlayTimeStatus(elapsed: 245, preferredPlayTimeSeconds: 180)

        #expect(status.isOvertime)
        #expect(status.remaining == -65)
        #expect(status.overBy == 65)
        #expect(status.displayText == "Over by 1:05")
    }

    // MARK: - Zero Preferred Play Time

    @Test func zeroPreferredTimeIsNeverOvertime() {
        let status = PlayTimeStatus(elapsed: 150, preferredPlayTimeSeconds: 0)

        #expect(status.hasPreferredTime == false)
        #expect(status.isOvertime == false)
        #expect(status.overBy == 0)
        #expect(status.displayText == nil)
    }

    @Test func zeroPreferredTimeHasNoOvertimeOrStaleDate() {
        #expect(PlayTimeStatus.overtimeDate(timerRefDate: now, preferredPlayTimeSeconds: 0) == nil)
        #expect(
            PlayTimeStatus.staleDate(
                isRunning: true, timerRefDate: now, preferredPlayTimeSeconds: 0, now: now
            ) == nil
        )
    }

    // MARK: - Running vs paused

    @Test func runningMeasuresElapsedFromTimerRefDate() {
        // Running: accumulatedTime is already folded into timerRefDate, so it
        // must not be added again.
        let status = PlayTimeStatus(
            isRunning: true,
            timerRefDate: now.addingTimeInterval(-200),
            accumulatedTime: 50,
            preferredPlayTimeSeconds: 180,
            now: now
        )

        #expect(status.elapsed == 200)
        #expect(status.isOvertime)
    }

    @Test func pausedUsesAccumulatedTimeAndIgnoresClock() {
        let status = PlayTimeStatus(
            isRunning: false,
            timerRefDate: now.addingTimeInterval(-200),
            accumulatedTime: 50,
            preferredPlayTimeSeconds: 180,
            now: now
        )

        #expect(status.elapsed == 50)
        #expect(status.isOvertime == false)
    }

    @Test func runningExactlyAtThresholdIsNotOvertime() {
        let status = PlayTimeStatus(
            isRunning: true,
            timerRefDate: now.addingTimeInterval(-180),
            accumulatedTime: 0,
            preferredPlayTimeSeconds: 180,
            now: now
        )

        #expect(status.isOvertime == false)
    }

    // MARK: - Stale date (Live Activity)

    @Test func staleDateIsOvertimeInstantWhileRunningBeforeThreshold() {
        let refDate = now.addingTimeInterval(-60)

        let staleDate = PlayTimeStatus.staleDate(
            isRunning: true, timerRefDate: refDate, preferredPlayTimeSeconds: 180, now: now
        )

        #expect(staleDate == refDate.addingTimeInterval(180))
        #expect(staleDate == PlayTimeStatus.overtimeDate(timerRefDate: refDate, preferredPlayTimeSeconds: 180))
    }

    @Test func staleDateIsNilWhenPaused() {
        #expect(
            PlayTimeStatus.staleDate(
                isRunning: false, timerRefDate: now, preferredPlayTimeSeconds: 180, now: now
            ) == nil
        )
    }

    @Test func staleDateIsNilAtOrPastThreshold() {
        #expect(
            PlayTimeStatus.staleDate(
                isRunning: true, timerRefDate: now.addingTimeInterval(-180), preferredPlayTimeSeconds: 180, now: now
            ) == nil
        )
        #expect(
            PlayTimeStatus.staleDate(
                isRunning: true, timerRefDate: now.addingTimeInterval(-240), preferredPlayTimeSeconds: 180, now: now
            ) == nil
        )
    }

    // MARK: - Agreement between the two initializers

    @Test func overtimeFlipsAtTheStaleDateInstant() throws {
        // The widget evaluates `isOvertime` at render time and the app sets
        // `staleDate` to the Overtime instant; both come from this module, so
        // the clock must not be red at that instant and must be red just after.
        let refDate = now
        let overtime = try #require(
            PlayTimeStatus.overtimeDate(timerRefDate: refDate, preferredPlayTimeSeconds: 180)
        )

        func status(at date: Date) -> PlayTimeStatus {
            PlayTimeStatus(
                isRunning: true, timerRefDate: refDate, accumulatedTime: 0,
                preferredPlayTimeSeconds: 180, now: date
            )
        }

        #expect(status(at: overtime).isOvertime == false)
        #expect(status(at: overtime.addingTimeInterval(0.001)).isOvertime)
    }

    // MARK: - Progress toward the Preferred Play Time

    @Test func progressIsTheFractionOfThePreferredPlayTime() {
        #expect(PlayTimeStatus(elapsed: 0, preferredPlayTimeSeconds: 180).progress == 0)
        #expect(PlayTimeStatus(elapsed: 90, preferredPlayTimeSeconds: 180).progress == 0.5)
        #expect(PlayTimeStatus(elapsed: 180, preferredPlayTimeSeconds: 180).progress == 1)
    }

    @Test func progressStaysFullInOvertime() {
        #expect(PlayTimeStatus(elapsed: 400, preferredPlayTimeSeconds: 180).progress == 1)
    }

    @Test func progressIsEmptyWithoutAPreferredPlayTime() {
        #expect(PlayTimeStatus(elapsed: 90, preferredPlayTimeSeconds: 0).progress == 0)
    }
}
