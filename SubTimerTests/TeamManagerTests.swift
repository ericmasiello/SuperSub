//
//  TeamManagerTests.swift
//  SubTimerTests
//
//  Created by SubTimer on 8/7/26.
//

import Foundation
@testable import SubTimer
import SwiftData
import Testing

struct TeamManagerTests {
    private func makeContext() throws -> ModelContext {
        let schema = Schema([Player.self, Team.self, RosterMembership.self, Game.self, Stint.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        return ModelContext(container)
    }

    @Test func addToRosterCreatesMembership() throws {
        let context = try makeContext()
        let player = Player(name: "Alex")
        let team = Team(name: "Warriors", sport: "Soccer")
        context.insert(player)
        context.insert(team)
        let manager = TeamManager(context: context)

        let membership = try manager.addToRoster(player: player, team: team)

        #expect(membership.player === player)
        #expect(membership.team === team)
    }

    @Test func addToRosterRejectsDuplicateForSamePlayerAndTeam() throws {
        let context = try makeContext()
        let player = Player(name: "Alex")
        let team = Team(name: "Warriors", sport: "Soccer")
        context.insert(player)
        context.insert(team)
        let manager = TeamManager(context: context)

        try manager.addToRoster(player: player, team: team)

        #expect(throws: TeamManagerError.duplicateRosterMembership) {
            try manager.addToRoster(player: player, team: team)
        }
    }

    @Test func addToRosterAllowsSamePlayerOnDifferentTeams() throws {
        let context = try makeContext()
        let player = Player(name: "Alex")
        let teamA = Team(name: "Warriors", sport: "Soccer")
        let teamB = Team(name: "Sharks", sport: "Basketball")
        context.insert(player)
        context.insert(teamA)
        context.insert(teamB)
        let manager = TeamManager(context: context)

        try manager.addToRoster(player: player, team: teamA)
        try manager.addToRoster(player: player, team: teamB)
    }

    @Test func removeFromRosterDeletesMembership() throws {
        let context = try makeContext()
        let player = Player(name: "Alex")
        let team = Team(name: "Warriors", sport: "Soccer")
        context.insert(player)
        context.insert(team)
        let manager = TeamManager(context: context)
        try manager.addToRoster(player: player, team: team)

        try manager.removeFromRoster(player: player, team: team)

        let remaining = try context.fetch(FetchDescriptor<RosterMembership>())
        #expect(remaining.isEmpty)
    }

    @Test func removeFromRosterThrowsWhenNoMembershipExists() throws {
        let context = try makeContext()
        let player = Player(name: "Alex")
        let team = Team(name: "Warriors", sport: "Soccer")
        context.insert(player)
        context.insert(team)
        let manager = TeamManager(context: context)

        #expect(throws: TeamManagerError.rosterMembershipNotFound) {
            try manager.removeFromRoster(player: player, team: team)
        }
    }

    @Test func updatePreferredPositionChangesMembershipPosition() throws {
        let context = try makeContext()
        let player = Player(name: "Alex")
        let team = Team(name: "Warriors", sport: "Soccer")
        context.insert(player)
        context.insert(team)
        let manager = TeamManager(context: context)
        let membership = try manager.addToRoster(player: player, team: team)

        manager.updatePreferredPosition(membership, position: "Forward")

        #expect(membership.position == "Forward")
    }

    @Test(arguments: ["", "   ", "\n\t "])
    func updatePreferredPositionStoresBlankAsNil(blank: String) throws {
        let context = try makeContext()
        let player = Player(name: "Alex")
        let team = Team(name: "Warriors", sport: "Soccer")
        context.insert(player)
        context.insert(team)
        let manager = TeamManager(context: context)
        let membership = try manager.addToRoster(player: player, team: team)
        manager.updatePreferredPosition(membership, position: "Forward")

        manager.updatePreferredPosition(membership, position: blank)

        #expect(membership.position == nil)
    }

    @Test func updatePreferredPositionTrimsWhitespace() throws {
        let context = try makeContext()
        let player = Player(name: "Alex")
        let team = Team(name: "Warriors", sport: "Soccer")
        context.insert(player)
        context.insert(team)
        let manager = TeamManager(context: context)
        let membership = try manager.addToRoster(player: player, team: team)

        manager.updatePreferredPosition(membership, position: "  Goalie \n")

        #expect(membership.position == "Goalie")
    }

    @Test func membershipReturnsNilWhenPlayerIsNotOnRoster() throws {
        let context = try makeContext()
        let player = Player(name: "Alex")
        let team = Team(name: "Warriors", sport: "Soccer")
        context.insert(player)
        context.insert(team)
        let manager = TeamManager(context: context)

        #expect(manager.membership(player: player, team: team) == nil)
    }

    @Test func preferredPositionRoundTripsPerTeamWithoutAffectingOtherTeams() throws {
        let context = try makeContext()
        let player = Player(name: "Alex")
        let soccer = Team(name: "Warriors", sport: "Soccer")
        let basketball = Team(name: "Sharks", sport: "Basketball")
        context.insert(player)
        context.insert(soccer)
        context.insert(basketball)
        let manager = TeamManager(context: context)
        try manager.addToRoster(player: player, team: soccer)
        try manager.addToRoster(player: player, team: basketball)
        let basketballMembership = try #require(manager.membership(player: player, team: basketball))
        manager.updatePreferredPosition(basketballMembership, position: "Point Guard")

        let soccerMembership = try #require(manager.membership(player: player, team: soccer))
        manager.updatePreferredPosition(soccerMembership, position: "Goalie")
        try context.save()

        #expect(manager.membership(player: player, team: soccer)?.position == "Goalie")
        #expect(manager.membership(player: player, team: basketball)?.position == "Point Guard")

        manager.updatePreferredPosition(soccerMembership, position: nil)
        try context.save()

        #expect(manager.membership(player: player, team: soccer)?.position == nil)
        #expect(manager.membership(player: player, team: basketball)?.position == "Point Guard")
    }

    @Test func rosterPlayersReturnsSortedAlphabetically() throws {
        let context = try makeContext()
        let playerA = Player(name: "Charlie")
        let playerB = Player(name: "Alice")
        let playerC = Player(name: "Bob")
        let team = Team(name: "Warriors", sport: "Soccer")
        context.insert(playerA)
        context.insert(playerB)
        context.insert(playerC)
        context.insert(team)
        let manager = TeamManager(context: context)
        try manager.addToRoster(player: playerA, team: team)
        try manager.addToRoster(player: playerB, team: team)
        try manager.addToRoster(player: playerC, team: team)

        let sorted = manager.rosterPlayers(for: team)

        #expect(sorted.count == 3)
        #expect(sorted[0].name == "Alice")
        #expect(sorted[1].name == "Bob")
        #expect(sorted[2].name == "Charlie")
    }

    @Test func updateDefaultsChangesTeamPreferredPlayTimeAndActivePlayersCount() throws {
        let context = try makeContext()
        let team = Team(name: "Warriors", sport: "Soccer")
        context.insert(team)
        let manager = TeamManager(context: context)

        manager.updateDefaults(team: team, preferredPlayTimeSeconds: 240, activePlayersCount: 5)

        #expect(team.preferredPlayTimeSeconds == 240)
        #expect(team.activePlayersCount == 5)
    }

    // Settings edits only the Team's defaults for new Games; the open Game
    // keeps its own values, overridden from the Timer instead (#94).
    @Test func updateDefaultsLeavesTheOpenGameUntouched() throws {
        let context = try makeContext()
        let team = Team(name: "Warriors", sport: "Soccer")
        context.insert(team)
        let openGame = Game(preferredPlayTimeSeconds: 180, activePlayersCount: 4, team: team)
        context.insert(openGame)
        let manager = TeamManager(context: context)

        manager.updateDefaults(team: team, preferredPlayTimeSeconds: 240, activePlayersCount: 5)

        #expect(openGame.preferredPlayTimeSeconds == 180)
        #expect(openGame.activePlayersCount == 4)
    }
}

// MARK: - Shared Roster (#89)

extension TeamManagerTests {
    @Test func addExistingPlayerToSecondTeamPutsThemOnBothRosters() throws {
        let context = try makeContext()
        let player = Player(name: "Alex")
        let teamA = Team(name: "Warriors", sport: "Soccer")
        let teamB = Team(name: "Sharks", sport: "Basketball")
        context.insert(player)
        context.insert(teamA)
        context.insert(teamB)
        let manager = TeamManager(context: context)
        try manager.addToRoster(player: player, team: teamA)

        try manager.addToRoster(player: player, team: teamB)

        #expect(manager.rosterPlayers(for: teamA).map(\.id) == [player.id])
        #expect(manager.rosterPlayers(for: teamB).map(\.id) == [player.id])
        #expect(try context.fetch(FetchDescriptor<Player>()).count == 1)
    }

    @Test func playersOnOtherRostersOffersOnlyPlayersFromOtherTeamsNotAlreadyOnThisOne() throws {
        let context = try makeContext()
        let teamA = Team(name: "Warriors", sport: "Soccer")
        let teamB = Team(name: "Sharks", sport: "Basketball")
        let teamC = Team(name: "Comets", sport: "Hockey")
        let onlyOnA = Player(name: "Zoe")
        let onAAndC = Player(name: "Alex")
        let alreadyOnB = Player(name: "Blake")
        let adHoc = Player(name: "Casey")
        for model in [teamA, teamB, teamC] { context.insert(model) }
        for model in [onlyOnA, onAAndC, alreadyOnB, adHoc] { context.insert(model) }
        let manager = TeamManager(context: context)
        try manager.addToRoster(player: onlyOnA, team: teamA)
        try manager.addToRoster(player: onAAndC, team: teamA)
        try manager.addToRoster(player: onAAndC, team: teamC)
        try manager.addToRoster(player: alreadyOnB, team: teamA)
        try manager.addToRoster(player: alreadyOnB, team: teamB)

        let candidates = try manager.playersOnOtherRosters(excluding: teamB)

        #expect(candidates.map(\.name) == ["Alex", "Zoe"])
    }

    @Test func removeFromOneOfTwoRostersKeepsPlayerOnTheOther() throws {
        let context = try makeContext()
        let player = Player(name: "Alex")
        let teamA = Team(name: "Warriors", sport: "Soccer")
        let teamB = Team(name: "Sharks", sport: "Basketball")
        context.insert(player)
        context.insert(teamA)
        context.insert(teamB)
        let manager = TeamManager(context: context)
        try manager.addToRoster(player: player, team: teamA)
        try manager.addToRoster(player: player, team: teamB)

        try manager.removeFromRoster(player: player, team: teamB)
        try context.save()

        #expect(try context.fetch(FetchDescriptor<Player>()).map(\.id) == [player.id])
        #expect(manager.rosterPlayers(for: teamA).map(\.id) == [player.id])
        #expect(manager.rosterPlayers(for: teamB).isEmpty)
    }

    @Test func removeFromLastRosterDeletesPlayer() throws {
        let context = try makeContext()
        let player = Player(name: "Alex")
        let teamA = Team(name: "Warriors", sport: "Soccer")
        let teamB = Team(name: "Sharks", sport: "Basketball")
        context.insert(player)
        context.insert(teamA)
        context.insert(teamB)
        let manager = TeamManager(context: context)
        try manager.addToRoster(player: player, team: teamA)
        try manager.addToRoster(player: player, team: teamB)

        try manager.removeFromRoster(player: player, team: teamB)
        try manager.removeFromRoster(player: player, team: teamA)
        try context.save()

        #expect(try context.fetch(FetchDescriptor<Player>()).isEmpty)
        #expect(try context.fetch(FetchDescriptor<RosterMembership>()).isEmpty)
    }

    @Test func renamingPlayerChangesNameOnEveryRoster() throws {
        let context = try makeContext()
        let player = Player(name: "Alex")
        let teamA = Team(name: "Warriors", sport: "Soccer")
        let teamB = Team(name: "Sharks", sport: "Basketball")
        context.insert(player)
        context.insert(teamA)
        context.insert(teamB)
        let manager = TeamManager(context: context)
        try manager.addToRoster(player: player, team: teamA)
        try manager.addToRoster(player: player, team: teamB)

        manager.rosterPlayers(for: teamB)[0].name = "Alexandra"

        #expect(manager.rosterPlayers(for: teamA).map(\.name) == ["Alexandra"])
    }
}
