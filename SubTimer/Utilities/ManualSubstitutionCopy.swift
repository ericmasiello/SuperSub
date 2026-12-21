//
//  ManualSubstitutionCopy.swift
//  SubTimer
//
//  The words the Manual Substitution sheet shows and speaks (#101). A Bench
//  row shows "TOTAL PLAYED" under its time, but is still read as one element
//  whose label includes "Total: m:ss", as the Timer screen's Bench rows are.
//

import Foundation

nonisolated enum ManualSubstitutionCopy {
    /// The line under the title naming the player going out.
    static func subtitle(outgoing: String) -> String {
        "Subbing out \(outgoing)"
    }

    /// The note at the foot of the sheet.
    static func footerNote(outgoing: String) -> String {
        "Tap a player to sub them in for \(outgoing). Their new Stint starts at 0:00."
    }

    /// The caption under a Bench row's time.
    static let totalPlayedCaption = "Total played"

    /// What a Bench row is read as: name, Preferred Position, the Guest
    /// marker for an Ad-hoc Player, then "Total: m:ss".
    static func rowAccessibilityLabel(
        name: String, preferredPosition: String?, isAdHoc: Bool, totalPlayTime: TimeInterval
    ) -> String {
        var parts = [name]
        if let preferredPosition, !preferredPosition.isEmpty {
            parts.append(preferredPosition)
        }
        if isAdHoc {
            parts.append("Guest for this Game")
        }
        parts.append("Total: \(TimeFormatter.format(totalPlayTime))")
        return parts.joined(separator: ", ")
    }

    /// The text on the chip that subs a player in at their Preferred
    /// Position.
    static func suggestionTitle(position: String) -> String {
        "Sub in as \(position)"
    }

    /// The label of the chip that subs a player in at their Preferred
    /// Position in one tap.
    static func suggestionAccessibilityLabel(name: String, position: String) -> String {
        "Sub in \(name) as \(position)"
    }

    static let emptyBenchTitle = "No players on the Bench"
    static let emptyBenchHint =
        "Bring a player back from Temporarily Out, or add a player for this Game, to sub them in."
}
