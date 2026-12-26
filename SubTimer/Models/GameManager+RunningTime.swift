//
//  GameManager+RunningTime.swift
//  SubTimer
//
//  Running Time: each Game's hidden stopwatch, which Stints and the primary
//  timer are measured in, so neither moves while the timer is paused (#137).
//

import Foundation

extension GameManager {
    /// `game`'s Running Time at `now`: what it banked up to its last pause,
    /// plus the run in progress, if any.
    func runningTime(in game: Game, now: Date = Date()) -> TimeInterval {
        guard let since = game.runningSince else { return game.runningTimeAccumulated }
        return game.runningTimeAccumulated + max(0, now.timeIntervalSince(since))
    }

    /// Whether `game`'s timer is running.
    func isRunning(_ game: Game) -> Bool {
        game.runningSince != nil
    }

    /// Starts `game`'s Running Time as of `date`. Does nothing while it
    /// already runs. Passing the moment the app was minimized, on its return,
    /// counts the time away.
    func startRunningTime(in game: Game, at date: Date = Date()) {
        guard game.runningSince == nil else { return }
        game.runningSince = date
    }

    /// Pauses `game`'s Running Time at `date`, banking the run, and records
    /// it as the Game's duration. Does nothing while it's already paused.
    func pauseRunningTime(in game: Game, at date: Date = Date()) {
        guard game.runningSince != nil else { return }
        game.runningTimeAccumulated = runningTime(in: game, now: date)
        game.runningSince = nil
        game.duration = game.runningTimeAccumulated
    }

    /// The primary timer's reading at `now`: Running Time since the last
    /// Substitution or Reset.
    func primaryTimerReading(in game: Game, now: Date = Date()) -> TimeInterval {
        max(0, runningTime(in: game, now: now) - game.primaryTimerStart)
    }

    /// Zeroes the primary timer at `date` without pausing it, as a
    /// Substitution does.
    func restartPrimaryTimer(in game: Game, at date: Date = Date()) {
        game.primaryTimerStart = runningTime(in: game, now: date)
    }

    /// "Reset Timer", and parking a Game when the coach switches Team: pauses
    /// Running Time and zeroes the primary timer. Nothing ends; open Stints
    /// keep their times, frozen until the timer runs again.
    func resetPrimaryTimer(in game: Game, at date: Date = Date()) {
        pauseRunningTime(in: game, at: date)
        restartPrimaryTimer(in: game, at: date)
    }

    /// Ends `game` at `date` ("Clear Current Session"): pauses Running Time,
    /// closes every open Stint at the current reading, and sets `endDate`.
    func endGame(_ game: Game, at date: Date = Date()) {
        pauseRunningTime(in: game, at: date)
        for stint in game.stints ?? [] where stint.endDate == nil {
            close(stint, in: game, at: date)
        }
        game.endDate = date
    }
}
