//
//  ManualSubstitutionCopy.swift
//  SubTimer
//
//  The words the Manual Substitution sheet shows and speaks (#101). A Bench
//  row shows "TOTAL PLAYED" under its time, but is still read as one element
//  whose label includes "Total: m:ss", as the Timer screen's Bench rows are.
//

import Foundation

/// What one Bench row in the sheet shows and is read as, so the row's look
/// and its spoken label come from the same values.
nonisolated struct BenchRowInfo: Equatable {
    let name: String
    /// Nil when the player has none; a blank position counts as none.
    let preferredPosition: String?
    let isAdHoc: Bool
    let totalPlayTime: TimeInterval

    init(name: String, preferredPosition: String?, isAdHoc: Bool, totalPlayTime: TimeInterval) {
        self.name = name
        self.preferredPosition = preferredPosition.flatMap { $0.isEmpty ? nil : $0 }
        self.isAdHoc = isAdHoc
        self.totalPlayTime = totalPlayTime
    }

    /// What the row is read as: name, Preferred Position, the Guest marker
    /// for an Ad-hoc Player, then "Total: m:ss".
    var accessibilityLabel: String {
        var parts = [name]
        if let preferredPosition {
            parts.append(preferredPosition)
        }
        if isAdHoc {
            parts.append(AdHocPlayerCopy.guestMarker)
        }
        parts.append("Total: \(TimeFormatter.format(totalPlayTime))")
        return parts.joined(separator: ", ")
    }
}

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
