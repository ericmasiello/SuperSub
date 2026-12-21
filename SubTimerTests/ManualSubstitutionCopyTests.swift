//
//  ManualSubstitutionCopyTests.swift
//  SubTimerTests
//

import Foundation
@testable import SubTimer
import Testing

struct ManualSubstitutionCopyTests {
    /// UI tests find a Bench row in the sheet by its name and "Total:", so the
    /// spoken label keeps "Total: m:ss" though the screen shows TOTAL PLAYED.
    @Test func rowLabelEndsWithTotalPlayTime() {
        let label = ManualSubstitutionCopy.rowAccessibilityLabel(
            name: "Diana Prince", preferredPosition: nil, isAdHoc: false, totalPlayTime: 135)
        #expect(label == "Diana Prince, Total: 2:15")
    }

    @Test func rowLabelIncludesPreferredPositionAndGuestMarker() {
        let label = ManualSubstitutionCopy.rowAccessibilityLabel(
            name: "Sam", preferredPosition: "Defender", isAdHoc: true, totalPlayTime: 0)
        #expect(label == "Sam, Defender, Guest for this Game, Total: 0:00")
    }

    @Test func rowLabelSkipsABlankPreferredPosition() {
        let label = ManualSubstitutionCopy.rowAccessibilityLabel(
            name: "Sam", preferredPosition: "", isAdHoc: false, totalPlayTime: 60)
        #expect(label == "Sam, Total: 1:00")
    }

    /// The row's label must not start like the chip's, or a lookup for the
    /// chip would match the row.
    @Test func suggestionLabelNamesPlayerAndPosition() {
        let chip = ManualSubstitutionCopy.suggestionAccessibilityLabel(name: "Charlie Brown", position: "Defender")
        let row = ManualSubstitutionCopy.rowAccessibilityLabel(
            name: "Charlie Brown", preferredPosition: "Defender", isAdHoc: false, totalPlayTime: 0)
        #expect(chip == "Sub in Charlie Brown as Defender")
        #expect(ManualSubstitutionCopy.suggestionTitle(position: "Defender") == "Sub in as Defender")
        #expect(!row.hasPrefix("Sub in"))
    }

    @Test func subtitleAndFooterNameTheOutgoingPlayer() {
        #expect(ManualSubstitutionCopy.subtitle(outgoing: "Alice Johnson") == "Subbing out Alice Johnson")
        #expect(
            ManualSubstitutionCopy.footerNote(outgoing: "Alice Johnson")
                == "Tap a player to sub them in for Alice Johnson. Their new Stint starts at 0:00.")
    }
}
