//
//  TeamManager.swift
//  SubTimer
//
//  Created by SubTimer on 8/7/26.
//

import Foundation
import SwiftData

/// Errors raised by `TeamManager` when a requested mutation can't be performed safely.
enum TeamManagerError: Error, Equatable {
    /// `addToRoster` would create a second `RosterMembership` for the same
    /// (Player, Team) pair — CloudKit can't enforce this uniqueness at the schema
    /// level, so `TeamManager` enforces it at the app layer instead.
    case duplicateRosterMembership
    /// `removeFromRoster` found no `RosterMembership` for the given (Player, Team).
    case rosterMembershipNotFound
}

/// Sole creator/deleter of `RosterMembership`, enforcing (Player, Team) uniqueness;
/// also owns creating `Team`s and updating their name, sport and defaults. Plain
/// (non-`@Model`) class operating on an injected `ModelContext` (see #58).
final class TeamManager {
    /// Name and sport of the Team auto-created when none exists yet.
    static let fallbackTeamName = "My Team"
    static let fallbackTeamSport = "Soccer"

    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    /// Creates a new `Team` with the standard `Team` defaults for Preferred Play
    /// Time and Active Players Count. Its Roster and Games start empty.
    @discardableResult
    func createTeam(name: String, sport: String) -> Team {
        let team = Team(name: name, sport: sport)
        context.insert(team)
        return team
    }

    /// Renames `team` and/or changes its sport. Leaves its Roster, defaults and
    /// Games untouched.
    func updateTeam(_ team: Team, name: String, sport: String) {
        team.name = name
        team.sport = sport
    }

    /// Returns the first `Team` by name, creating the fallback "My Team" if none
    /// exists. Fetches through the context (pending inserts included), so two
    /// views resolving the Team in the same render pass don't each create one.
    func firstTeamOrCreate() -> Team {
        let teams = (try? context.fetch(FetchDescriptor<Team>())) ?? []
        if let first = CurrentTeamResolver.sortedByName(teams).first {
            return first
        }
        return createTeam(name: Self.fallbackTeamName, sport: Self.fallbackTeamSport)
    }

    /// Every `Player` on `team`'s roster, resolved via `RosterMembership` and
    /// sorted alphabetically by name — a roster has no inherent order (see #55).
    func rosterPlayers(for team: Team) -> [Player] {
        (team.rosterMemberships ?? [])
            .compactMap { $0.player }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Creates a `RosterMembership` linking `player` to `team`, throwing
    /// `.duplicateRosterMembership` if one already exists for that pair.
    @discardableResult
    func addToRoster(player: Player, team: Team) throws -> RosterMembership {
        guard try existingMembership(player: player, team: team) == nil else {
            throw TeamManagerError.duplicateRosterMembership
        }
        let membership = RosterMembership(player: player, team: team)
        context.insert(membership)
        return membership
    }

    /// Players on at least one other Team's Roster but not on `team`'s, sorted
    /// by name: the existing Players a coach can add to `team`'s Roster. Players
    /// with no `RosterMembership` at all (Ad-hoc Players) are never offered.
    func playersOnOtherRosters(excluding team: Team) throws -> [Player] {
        let memberships = try context.fetch(FetchDescriptor<RosterMembership>())
        let onTeam = Set(memberships.filter { $0.team?.id == team.id }.compactMap { $0.player?.id })
        var candidates: [UUID: Player] = [:]
        for membership in memberships where membership.team?.id != team.id {
            guard let player = membership.player, !onTeam.contains(player.id) else { continue }
            candidates[player.id] = player
        }
        return candidates.values
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Deletes the `RosterMembership` linking `player` to `team`, throwing
    /// `.rosterMembershipNotFound` if none exists. The `Player` itself is deleted
    /// only when that was their last Roster; otherwise they stay on every other
    /// Team's Roster.
    func removeFromRoster(player: Player, team: Team) throws {
        guard let membership = try existingMembership(player: player, team: team) else {
            throw TeamManagerError.rosterMembershipNotFound
        }
        let playerId = player.id
        let membershipId = membership.id
        let otherMemberships = try context.fetch(
            FetchDescriptor<RosterMembership>(
                predicate: #Predicate { $0.player?.id == playerId && $0.id != membershipId }
            )
        )
        context.delete(membership)
        if otherMemberships.isEmpty {
            context.delete(player)
        }
    }

    /// Updates `membership`'s Preferred Position. Surrounding whitespace is
    /// trimmed, and an empty or whitespace-only value clears it to `nil`.
    func updatePreferredPosition(_ membership: RosterMembership, position: String?) {
        let trimmed = position?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        membership.position = trimmed.isEmpty ? nil : trimmed
    }

    /// The `RosterMembership` linking `player` to `team`, or `nil` when
    /// `player` isn't on `team`'s Roster.
    func membership(player: Player, team: Team) -> RosterMembership? {
        try? existingMembership(player: player, team: team)
    }

    /// Updates `team`'s default Preferred Play Time and Active Players Count,
    /// which apply to Games created from now on. Never touches any `Game`: an
    /// open Game keeps its own copy, changed only through
    /// `GameManager.updateSettings` (#94).
    func updateDefaults(team: Team, preferredPlayTimeSeconds: Int, activePlayersCount: Int) {
        team.preferredPlayTimeSeconds = preferredPlayTimeSeconds
        team.activePlayersCount = activePlayersCount
    }

    private func existingMembership(player: Player, team: Team) throws -> RosterMembership? {
        let playerId = player.id
        let teamId = team.id
        let descriptor = FetchDescriptor<RosterMembership>(
            predicate: #Predicate { $0.player?.id == playerId && $0.team?.id == teamId }
        )
        return try context.fetch(descriptor).first
    }
}
