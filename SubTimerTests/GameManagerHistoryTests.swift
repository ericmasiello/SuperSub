//
//  GameManagerHistoryTests.swift
//  SubTimerTests
//
//  `GameManager.completedGames` and `historySummary`: what Session History
//  lists and the values each card shows (#103).
//

import Foundation
@testable import SubTimer
import SwiftData
import Testing

struct GameManagerHistoryTests {
    private func makeContext() throws -> ModelContext {
        let schema = Schema([Player.self, Team.self, RosterMembership.self, Game.self, Stint.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return ModelContext(try ModelContainer(for: schema, configurations: [configuration]))
    }

    private func insertTeam(_ name: String, in context: ModelContext) -> Team {
        let team = Team(name: name, sport: "Soccer", preferredPlayTimeSeconds: 180, activePlayersCount: 4)
        context.insert(team)
        return team
    }

    private func insertGame(
        team: Team, startedHoursAgo hours: Double, ended: Bool, in context: ModelContext
    ) -> Game {
        let start = Date().addingTimeInterval(-hours * 3_600)
        let game = Game(startDate: start, endDate: ended ? start.addingTimeInterval(1_800) : nil, team: team)
        context.insert(game)
        return game
    }

    @Test func listsOnlyTheTeamsFinishedGamesNewestFirst() throws {
        let context = try makeContext()
        let team = insertTeam("Warriors", in: context)
        let otherTeam = insertTeam("Comets", in: context)
        let older = insertGame(team: team, startedHoursAgo: 48, ended: true, in: context)
        let newer = insertGame(team: team, startedHoursAgo: 2, ended: true, in: context)
        let open = insertGame(team: team, startedHoursAgo: 1, ended: false, in: context)
        let otherTeams = insertGame(team: otherTeam, startedHoursAgo: 3, ended: true, in: context)

        let listed = GameManager(context: context)
            .completedGames([older, open, otherTeams, newer], for: team)

        #expect(listed.map(\.id) == [newer.id, older.id])
    }

    @Test func summaryCarriesTheGamesOwnValues() throws {
        let context = try makeContext()
        let team = insertTeam("Warriors", in: context)
        let game = insertGame(team: team, startedHoursAgo: 2, ended: true, in: context)
        game.duration = 2_700
        game.substitutionCount = 12

        let summary = GameManager(context: context).historySummary(for: game)

        #expect(summary.id == game.id)
        #expect(summary.startDate == game.startDate)
        #expect(summary.duration == 2_700)
        #expect(summary.substitutionCount == 12)
    }

    @Test func playerCountIsEveryoneInTheRotationIncludingAdHocPlayers() throws {
        let context = try makeContext()
        let team = insertTeam("Warriors", in: context)
        let teamManager = TeamManager(context: context)
        let roster = (0 ..< 3).map { Player(name: "Player \($0)") }
        for player in roster {
            context.insert(player)
            try teamManager.addToRoster(player: player, team: team)
        }
        let gameManager = GameManager(context: context)
        let game = gameManager.createGame(for: team, bench: roster)
        try gameManager.transition(playerId: roster[0].id, to: .active, in: game)
        try gameManager.transition(playerId: roster[1].id, to: .temporarilyOut, in: game)
        let guest = Player(name: "Guest")
        context.insert(guest)
        try gameManager.addAdHocPlayer(guest, to: game)

        #expect(gameManager.historySummary(for: game).playerCount == 4)
    }
}
