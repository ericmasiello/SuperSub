//
//  TeamManagerTeamTests.swift
//  SubTimerTests
//
//  Created by SubTimer on 12/15/26.
//

import Foundation
@testable import SubTimer
import SwiftData
import Testing

/// `TeamManager`'s Team creation/editing (#88), kept apart from the roster and
/// defaults tests in `TeamManagerTests`.
struct TeamManagerTeamTests {
    private func makeContext() throws -> ModelContext {
        let schema = Schema([Player.self, Team.self, RosterMembership.self, Game.self, Stint.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        return ModelContext(container)
    }

    @Test func createTeamUsesStandardTeamDefaults() throws {
        let context = try makeContext()
        let manager = TeamManager(context: context)

        let team = manager.createTeam(name: "Hoops", sport: "Basketball")

        #expect(team.name == "Hoops")
        #expect(team.sport == "Basketball")
        #expect(team.preferredPlayTimeSeconds == Team.defaultPreferredPlayTimeSeconds)
        #expect(team.activePlayersCount == Team.defaultActivePlayersCount)
        #expect(try context.fetch(FetchDescriptor<Team>()).count == 1)
    }

    @Test func createTeamLeavesExistingTeamUntouched() throws {
        let context = try makeContext()
        let first = Team(name: "Warriors", sport: "Soccer", preferredPlayTimeSeconds: 120, activePlayersCount: 5)
        context.insert(first)
        let manager = TeamManager(context: context)

        let second = manager.createTeam(name: "Hoops", sport: "Basketball")

        #expect(second.id != first.id)
        #expect(first.name == "Warriors")
        #expect(first.sport == "Soccer")
        #expect(first.preferredPlayTimeSeconds == 120)
        #expect(first.activePlayersCount == 5)
        #expect(try context.fetch(FetchDescriptor<Team>()).count == 2)
    }

    @Test func secondTeamRosterAndGamesAreIndependentOfFirst() throws {
        let context = try makeContext()
        let teamManager = TeamManager(context: context)
        let gameManager = GameManager(context: context)
        let first = teamManager.createTeam(name: "Warriors", sport: "Soccer")
        let second = teamManager.createTeam(name: "Hoops", sport: "Basketball")
        let alice = Player(name: "Alice")
        let bob = Player(name: "Bob")
        context.insert(alice)
        context.insert(bob)
        try teamManager.addToRoster(player: alice, team: first)
        try teamManager.addToRoster(player: bob, team: second)
        let firstGame = Game(preferredPlayTimeSeconds: 180, activePlayersCount: 4, team: first)
        let secondGame = Game(preferredPlayTimeSeconds: 180, activePlayersCount: 4, team: second)
        context.insert(firstGame)
        context.insert(secondGame)

        try gameManager.transition(playerId: alice.id, to: .active, in: firstGame)

        #expect(teamManager.rosterPlayers(for: first).map(\.name) == ["Alice"])
        #expect(teamManager.rosterPlayers(for: second).map(\.name) == ["Bob"])
        #expect(first.games?.map(\.id) == [firstGame.id])
        #expect(second.games?.map(\.id) == [secondGame.id])
        #expect(firstGame.activeOrder == [alice.id])
        #expect(secondGame.activeOrder.isEmpty)
        #expect(secondGame.stints?.isEmpty ?? true)
    }

    @Test func updateTeamChangesNameAndSportOnly() throws {
        let context = try makeContext()
        let team = Team(name: "Warriors", sport: "Soccer", preferredPlayTimeSeconds: 120, activePlayersCount: 5)
        context.insert(team)
        let manager = TeamManager(context: context)

        manager.updateTeam(team, name: "Lightning", sport: "Futsal")

        #expect(team.name == "Lightning")
        #expect(team.sport == "Futsal")
        #expect(team.preferredPlayTimeSeconds == 120)
        #expect(team.activePlayersCount == 5)
    }

    @Test func firstTeamOrCreateReturnsFirstTeamByName() throws {
        let context = try makeContext()
        context.insert(Team(name: "Warriors", sport: "Soccer"))
        context.insert(Team(name: "Hoops", sport: "Basketball"))
        let manager = TeamManager(context: context)

        let team = manager.firstTeamOrCreate()

        #expect(team.name == "Hoops")
        #expect(try context.fetch(FetchDescriptor<Team>()).count == 2)
    }

    @Test func firstTeamOrCreateCreatesFallbackTeamOnlyOnce() throws {
        let context = try makeContext()
        let manager = TeamManager(context: context)

        let created = manager.firstTeamOrCreate()
        let again = manager.firstTeamOrCreate()

        #expect(created.name == TeamManager.fallbackTeamName)
        #expect(created.sport == TeamManager.fallbackTeamSport)
        #expect(again.id == created.id)
        #expect(try context.fetch(FetchDescriptor<Team>()).count == 1)
    }
}
