//
//  GameManagerStintPositionTests.swift
//  SubTimerTests
//
//  Created by SubTimer on 12/15/26.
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

struct GameManagerStintPositionTests {
    private func openStints(of player: Player, in game: Game) -> [Stint] {
        (game.stints ?? []).filter { $0.player?.id == player.id && $0.endDate == nil }
    }

    @Test func transitionWithoutPositionOpensStintWithNilPosition() throws {
        let context = try makeGameManagerTestContext()
        let player = Player(name: "Alex")
        let game = Game()
        context.insert(player)
        context.insert(game)
        let manager = GameManager(context: context)

        try manager.transition(playerId: player.id, to: .active, in: game)

        #expect(openStints(of: player, in: game).first?.position == nil)
        #expect(manager.currentPosition(playerId: player.id, in: game) == nil)
    }

    @Test func transitionWithPositionRecordsItOnTheNewlyOpenedStint() throws {
        let context = try makeGameManagerTestContext()
        let player = Player(name: "Alex")
        let game = Game()
        context.insert(player)
        context.insert(game)
        let manager = GameManager(context: context)

        try manager.transition(playerId: player.id, to: .active, in: game, position: "Goalie")

        #expect(openStints(of: player, in: game).first?.position == "Goalie")
        #expect(manager.currentPosition(playerId: player.id, in: game) == "Goalie")
    }

    @Test func transitionIgnoresPositionWhenItDoesNotOpenAStint() throws {
        let context = try makeGameManagerTestContext()
        let player = Player(name: "Alex")
        let game = Game()
        context.insert(player)
        context.insert(game)
        let manager = GameManager(context: context)

        try manager.transition(playerId: player.id, to: .active, in: game, position: "Goalie")
        try manager.transition(playerId: player.id, to: .active, in: game, position: "Striker")

        #expect((game.stints ?? []).count == 1)
        #expect(manager.currentPosition(playerId: player.id, in: game) == "Goalie")

        try manager.transition(playerId: player.id, to: .benched, in: game, position: "Striker")

        #expect(game.stints?.first?.position == "Goalie")
        #expect(manager.currentPosition(playerId: player.id, in: game) == nil)
    }

    @Test func setPositionSetsChangesAndClearsTheOpenStintsPosition() throws {
        let context = try makeGameManagerTestContext()
        let player = Player(name: "Alex")
        let game = Game()
        context.insert(player)
        context.insert(game)
        let manager = GameManager(context: context)
        try manager.transition(playerId: player.id, to: .active, in: game)

        try manager.setPosition("Goalie", forOpenStintOf: player.id, in: game)
        #expect(manager.currentPosition(playerId: player.id, in: game) == "Goalie")

        try manager.setPosition("Left Back", forOpenStintOf: player.id, in: game)
        #expect(manager.currentPosition(playerId: player.id, in: game) == "Left Back")

        try manager.setPosition(nil, forOpenStintOf: player.id, in: game)
        #expect(manager.currentPosition(playerId: player.id, in: game) == nil)
        #expect((game.stints ?? []).count == 1)
    }

    @Test func positionIsTrimmedAndBlankBecomesNil() throws {
        let context = try makeGameManagerTestContext()
        let player = Player(name: "Alex")
        let game = Game()
        context.insert(player)
        context.insert(game)
        let manager = GameManager(context: context)

        try manager.transition(playerId: player.id, to: .active, in: game, position: "  Goalie \n")
        #expect(manager.currentPosition(playerId: player.id, in: game) == "Goalie")

        try manager.setPosition("   ", forOpenStintOf: player.id, in: game)
        #expect(manager.currentPosition(playerId: player.id, in: game) == nil)

        try manager.setPosition(" Striker ", forOpenStintOf: player.id, in: game)
        #expect(manager.currentPosition(playerId: player.id, in: game) == "Striker")

        try manager.setPosition("", forOpenStintOf: player.id, in: game)
        #expect(manager.currentPosition(playerId: player.id, in: game) == nil)
    }

    @Test func setPositionThrowsWhenPlayerHasNoOpenStint() throws {
        let context = try makeGameManagerTestContext()
        let player = Player(name: "Alex")
        let game = Game(benchOrder: [player.id])
        context.insert(player)
        context.insert(game)
        let manager = GameManager(context: context)

        #expect(throws: GameManagerError.noOpenStint) {
            try manager.setPosition("Goalie", forOpenStintOf: player.id, in: game)
        }
        #expect((game.stints ?? []).isEmpty)
        #expect(manager.currentPosition(playerId: player.id, in: game) == nil)
    }

    @Test func twoStintsForTheSamePlayerInOneGameKeepTheirOwnPositions() throws {
        let context = try makeGameManagerTestContext()
        let player = Player(name: "Alex")
        let game = Game()
        context.insert(player)
        context.insert(game)
        let manager = GameManager(context: context)

        try manager.transition(playerId: player.id, to: .active, in: game, position: "Goalie")
        try manager.transition(playerId: player.id, to: .benched, in: game)
        try manager.transition(playerId: player.id, to: .active, in: game)
        try manager.setPosition("Striker", forOpenStintOf: player.id, in: game)

        let stints = (game.stints ?? []).filter { $0.player?.id == player.id }
        let closed = stints.filter { $0.endDate != nil }
        let open = stints.filter { $0.endDate == nil }
        #expect(stints.count == 2)
        #expect(closed.map(\.position) == ["Goalie"])
        #expect(open.map(\.position) == ["Striker"])
        #expect(manager.currentPosition(playerId: player.id, in: game) == "Striker")
    }

    @Test func positionDoesNotAffectPlayTimeTotals() throws {
        let context = try makeGameManagerTestContext()
        let withPosition = Player(name: "Alex")
        let withoutPosition = Player(name: "Blair")
        let game = Game()
        context.insert(withPosition)
        context.insert(withoutPosition)
        context.insert(game)
        let manager = GameManager(context: context)

        try manager.transition(playerId: withPosition.id, to: .active, in: game, position: "Goalie")
        try manager.transition(playerId: withoutPosition.id, to: .active, in: game)
        // Pin both Stints to the same start so their durations are comparable.
        let start = Date(timeIntervalSince1970: 1_000)
        for stint in game.stints ?? [] {
            stint.startDate = start
        }
        try manager.setPosition("Striker", forOpenStintOf: withPosition.id, in: game)

        let now = start.addingTimeInterval(90)
        #expect(manager.currentPlayDuration(playerId: withPosition.id, in: game, now: now) == 90)
        #expect(manager.totalPlayTime(playerId: withPosition.id, in: game, now: now) == 90)
        #expect(
            manager.totalPlayTime(playerId: withPosition.id, in: game, now: now)
                == manager.totalPlayTime(playerId: withoutPosition.id, in: game, now: now)
        )
    }

    @Test func automaticSubstitutionOpensIncomingStintWithNilPosition() throws {
        let context = try makeGameManagerTestContext()
        let outgoing = Player(name: "Alex")
        let incoming = Player(name: "Blair")
        let game = Game(benchOrder: [incoming.id])
        context.insert(outgoing)
        context.insert(incoming)
        context.insert(game)
        let manager = GameManager(context: context)
        try manager.transition(playerId: outgoing.id, to: .active, in: game, position: "Goalie")

        let substitution = try manager.automaticSubstitution(game: game)

        #expect(substitution?.incomingPlayerId == incoming.id)
        #expect(manager.currentPosition(playerId: incoming.id, in: game) == nil)
        #expect(manager.currentPosition(playerId: outgoing.id, in: game) == nil)
    }

    @Test func manualSubstitutionRecordsIncomingPositionAndLeavesOutgoingStintUntouched() throws {
        let context = try makeGameManagerTestContext()
        let outgoing = Player(name: "Alex")
        let incoming = Player(name: "Blair")
        let game = Game(benchOrder: [incoming.id])
        context.insert(outgoing)
        context.insert(incoming)
        context.insert(game)
        let manager = GameManager(context: context)
        try manager.transition(playerId: outgoing.id, to: .active, in: game, position: "Goalie")

        try manager.manualSubstitution(
            outgoing: outgoing.id, incoming: incoming.id, game: game, incomingPosition: " Striker "
        )

        #expect(openStints(of: incoming, in: game).map(\.position) == ["Striker"])
        #expect(manager.currentPosition(playerId: incoming.id, in: game) == "Striker")
        let outgoingStints = (game.stints ?? []).filter { $0.player?.id == outgoing.id }
        #expect(outgoingStints.count == 1)
        #expect(outgoingStints.first?.endDate != nil)
        #expect(outgoingStints.first?.position == "Goalie")
    }

    @Test func manualSubstitutionWithoutIncomingPositionOpensStintWithNilPosition() throws {
        let context = try makeGameManagerTestContext()
        let outgoing = Player(name: "Alex")
        let incoming = Player(name: "Blair")
        let game = Game(benchOrder: [incoming.id])
        context.insert(outgoing)
        context.insert(incoming)
        context.insert(game)
        let manager = GameManager(context: context)
        try manager.transition(playerId: outgoing.id, to: .active, in: game)

        try manager.manualSubstitution(outgoing: outgoing.id, incoming: incoming.id, game: game)

        #expect(openStints(of: incoming, in: game).count == 1)
        #expect(manager.currentPosition(playerId: incoming.id, in: game) == nil)
    }
}
