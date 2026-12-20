//
//  PlayTimeStatus.swift
//  SubTimer
//
//  The single rule for whether an Active player's clock is in Overtime
//  (see GLOSSARY.md), shared by the in-app timer views, `LiveActivityManager`
//  and the ActiveBench widget so the clock can't turn red at different
//  instants on different screens or in different processes.
//
//  This file is included in both the main app and widget extension targets
//  (see the SubTimer folder's membership exceptions in project.pbxproj), so
//  it may only depend on Foundation and `TimeFormatter`.

import Foundation

/// An Active player's play time measured against the Preferred Play Time.
///
/// A Preferred Play Time of zero (or less) means "no target": the clock is
/// never in Overtime and there is no remaining/over-by text to show.
/// Overtime starts strictly *after* the Preferred Play Time — a clock that
/// reads exactly 3:00 against a 3:00 target is not yet in Overtime.
nonisolated struct PlayTimeStatus: Equatable {
    let elapsed: TimeInterval
    let preferredPlayTimeSeconds: Int

    init(elapsed: TimeInterval, preferredPlayTimeSeconds: Int) {
        self.elapsed = elapsed
        self.preferredPlayTimeSeconds = preferredPlayTimeSeconds
    }

    /// Builds the status from the Live Activity's timer shape: while running,
    /// elapsed time is measured from `timerRefDate` (start date minus time
    /// already accumulated) to `now`; while paused it is `accumulatedTime`.
    init(
        isRunning: Bool,
        timerRefDate: Date,
        accumulatedTime: TimeInterval,
        preferredPlayTimeSeconds: Int,
        now: Date = Date()
    ) {
        let elapsed = isRunning ? now.timeIntervalSince(timerRefDate) : accumulatedTime
        self.init(elapsed: elapsed, preferredPlayTimeSeconds: preferredPlayTimeSeconds)
    }

    var hasPreferredTime: Bool {
        preferredPlayTimeSeconds > 0
    }

    var isOvertime: Bool {
        hasPreferredTime && elapsed > TimeInterval(preferredPlayTimeSeconds)
    }

    /// Time left before Overtime; negative once over. Not clamped, so callers
    /// that need "over by" should use `overBy`.
    var remaining: TimeInterval {
        TimeInterval(preferredPlayTimeSeconds) - elapsed
    }

    /// How far past the Preferred Play Time the clock is; zero when not in Overtime.
    var overBy: TimeInterval {
        isOvertime ? -remaining : 0
    }

    /// How far the clock has filled toward the Preferred Play Time, from 0
    /// to 1: full from the moment it reaches it, and 0 when there is no
    /// Preferred Play Time to fill toward. Drives the Timer card's bar.
    var progress: Double {
        guard hasPreferredTime else { return 0 }
        return min(max(elapsed / TimeInterval(preferredPlayTimeSeconds), 0), 1)
    }

    /// "Over by M:SS" in Overtime, otherwise "Preferred: M:SS"; nil when
    /// there is no Preferred Play Time to compare against.
    var displayText: String? {
        guard hasPreferredTime else { return nil }
        if isOvertime {
            return "Over by \(TimeFormatter.format(overBy))"
        }
        return "Preferred: \(TimeFormatter.format(TimeInterval(preferredPlayTimeSeconds)))"
    }

    /// The instant a running clock referenced to `timerRefDate` enters
    /// Overtime, or nil when there is no Preferred Play Time.
    static func overtimeDate(timerRefDate: Date, preferredPlayTimeSeconds: Int) -> Date? {
        guard preferredPlayTimeSeconds > 0 else { return nil }
        return timerRefDate.addingTimeInterval(TimeInterval(preferredPlayTimeSeconds))
    }

    /// When a Live Activity's content goes stale because the clock is about
    /// to enter Overtime (so the system re-renders it red). Nil when paused,
    /// without a Preferred Play Time, or already at/past the Overtime instant.
    static func staleDate(
        isRunning: Bool,
        timerRefDate: Date,
        preferredPlayTimeSeconds: Int,
        now: Date = Date()
    ) -> Date? {
        guard isRunning,
            let overtime = overtimeDate(timerRefDate: timerRefDate, preferredPlayTimeSeconds: preferredPlayTimeSeconds)
        else { return nil }
        return overtime > now ? overtime : nil
    }
}
