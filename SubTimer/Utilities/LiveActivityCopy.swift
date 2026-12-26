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
    /// The badge shown only while the timer runs.
    static let runningBadge = "Live"
    /// Where the incoming player goes when the Bench is empty.
    static let noIncomingPlayer = "Bench empty"
    /// What the compact Dynamic Island's text shows for a blank name. The
    /// avatars show `person.fill` instead, as `PlayerAvatar` does.
    static let unknownInitials = "?"

    /// The lock screen's pill: "5 Active • 3 Bench".
    static func countsPill(active: Int, bench: Int) -> String {
        "\(active) Active • \(bench) Bench"
    }

    /// The expanded Dynamic Island's counts line, with the Game's Active
    /// Players Count as `max`: "5/6 active · 3 bench".
    static func countsLine(active: Int, max: Int, bench: Int) -> String {
        "\(active)/\(max) active · \(bench) bench"
    }

    /// A player's initials for the compact Dynamic Island's text, or
    /// `unknownInitials` for a blank name.
    static func initials(_ name: String) -> String {
        let initials = PlayerInitials.from(name)
        return initials.isEmpty ? unknownInitials : initials
    }

    /// The compact Dynamic Island's trailing text: "AC → DL". An empty Bench
    /// shows a dash for the incoming player.
    static func compactSwap(subOut: String, subIn: String?) -> String {
        "\(initials(subOut)) → \(subIn.map(initials) ?? "–")"
    }

    /// What VoiceOver reads for the Swap Recommendation, starting with the
    /// same `nextSubCaption` the expanded Dynamic Island shows.
    static func swapAccessibilityLabel(subOut: String, subIn: String?) -> String {
        guard let subIn else { return "\(nextSubCaption): \(subOut) out, \(noIncomingPlayer)" }
        return "\(nextSubCaption): \(subOut) out, \(subIn) in"
    }
}
