//
//  GameManager+History.swift
//  SubTimer
//
//  What Session History lists, and the values each of its cards shows (#103).
//

import Foundation

// MARK: - Session History

extension GameManager {
    /// `team`'s finished Games from `games`, newest first: what Session
    /// History lists. The open Game (no `endDate` yet) is left out, since a
    /// Game exists to hold rotation state before its timer ever starts.
    func completedGames(_ games: [Game], for team: Team) -> [Game] {
        games
            .filter { $0.team?.id == team.id && $0.endDate != nil }
            .sorted { $0.startDate > $1.startDate }
    }

    /// The values `game`'s Session History card shows. Its player count is
    /// everyone in its rotation when it ended, Ad-hoc Players included.
    func historySummary(for game: Game) -> GameHistorySummary {
        GameHistorySummary(
            id: game.id,
            startDate: game.startDate,
            duration: game.duration,
            substitutionCount: game.substitutionCount,
            playerCount: game.activeOrder.count + game.benchOrder.count + game.temporarilyOut.count
        )
    }
}
