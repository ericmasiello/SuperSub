//
//  LiveActivityCopy.swift
//  SubTimer
//
//  The words the Live Activity and Dynamic Island show and speak (#104),
//  derived from `ActiveBenchAttributes.ContentState`'s fields. Also compiled
//  into the ActiveBench widget target (see the SubTimer folder's membership
//  exceptions in project.pbxproj), so it depends only on Foundation and
//  `PlayerInitials`.
//

import Foundation

nonisolated enum LiveActivityCopy {
    /// The app mark's wordmark beside the stopwatch.
    static let appName = "SubTimer"
    /// The caption under the wordmark on the lock screen.
    static let playTimeCaption = "Current Play Time"
    /// The caption under the expanded Dynamic Island's clock.
    static let nextSubCaption = "Next Sub"
    /// The badge while the timer runs.
    static let runningBadge = "Live"
    /// The badge while the timer is paused.
    static let pausedBadge = "Paused"
    /// Where the incoming player goes when the Bench is empty.
    static let noIncomingPlayer = "Bench empty"
    /// What an initials avatar shows for a blank name.
    static let unknownInitials = "?"

    /// The lock screen's pill: "5 Active • 3 Bench".
    static func countsPill(active: Int, bench: Int) -> String {
        "\(active) Active • \(bench) Bench"
    }

    /// The expanded Dynamic Island's counts line: "5 active · 3 bench".
    static func countsLine(active: Int, bench: Int) -> String {
        "\(active) active · \(bench) bench"
    }

    /// A player's initials for an avatar, or `unknownInitials` for a blank name.
    static func initials(_ name: String) -> String {
        let initials = PlayerInitials.from(name)
        return initials.isEmpty ? unknownInitials : initials
    }

    /// The compact Dynamic Island's trailing text: "AC → DL". Nil without an
    /// outgoing player; an empty Bench shows a dash for the incoming one.
    static func compactSwap(subOut: String?, subIn: String?) -> String? {
        guard let subOut else { return nil }
        return "\(initials(subOut)) → \(subIn.map(initials) ?? "–")"
    }

    /// What VoiceOver reads for the Swap Recommendation. Nil without an
    /// outgoing player.
    static func swapAccessibilityLabel(subOut: String?, subIn: String?) -> String? {
        guard let subOut else { return nil }
        guard let subIn else { return "Next Sub: \(subOut) out, \(noIncomingPlayer)" }
        return "Next Sub: \(subOut) out, \(subIn) in"
    }
}
