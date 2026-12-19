//
//  TeamManagerSamplePlayersTests.swift
//  SubTimerTests
//
//  Created by SubTimer on 12/18/26.
//

import Foundation
@testable import SubTimer
import SwiftData
import Testing

/// The Developer section's Add Sample Players and Remove All Players (#128).
struct TeamManagerSamplePlayersTests {
    private func makeContext() throws -> ModelContext {
        let schema = Schema([Player.self, Team.self, RosterMembership.self, Game.self, Stint.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        return ModelContext(container)
    }

    @Test func addSamplePlayersFillsRosterWithAndWithoutPreferredPositions() throws {
        let context = try makeContext()
        let manager = TeamManager(context: context)
        let team = manager.createTeam(name: "Warriors", sport: "Soccer")

        let added = try manager.addSamplePlayers(to: team)

        let roster = manager.rosterPlayers(for: team)
        #expect(added.count == TeamManager.samplePlayers.count)
        #expect(roster.count == TeamManager.samplePlayers.count)
        #expect(Set(roster.map(\.name)) == Set(TeamManager.samplePlayers.map(\.name)))
        let positions = roster.map { manager.membership(player: $0, team: team)?.position }
        #expect(Set(positions.compactMap(\.self)) == ["Goalkeeper", "Defender", "Midfielder", "Forward"])
        #expect(positions.contains(nil))
    }

    @Test func addSamplePlayersTwiceAddsNoDuplicates() throws {
        let context = try makeContext()
        let manager = TeamManager(context: context)
        let team = manager.createTeam(name: "Warriors", sport: "Soccer")

        try manager.addSamplePlayers(to: team)
        let secondTap = try manager.addSamplePlayers(to: team)

        #expect(secondTap.isEmpty)
        #expect(manager.rosterPlayers(for: team).count == TeamManager.samplePlayers.count)
    }

    @Test func addSamplePlayersSkipsOnlyNamesAlreadyOnRoster() throws {
        let context = try makeContext()
        let manager = TeamManager(context: context)
        let team = manager.createTeam(name: "Warriors", sport: "Soccer")
        let existing = Player(name: TeamManager.samplePlayers[0].name)
        context.insert(existing)
        try manager.addToRoster(player: existing, team: team)

        let added = try manager.addSamplePlayers(to: team)

        #expect(added.count == TeamManager.samplePlayers.count - 1)
        #expect(manager.rosterPlayers(for: team).count == TeamManager.samplePlayers.count)
    }

    @Test func addSamplePlayersJoinTheOpenGamesBench() throws {
        let context = try makeContext()
        let manager = TeamManager(context: context)
        let gameManager = GameManager(context: context)
        let team = manager.createTeam(name: "Warriors", sport: "Soccer")
        let game = gameManager.createGame(for: team, bench: [])

        let added = try manager.addSamplePlayers(to: team)

        // `status` defaults to `.benched` for any id, so on its own it can't
        // fail: also check the Game counts them as its players (via its Team's
        // Roster), which is where the Timer screen's Bench comes from.
        #expect(gameManager.participantCount(in: game) == TeamManager.samplePlayers.count)
        #expect(added.allSatisfy { gameManager.status(playerId: $0.id, in: game) == .benched })
    }

    @Test func removeAllPlayersEmptiesOnlyThatTeamsRoster() throws {
        let context = try makeContext()
        let manager = TeamManager(context: context)
        let team = manager.createTeam(name: "Warriors", sport: "Soccer")
        let otherTeam = manager.createTeam(name: "Hoops", sport: "Basketball")
        let shared = Player(name: "Sam Shared")
        let otherOnly = Player(name: "Olive Other")
        context.insert(shared)
        context.insert(otherOnly)
        try manager.addToRoster(player: shared, team: team)
        try manager.addToRoster(player: shared, team: otherTeam)
        try manager.addToRoster(player: otherOnly, team: otherTeam)
        try manager.addSamplePlayers(to: team)

        try manager.removeAllPlayers(from: team)
        try context.save()

        #expect(manager.rosterPlayers(for: team).isEmpty)
        #expect(manager.rosterPlayers(for: otherTeam).map(\.name) == ["Olive Other", "Sam Shared"])
        let remainingPlayers = try context.fetch(FetchDescriptor<Player>())
        #expect(Set(remainingPlayers.map(\.name)) == ["Olive Other", "Sam Shared"])
    }
}
