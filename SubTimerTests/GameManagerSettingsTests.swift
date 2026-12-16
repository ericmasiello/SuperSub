//
//  GameManagerSettingsTests.swift
//  SubTimerTests
//
//  Created by SubTimer on 12/15/26.
//

import Foundation
@testable import SubTimer
import SwiftData
import Testing

private func makeSettingsTestContext() throws -> ModelContext {
    let schema = Schema([Player.self, Team.self, RosterMembership.self, Game.self, Stint.self])
    let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
    let container = try ModelContainer(for: schema, configurations: [configuration])
    return ModelContext(container)
}

/// A Team with `rosterSize` Roster players and defaults of 3:00 / 4 Active.
private func makeTeam(rosterSize: Int, in context: ModelContext) throws -> (Team, [Player]) {
    let team = Team(name: "Warriors", sport: "Soccer", preferredPlayTimeSeconds: 180, activePlayersCount: 4)
    context.insert(team)
    let teamManager = TeamManager(context: context)
    let players = (0 ..< rosterSize).map { Player(name: "Player \($0)") }
    for player in players {
        context.insert(player)
        try teamManager.addToRoster(player: player, team: team)
    }
    return (team, players)
}

/// `GameManager.updateSettings`/`createGame`/`participantCount`: the per-Game
/// Preferred Play Time / Active Players Count override (#94).
struct GameManagerSettingsTests {
    @Test func createGameCopiesTheTeamDefaultsAndBenchesTheRoster() throws {
        let context = try makeSettingsTestContext()
        let (team, players) = try makeTeam(rosterSize: 3, in: context)

        let game = GameManager(context: context).createGame(for: team, bench: players)

        #expect(game.team?.id == team.id)
        #expect(game.endDate == nil)
        #expect(game.preferredPlayTimeSeconds == 180)
        #expect(game.activePlayersCount == 4)
        #expect(game.benchOrder == players.map(\.id))
    }

    @Test func updateSettingsChangesTheGameAndNotTheTeam() throws {
        let context = try makeSettingsTestContext()
        let (team, players) = try makeTeam(rosterSize: 6, in: context)
        let manager = GameManager(context: context)
        let game = manager.createGame(for: team, bench: players)

        manager.updateSettings(game: game, preferredPlayTimeSeconds: 120, activePlayersCount: 3)

        #expect(game.preferredPlayTimeSeconds == 120)
        #expect(game.activePlayersCount == 3)
        #expect(team.preferredPlayTimeSeconds == 180)
        #expect(team.activePlayersCount == 4)
    }

    @Test func nextGameAfterClearingStartsFromTeamDefaultsNotThePreviousOverride() throws {
        let context = try makeSettingsTestContext()
        let (team, players) = try makeTeam(rosterSize: 6, in: context)
        let manager = GameManager(context: context)
        let overridden = manager.createGame(for: team, bench: players)
        manager.updateSettings(game: overridden, preferredPlayTimeSeconds: 60, activePlayersCount: 2)

        // "Clear Current Session" ends the open Game.
        overridden.endDate = Date()
        let next = manager.createGame(for: team, bench: players)

        #expect(next.preferredPlayTimeSeconds == 180)
        #expect(next.activePlayersCount == 4)
        #expect(overridden.preferredPlayTimeSeconds == 60)
    }

    @Test func activePlayersCountIsBoundedByParticipantCount() throws {
        let context = try makeSettingsTestContext()
        let (team, players) = try makeTeam(rosterSize: 3, in: context)
        let manager = GameManager(context: context)
        let game = manager.createGame(for: team, bench: players)

        manager.updateSettings(game: game, preferredPlayTimeSeconds: 180, activePlayersCount: 10)
        #expect(game.activePlayersCount == 3)

        manager.updateSettings(game: game, preferredPlayTimeSeconds: 180, activePlayersCount: 0)
        #expect(game.activePlayersCount == 1)
    }

    @Test func participantCountIncludesAdHocPlayers() throws {
        let context = try makeSettingsTestContext()
        let (team, players) = try makeTeam(rosterSize: 3, in: context)
        let manager = GameManager(context: context)
        let game = manager.createGame(for: team, bench: players)
        let walkOn = Player(name: "Walk-on")
        context.insert(walkOn)
        try manager.addAdHocPlayer(walkOn, to: game)

        #expect(manager.participantCount(in: game) == 4)

        manager.updateSettings(game: game, preferredPlayTimeSeconds: 180, activePlayersCount: 4)
        #expect(game.activePlayersCount == 4)
    }

    @Test func participantCountIgnoresIdsOfDeletedPlayers() throws {
        let context = try makeSettingsTestContext()
        let (team, players) = try makeTeam(rosterSize: 3, in: context)
        let manager = GameManager(context: context)
        let game = manager.createGame(for: team, bench: players)

        try TeamManager(context: context).removeFromRoster(player: players[0], team: team)
        context.delete(players[0])
        try context.save()

        #expect(manager.participantCount(in: game) == 2)
    }

    @Test func loweringBelowTheActiveCountBenchesNobody() throws {
        let context = try makeSettingsTestContext()
        let (team, players) = try makeTeam(rosterSize: 6, in: context)
        let manager = GameManager(context: context)
        let game = manager.createGame(for: team, bench: players)
        for player in players.prefix(4) {
            try manager.transition(playerId: player.id, to: .active, in: game)
        }

        manager.updateSettings(game: game, preferredPlayTimeSeconds: 180, activePlayersCount: 2)

        #expect(game.activePlayersCount == 2)
        #expect(game.activeOrder == players.prefix(4).map(\.id))
        #expect((game.stints ?? []).filter { $0.endDate == nil }.count == 4)
    }
}
