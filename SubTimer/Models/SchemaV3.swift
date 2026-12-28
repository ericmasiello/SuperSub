//
//  SchemaV3.swift
//  SubTimer
//
//  The schema shape from #62 until Running Time (#137), frozen as nested
//  types so the live models can move on to SchemaV4.
//

import Foundation
import SwiftData

/// The live schema shape from #62, dropping the legacy `AppConfiguration`,
/// `Session` and `OrderManager` models and `Player`'s rotation fields. Frozen
/// here as its own nested types, as `SchemaV2` is, because `SchemaV4` added
/// Running Time to the live `Game` and `Stint`.
enum SchemaV3: VersionedSchema {
    static var versionIdentifier = Schema.Version(3, 0, 0)

    static var models: [any PersistentModel.Type] {
        [
            Player.self,
            Team.self,
            RosterMembership.self,
            Game.self,
            Stint.self
        ]
    }

    @Model
    final class Player {
        var id = UUID()
        var name: String = ""
        var createdDate = Date()

        @Relationship(deleteRule: .nullify, inverse: \SchemaV3.RosterMembership.player)
        var rosterMemberships: [SchemaV3.RosterMembership]?

        @Relationship(deleteRule: .nullify, inverse: \SchemaV3.Stint.player)
        var stints: [SchemaV3.Stint]?

        init(id: UUID = UUID(), name: String, createdDate: Date = Date()) {
            self.id = id
            self.name = name
            self.createdDate = createdDate
        }
    }

    @Model
    final class Team {
        var id = UUID()
        var name: String = ""
        var sport: String = ""
        var preferredPlayTimeSeconds = 180
        var activePlayersCount = 4

        @Relationship(deleteRule: .nullify, inverse: \SchemaV3.RosterMembership.team)
        var rosterMemberships: [SchemaV3.RosterMembership]?

        @Relationship(deleteRule: .nullify, inverse: \SchemaV3.Game.team)
        var games: [SchemaV3.Game]?

        init(
            id: UUID = UUID(),
            name: String,
            sport: String,
            preferredPlayTimeSeconds: Int = 180,
            activePlayersCount: Int = 4
        ) {
            self.id = id
            self.name = name
            self.sport = sport
            self.preferredPlayTimeSeconds = preferredPlayTimeSeconds
            self.activePlayersCount = activePlayersCount
        }
    }

    @Model
    final class RosterMembership {
        var id = UUID()
        var position: String?

        @Relationship(deleteRule: .nullify)
        var player: SchemaV3.Player?

        @Relationship(deleteRule: .nullify)
        var team: SchemaV3.Team?

        init(
            id: UUID = UUID(),
            position: String? = nil,
            player: SchemaV3.Player? = nil,
            team: SchemaV3.Team? = nil
        ) {
            self.id = id
            self.position = position
            self.player = player
            self.team = team
        }
    }

    @Model
    final class Game {
        var id = UUID()
        var startDate = Date()
        var endDate: Date?
        var duration: TimeInterval = 0
        var substitutionCount = 0
        var preferredPlayTimeSeconds = 180
        var activePlayersCount = 4
        var activeOrder: [UUID] = []
        var benchOrder: [UUID] = []
        var temporarilyOut: Set<UUID> = []

        @Relationship(deleteRule: .nullify)
        var team: SchemaV3.Team?

        @Relationship(deleteRule: .nullify, inverse: \SchemaV3.Stint.game)
        var stints: [SchemaV3.Stint]?

        init(
            id: UUID = UUID(),
            startDate: Date = Date(),
            endDate: Date? = nil,
            duration: TimeInterval = 0,
            substitutionCount: Int = 0,
            activeOrder: [UUID] = [],
            team: SchemaV3.Team? = nil
        ) {
            self.id = id
            self.startDate = startDate
            self.endDate = endDate
            self.duration = duration
            self.substitutionCount = substitutionCount
            self.activeOrder = activeOrder
            self.team = team
        }
    }

    @Model
    final class Stint {
        var id = UUID()
        var startDate = Date()
        var endDate: Date?
        var position: String?

        @Relationship(deleteRule: .nullify)
        var player: SchemaV3.Player?

        @Relationship(deleteRule: .nullify)
        var game: SchemaV3.Game?

        init(
            id: UUID = UUID(),
            startDate: Date = Date(),
            endDate: Date? = nil,
            position: String? = nil,
            player: SchemaV3.Player? = nil,
            game: SchemaV3.Game? = nil
        ) {
            self.id = id
            self.startDate = startDate
            self.endDate = endDate
            self.position = position
            self.player = player
            self.game = game
        }
    }
}
