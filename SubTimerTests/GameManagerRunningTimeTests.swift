//
//  GameManagerRunningTimeTests.swift
//  SubTimerTests
//
//  Running Time (#137): Stints and the primary timer stand still while the
//  timer is paused.
//

import Foundation
@testable import SubTimer
import SwiftData
import Testing

private func makeGameManagerTestContext() throws -> ModelContext {
    let schema = Schema([Player.self, Team.self, RosterMembership.self, Game.self, Stint.self])
    let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
    let container = try ModelContainer(for: schema, configurations: [configuration])
    return ModelContext(container)
}

private let start = Date(timeIntervalSince1970: 10_000)

struct GameManagerRunningTimeTests {
    // MARK: - Running Time

    @Test func runningTimeIsZeroForANewGame() throws {
        let context = try makeGameManagerTestContext()
        let game = Game()
        context.insert(game)

        #expect(GameManager(context: context).runningTime(in: game) == 0)
        #expect(GameManager(context: context).isRunning(game) == false)
    }

    @Test func runningTimeCountsWhileRunning() throws {
        let context = try makeGameManagerTestContext()
        let game = Game()
        context.insert(game)
        let manager = GameManager(context: context)

        manager.startRunningTime(in: game, at: start)

        #expect(manager.isRunning(game))
        #expect(manager.runningTime(in: game, now: start.addingTimeInterval(42)) == 42)
    }

    @Test func runningTimeStandsStillWhilePaused() throws {
        let context = try makeGameManagerTestContext()
        let game = Game()
        context.insert(game)
        let manager = GameManager(context: context)

        manager.startRunningTime(in: game, at: start)
        manager.pauseRunningTime(in: game, at: start.addingTimeInterval(30))

        #expect(manager.isRunning(game) == false)
        #expect(manager.runningTime(in: game, now: start.addingTimeInterval(30)) == 30)
        #expect(manager.runningTime(in: game, now: start.addingTimeInterval(3_000)) == 30)
    }

    @Test func runningTimeAddsUpAcrossPauses() throws {
        let context = try makeGameManagerTestContext()
        let game = Game()
        context.insert(game)
        let manager = GameManager(context: context)

        manager.startRunningTime(in: game, at: start)
        manager.pauseRunningTime(in: game, at: start.addingTimeInterval(30))
        manager.startRunningTime(in: game, at: start.addingTimeInterval(100))

        #expect(manager.runningTime(in: game, now: start.addingTimeInterval(110)) == 40)
    }

    @Test func startingWhileRunningKeepsTheOriginalStart() throws {
        let context = try makeGameManagerTestContext()
        let game = Game()
        context.insert(game)
        let manager = GameManager(context: context)

        manager.startRunningTime(in: game, at: start)
        manager.startRunningTime(in: game, at: start.addingTimeInterval(20))

        #expect(manager.runningTime(in: game, now: start.addingTimeInterval(30)) == 30)
    }

    @Test func pausingWhilePausedChangesNothing() throws {
        let context = try makeGameManagerTestContext()
        let game = Game(runningTimeAccumulated: 50, primaryTimerStart: 10)
        context.insert(game)
        let manager = GameManager(context: context)

        manager.pauseRunningTime(in: game, at: start)

        #expect(game.runningTimeAccumulated == 50)
        #expect(game.duration == 0)
    }

    @Test func pausingRecordsRunningTimeAsTheGamesDuration() throws {
        let context = try makeGameManagerTestContext()
        let game = Game(startDate: start.addingTimeInterval(-10_000))
        context.insert(game)
        let manager = GameManager(context: context)

        manager.startRunningTime(in: game, at: start)
        manager.pauseRunningTime(in: game, at: start.addingTimeInterval(90))

        #expect(game.duration == 90)
    }

    @Test func resumingFromTheMomentTheAppWasMinimizedCountsTheTimeAway() throws {
        let context = try makeGameManagerTestContext()
        let game = Game()
        context.insert(game)
        let manager = GameManager(context: context)
        let minimized = start.addingTimeInterval(60)

        manager.startRunningTime(in: game, at: start)
        manager.pauseRunningTime(in: game, at: minimized)
        manager.startRunningTime(in: game, at: minimized)

        #expect(manager.runningTime(in: game, now: minimized.addingTimeInterval(300)) == 360)
    }

    // MARK: - Stints in Running Time

    @Test func aNewStintIsStampedWithTheCurrentRunningTime() throws {
        let context = try makeGameManagerTestContext()
        let player = Player(name: "Alex")
        let game = Game(runningTimeAccumulated: 75)
        context.insert(player)
        context.insert(game)

        try GameManager(context: context).transition(playerId: player.id, to: .active, in: game)

        let stint = try #require(game.stints?.first)
        #expect(stint.startRunningTime == 75)
        #expect(stint.endRunningTime == nil)
    }

    @Test func closingAStintStampsTheCurrentRunningTime() throws {
        let context = try makeGameManagerTestContext()
        let player = Player(name: "Alex")
        let game = Game(runningTimeAccumulated: 75)
        context.insert(player)
        context.insert(game)
        let manager = GameManager(context: context)
        try manager.transition(playerId: player.id, to: .active, in: game)
        manager.startRunningTime(in: game, at: start)
        manager.pauseRunningTime(in: game, at: start.addingTimeInterval(125))

        try manager.transition(playerId: player.id, to: .benched, in: game)

        let stint = try #require(game.stints?.first)
        #expect(stint.endRunningTime == 200)
        #expect(manager.totalPlayTime(playerId: player.id, in: game) == 125)
    }

    @Test func anActivePlayersTimeStandsStillWhilePaused() throws {
        let context = try makeGameManagerTestContext()
        let player = Player(name: "Alex")
        let game = Game()
        context.insert(player)
        context.insert(game)
        let manager = GameManager(context: context)
        try manager.transition(playerId: player.id, to: .active, in: game)

        manager.startRunningTime(in: game, at: start)
        manager.pauseRunningTime(in: game, at: start.addingTimeInterval(45))

        let later = start.addingTimeInterval(1_000)
        #expect(manager.currentPlayDuration(playerId: player.id, in: game, now: later) == 45)
        #expect(manager.totalPlayTime(playerId: player.id, in: game, now: later) == 45)
    }

    @Test func anActivePlayersTimeCountsWhileRunning() throws {
        let context = try makeGameManagerTestContext()
        let player = Player(name: "Alex")
        let game = Game()
        context.insert(player)
        context.insert(game)
        let manager = GameManager(context: context)
        try manager.transition(playerId: player.id, to: .active, in: game)

        manager.startRunningTime(in: game, at: start)

        #expect(manager.currentPlayDuration(playerId: player.id, in: game, now: start.addingTimeInterval(12)) == 12)
    }

    @Test func aPauseInTheMiddleOfAStintIsLeftOut() throws {
        let context = try makeGameManagerTestContext()
        let player = Player(name: "Alex")
        let game = Game()
        context.insert(player)
        context.insert(game)
        let manager = GameManager(context: context)
        try manager.transition(playerId: player.id, to: .active, in: game)

        manager.startRunningTime(in: game, at: start)
        manager.pauseRunningTime(in: game, at: start.addingTimeInterval(20))
        manager.startRunningTime(in: game, at: start.addingTimeInterval(500))

        #expect(manager.currentPlayDuration(playerId: player.id, in: game, now: start.addingTimeInterval(510)) == 30)
    }

    @Test func subbingInWhilePausedStartsAtZeroUntilTheTimerRuns() throws {
        let context = try makeGameManagerTestContext()
        let player = Player(name: "Alex")
        let game = Game(runningTimeAccumulated: 300)
        context.insert(player)
        context.insert(game)
        let manager = GameManager(context: context)

        try manager.transition(playerId: player.id, to: .active, in: game)

        #expect(manager.currentPlayDuration(playerId: player.id, in: game, now: start.addingTimeInterval(60)) == 0)
        manager.startRunningTime(in: game, at: start)
        #expect(manager.currentPlayDuration(playerId: player.id, in: game, now: start.addingTimeInterval(5)) == 5)
    }

    @Test func aStintFromBeforeRunningTimeIsMeasuredByItsDates() throws {
        let context = try makeGameManagerTestContext()
        let player = Player(name: "Alex")
        let game = Game(runningTimeAccumulated: 9_999)
        context.insert(player)
        context.insert(game)
        let closed = Stint(
            startDate: start, endDate: start.addingTimeInterval(100), player: player, game: game
        )
        let open = Stint(startDate: start.addingTimeInterval(200), player: player, game: game)
        context.insert(closed)
        context.insert(open)
        game.stints = [closed, open]
        let manager = GameManager(context: context)

        let now = start.addingTimeInterval(230)
        #expect(manager.duration(of: closed, in: game, now: now) == 100)
        #expect(manager.currentPlayDuration(playerId: player.id, in: game, now: now) == 30)
        #expect(manager.totalPlayTime(playerId: player.id, in: game, now: now) == 130)
    }
}

/// The primary timer and ending a Game, both measured in Running Time.
struct GameManagerPrimaryTimerTests {
    // MARK: - Primary timer

    @Test func primaryTimerCountsRunningTimeSinceItsStart() throws {
        let context = try makeGameManagerTestContext()
        let game = Game(runningTimeAccumulated: 100, primaryTimerStart: 40)
        context.insert(game)

        #expect(GameManager(context: context).primaryTimerReading(in: game) == 60)
    }

    @Test func aSubstitutionZeroesThePrimaryTimerWithoutPausingIt() throws {
        let context = try makeGameManagerTestContext()
        let outgoing = Player(name: "Out")
        let incoming = Player(name: "In")
        let game = Game(activeOrder: [outgoing.id], benchOrder: [incoming.id])
        context.insert(outgoing)
        context.insert(incoming)
        context.insert(game)
        let manager = GameManager(context: context)
        manager.startRunningTime(in: game, at: Date().addingTimeInterval(-120))

        try manager.automaticSubstitution(game: game)

        #expect(manager.isRunning(game))
        #expect(manager.primaryTimerReading(in: game) < 1)
        #expect(manager.primaryTimerReading(in: game, now: Date().addingTimeInterval(10)) > 9)
    }

    @Test func aManualSubstitutionZeroesThePrimaryTimer() throws {
        let context = try makeGameManagerTestContext()
        let outgoing = Player(name: "Out")
        let incoming = Player(name: "In")
        let game = Game(
            activeOrder: [outgoing.id], benchOrder: [incoming.id], runningTimeAccumulated: 200, primaryTimerStart: 50
        )
        context.insert(outgoing)
        context.insert(incoming)
        context.insert(game)
        let manager = GameManager(context: context)

        try manager.manualSubstitution(outgoing: outgoing.id, incoming: incoming.id, game: game)

        #expect(game.primaryTimerStart == 200)
        #expect(manager.primaryTimerReading(in: game) == 0)
    }

    @Test func resetZeroesThePrimaryTimerPausesRunningTimeAndEndsNothing() throws {
        let context = try makeGameManagerTestContext()
        let player = Player(name: "Alex")
        let game = Game()
        context.insert(player)
        context.insert(game)
        let manager = GameManager(context: context)
        try manager.transition(playerId: player.id, to: .active, in: game)
        manager.startRunningTime(in: game, at: start)

        manager.resetPrimaryTimer(in: game, at: start.addingTimeInterval(80))

        let later = start.addingTimeInterval(500)
        #expect(manager.isRunning(game) == false)
        #expect(manager.primaryTimerReading(in: game, now: later) == 0)
        #expect(manager.runningTime(in: game, now: later) == 80)
        #expect(manager.currentPlayDuration(playerId: player.id, in: game, now: later) == 80)
        #expect(game.endDate == nil)
        #expect(game.stints?.first?.endDate == nil)
    }

    // MARK: - Ending a Game

    @Test func endingAGameClosesEveryOpenStintAtTheCurrentRunningTime() throws {
        let context = try makeGameManagerTestContext()
        let first = Player(name: "A")
        let second = Player(name: "B")
        let game = Game()
        context.insert(first)
        context.insert(second)
        context.insert(game)
        let manager = GameManager(context: context)
        try manager.transition(playerId: first.id, to: .active, in: game)
        try manager.transition(playerId: second.id, to: .active, in: game)
        manager.startRunningTime(in: game, at: start)

        let end = start.addingTimeInterval(150)
        manager.endGame(game, at: end)

        #expect(game.endDate == end)
        #expect(manager.isRunning(game) == false)
        #expect(game.duration == 150)
        #expect(game.stints?.allSatisfy { $0.endDate == end && $0.endRunningTime == 150 } == true)
        #expect(manager.totalPlayTime(playerId: first.id, in: game, now: end.addingTimeInterval(999)) == 150)
    }

    @Test func endingAGameLeavesClosedStintsAsTheyWere() throws {
        let context = try makeGameManagerTestContext()
        let player = Player(name: "A")
        let game = Game(runningTimeAccumulated: 10)
        context.insert(player)
        context.insert(game)
        let manager = GameManager(context: context)
        try manager.transition(playerId: player.id, to: .active, in: game)
        game.runningTimeAccumulated = 40
        try manager.transition(playerId: player.id, to: .benched, in: game)
        let closedAt = try #require(game.stints?.first?.endDate)
        game.runningTimeAccumulated = 90

        manager.endGame(game, at: start)

        #expect(game.stints?.first?.endDate == closedAt)
        #expect(game.stints?.first?.endRunningTime == 40)
    }
}
