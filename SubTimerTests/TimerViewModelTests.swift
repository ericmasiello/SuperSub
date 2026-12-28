//
//  TimerViewModelTests.swift
//  SubTimerTests
//
//  Created by SubTimer on 2/13/26.
//

import Foundation
@testable import SubTimer
import Testing

// Serialized: these tests wait on real 1-second ticks after a `Task.sleep`.
// Running them in parallel (Swift Testing's default) puts many concurrent
// sleeps in flight at once, and on a loaded/shared CI runner that inflates
// actual elapsed time past these tests' tolerances.
@Suite(.serialized)
struct TimerViewModelTests {
    @Test func initialization() async {
        let viewModel = await TimerViewModel()

        #expect(viewModel.isTicking == false)
        #expect(viewModel.onTimerTick == nil)
    }

    @Test func startTickingMarksItTicking() async {
        let viewModel = await TimerViewModel()

        await viewModel.startTicking()

        #expect(viewModel.isTicking == true)
        await viewModel.stopTicking()
    }

    @Test func stopTickingMarksItStopped() async {
        let viewModel = await TimerViewModel()

        await viewModel.startTicking()
        await viewModel.stopTicking()

        #expect(viewModel.isTicking == false)
    }

    @Test func tickCallbackFiresEverySecond() async throws {
        let viewModel = await TimerViewModel()
        var tickCount = 0
        viewModel.onTimerTick = { tickCount += 1 }

        await viewModel.startTicking()
        try await Task.sleep(for: .seconds(2.5))
        await viewModel.stopTicking()

        #expect(tickCount >= 2)
    }

    @Test func startingTwiceDoesNotDoubleTheTicks() async throws {
        let viewModel = await TimerViewModel()
        var tickCount = 0
        viewModel.onTimerTick = { tickCount += 1 }

        await viewModel.startTicking()
        await viewModel.startTicking()
        try await Task.sleep(for: .seconds(2.5))
        await viewModel.stopTicking()

        #expect(tickCount <= 3)
    }

    @Test func stopTickingStopsTheCallback() async throws {
        let viewModel = await TimerViewModel()
        var tickCount = 0
        viewModel.onTimerTick = { tickCount += 1 }

        await viewModel.startTicking()
        try await Task.sleep(for: .seconds(1.5))
        await viewModel.stopTicking()
        let ticksAtStop = tickCount
        try await Task.sleep(for: .seconds(1.5))

        #expect(tickCount == ticksAtStop)
    }

    @Test func nowAdvancesWithEachTick() async throws {
        let viewModel = await TimerViewModel()

        await viewModel.startTicking()
        let started = viewModel.now
        try await Task.sleep(for: .seconds(1.5))
        let ticked = viewModel.now
        await viewModel.stopTicking()

        #expect(ticked.timeIntervalSince(started) >= 0.9)
    }

    @Test func nowStandsStillWhileStopped() async throws {
        let viewModel = await TimerViewModel()

        await viewModel.startTicking()
        await viewModel.stopTicking()
        let stopped = viewModel.now
        try await Task.sleep(for: .seconds(1.5))

        #expect(viewModel.now == stopped)
    }
}
