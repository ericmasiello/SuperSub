//
//  LiveActivityCopyTests.swift
//  SubTimerTests
//

@testable import SubTimer
import Testing

struct LiveActivityCopyTests {
    @Test func countsPillNamesActiveAndBench() {
        #expect(LiveActivityCopy.countsPill(active: 5, bench: 3) == "5 Active • 3 Bench")
    }

    @Test func countsLineNamesActiveAndBench() {
        #expect(LiveActivityCopy.countsLine(active: 4, bench: 0) == "4 active · 0 bench")
    }

    @Test func compactSwapShowsBothPlayersInitials() {
        #expect(LiveActivityCopy.compactSwap(subOut: "Ava Lopez", subIn: "Dan Adams") == "AL → DA")
    }

    @Test func compactSwapUsesOneInitialForOneWordNames() {
        #expect(LiveActivityCopy.compactSwap(subOut: "Alice", subIn: "Bob") == "A → B")
    }

    @Test func compactSwapShowsADashWhenTheBenchIsEmpty() {
        #expect(LiveActivityCopy.compactSwap(subOut: "Ava Lopez", subIn: nil) == "AL → –")
    }

    @Test func compactSwapIsNilWithoutAnOutgoingPlayer() {
        #expect(LiveActivityCopy.compactSwap(subOut: nil, subIn: "Bob") == nil)
        #expect(LiveActivityCopy.compactSwap(subOut: nil, subIn: nil) == nil)
    }

    @Test func blankNameGetsAPlaceholderInitial() {
        #expect(LiveActivityCopy.initials("   ") == "?")
        #expect(LiveActivityCopy.compactSwap(subOut: "", subIn: "Bob") == "? → B")
    }

    @Test func swapIsReadWithFullNames() {
        #expect(
            LiveActivityCopy.swapAccessibilityLabel(subOut: "Alice", subIn: "Bob")
                == "Next Sub: Alice out, Bob in"
        )
    }

    @Test func swapWithAnEmptyBenchSaysSo() {
        #expect(
            LiveActivityCopy.swapAccessibilityLabel(subOut: "Alice", subIn: nil)
                == "Next Sub: Alice out, Bench empty"
        )
    }

    @Test func swapLabelIsNilWithoutAnOutgoingPlayer() {
        #expect(LiveActivityCopy.swapAccessibilityLabel(subOut: nil, subIn: "Bob") == nil)
    }
}
