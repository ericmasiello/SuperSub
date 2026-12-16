//
//  CurrentTeam.swift
//  SubTimer
//
//  Created by SubTimer on 12/15/26.
//

import SwiftData
import SwiftUI

/// Decides which `Team` is the Current Team from the id stored on this device.
///
/// The selection lives in `UserDefaults` (via `@AppStorage`), not on any
/// `@Model`: which Team a coach is looking at is a per-device preference that a
/// future CloudKit-synced store must not share. See ADR 0011.
enum CurrentTeamResolver {
    /// `UserDefaults` key holding the Current Team's `Team.id` as a UUID string.
    static let storageKey = "currentTeamId"

    /// The Team whose id is `storedId`; if it doesn't resolve (first launch,
    /// Team gone, malformed value), the first Team by name; `nil` only when
    /// `teams` is empty.
    static func resolve(storedId: String, in teams: [Team]) -> Team? {
        if let id = UUID(uuidString: storedId), let match = teams.first(where: { $0.id == id }) {
            return match
        }
        return sortedByName(teams).first
    }

    /// `teams` in the order the app lists them: alphabetical by name.
    static func sortedByName(_ teams: [Team]) -> [Team] {
        teams.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

/// The Current Team, shared by every screen that shows Team-scoped data.
///
/// Declare it as `@CurrentTeam private var team: Team`. Reading `team` resolves
/// the stored selection through `CurrentTeamResolver`, auto-creating a Team
/// when none exists; `$team` exposes every Team and `select(_:)` to change
/// which one is current. Views re-render when the selection or the Teams change.
@propertyWrapper
struct CurrentTeam: DynamicProperty {
    @Environment(\.modelContext) private var modelContext
    @Query private var teams: [Team]
    @AppStorage(CurrentTeamResolver.storageKey) private var storedId = ""

    var wrappedValue: Team {
        CurrentTeamResolver.resolve(storedId: storedId, in: teams)
            ?? TeamManager(context: modelContext).firstTeamOrCreate()
    }

    var projectedValue: Self { self }

    /// Every Team, sorted by name.
    var allTeams: [Team] {
        CurrentTeamResolver.sortedByName(teams)
    }

    /// Makes `team` the Current Team on this device.
    func select(_ team: Team) {
        storedId = team.id.uuidString
    }
}
