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

    @Test func countsLineShowsActiveOutOfActivePlayersCountAndBench() {
        #expect(LiveActivityCopy.countsLine(active: 4, max: 5, bench: 0) == "4/5 active · 0 bench")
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

    @Test func swapLabelStartsWithTheNextSubCaption() {
        let label = LiveActivityCopy.swapAccessibilityLabel(subOut: "Alice", subIn: "Bob")
        #expect(label.hasPrefix("\(LiveActivityCopy.nextSubCaption): "))
    }
}
