//
//  SchemaMigrationPlan.swift
//  SubTimer
//
//  Created by SubTimer on 8/17/26.
//

// SchemaV2 duplicates Team/RosterMembership/Game/Stint's current shape as its
// own frozen, nested types (see the doc comment on `SchemaV2` below for why),
// which pushes this file past SwiftLint's default 400-line ceiling. Splitting
// the frozen snapshots into their own file is a candidate for a future pass,
// not this migration-correctness ticket.
// swiftlint:disable file_length

import Foundation
import SwiftData

/// Keeps solely for historical schema snapshots, not used by the live model.
/// `RotationBucket` in GameManager.swift is the live equivalent and is unaffected.
enum PlayerStatus: String, Codable {
    case active = "active"
    case benched = "benched"
    case temporarilyOut = "temporarilyOut"
}

/// Kept solely for historical schema snapshots of OrderManager.
enum LegacyPlayerOrderRole: String, Codable {
    case bench = "bench"
    case active = "active"
}

/// The schema shape prior to #57: `Player`, `AppConfiguration`, `Session`, and
/// `OrderManager` only.
enum SchemaV1: VersionedSchema {
    static var versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [Player.self, AppConfiguration.self, Session.self, OrderManager.self]
    }

    @Model
    final class Player {
        var id = UUID()
        var name: String = ""
        var createdDate = Date()
        var currentPlayDuration: TimeInterval = 0
        var totalPlayTime: TimeInterval = 0
        var status = PlayerStatus.benched
        var sortOrder = 0
        var activatedAtDate = Date()

        init(name: String) {
            self.name = name
        }
    }

    @Model
    final class AppConfiguration {
        var id = UUID()
        var preferredPlayTimeSeconds = 180
        var activePlayersCount = 4
        var lastModifiedDate = Date()

        init(
            id: UUID = UUID(),
            preferredPlayTimeSeconds: Int = 180,
            activePlayersCount: Int = 4,
            lastModifiedDate: Date = Date()
        ) {
            self.id = id
            self.preferredPlayTimeSeconds = preferredPlayTimeSeconds
            self.activePlayersCount = activePlayersCount
            self.lastModifiedDate = lastModifiedDate
        }
    }

    @Model
    final class Session {
        var id = UUID()
        var startDate = Date()
        var endDate: Date?
        var duration: TimeInterval = 0
        var substitutionCount = 0
        var preferredPlayTimeSeconds = 180
        var activePlayersCount = 4
        var playerNames: [String] = []

        init(
            id: UUID = UUID(),
            startDate: Date = Date(),
            endDate: Date? = nil,
            duration: TimeInterval = 0,
            substitutionCount: Int = 0,
            preferredPlayTimeSeconds: Int = 180,
            activePlayersCount: Int = 4,
            playerNames: [String] = []
        ) {
            self.id = id
            self.startDate = startDate
            self.endDate = endDate
            self.duration = duration
            self.substitutionCount = substitutionCount
            self.preferredPlayTimeSeconds = preferredPlayTimeSeconds
            self.activePlayersCount = activePlayersCount
            self.playerNames = playerNames
        }
    }

    @Model
    final class OrderManager {
        var id = UUID()
        var role = LegacyPlayerOrderRole.bench
        var playerOrder: [UUID] = []
        var createdDate = Date()
        var updatedDate = Date()

        init(
            role: LegacyPlayerOrderRole,
            id: UUID = UUID(),
            playerOrder: [UUID] = [],
            createdDate: Date = Date(),
            updatedDate: Date = Date()
        ) {
            self.id = id
            self.role = role
            self.playerOrder = playerOrder
            self.createdDate = createdDate
            self.updatedDate = updatedDate
        }
    }
}

/// The schema shape from #57 onward: everything in `SchemaV1` plus the
/// Team, RosterMembership, Game, and Stint models. Now fully self-contained.
enum SchemaV2: VersionedSchema {
    static var versionIdentifier = Schema.Version(2, 0, 0)

    static var models: [any PersistentModel.Type] {
        [
            Player.self,
            AppConfiguration.self,
            Session.self,
            OrderManager.self,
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
        var currentPlayDuration: TimeInterval = 0
        var totalPlayTime: TimeInterval = 0
        var status = PlayerStatus.benched
        var sortOrder = 0
        var activatedAtDate = Date()

        @Relationship(deleteRule: .nullify, inverse: \SchemaV2.RosterMembership.player)
        var rosterMemberships: [SchemaV2.RosterMembership]?

        @Relationship(deleteRule: .nullify, inverse: \SchemaV2.Stint.player)
        var stints: [SchemaV2.Stint]?

        init(
            id: UUID = UUID(),
            name: String,
            createdDate: Date = Date(),
            currentPlayDuration: TimeInterval = 0,
            totalPlayTime: TimeInterval = 0,
            status: PlayerStatus = .benched,
            sortOrder: Int = 0,
            activatedAtDate: Date = Date()
        ) {
            self.id = id
            self.name = name
            self.createdDate = createdDate
            self.currentPlayDuration = currentPlayDuration
            self.totalPlayTime = totalPlayTime
            self.status = status
            self.sortOrder = sortOrder
            self.activatedAtDate = activatedAtDate
        }
    }

    @Model
    final class AppConfiguration {
        var id = UUID()
        var preferredPlayTimeSeconds = 180
        var activePlayersCount = 4
        var lastModifiedDate = Date()

        init(
            id: UUID = UUID(),
            preferredPlayTimeSeconds: Int = 180,
            activePlayersCount: Int = 4,
            lastModifiedDate: Date = Date()
        ) {
            self.id = id
            self.preferredPlayTimeSeconds = preferredPlayTimeSeconds
            self.activePlayersCount = activePlayersCount
            self.lastModifiedDate = lastModifiedDate
        }
    }

    @Model
    final class Session {
        var id = UUID()
        var startDate = Date()
        var endDate: Date?
        var duration: TimeInterval = 0
        var substitutionCount = 0
        var preferredPlayTimeSeconds = 180
        var activePlayersCount = 4
        var playerNames: [String] = []

        init(
            id: UUID = UUID(),
            startDate: Date = Date(),
            endDate: Date? = nil,
            duration: TimeInterval = 0,
            substitutionCount: Int = 0,
            preferredPlayTimeSeconds: Int = 180,
            activePlayersCount: Int = 4,
            playerNames: [String] = []
        ) {
            self.id = id
            self.startDate = startDate
            self.endDate = endDate
            self.duration = duration
            self.substitutionCount = substitutionCount
            self.preferredPlayTimeSeconds = preferredPlayTimeSeconds
            self.activePlayersCount = activePlayersCount
            self.playerNames = playerNames
        }
    }

    @Model
    final class OrderManager {
        var id = UUID()
        var role = LegacyPlayerOrderRole.bench
        var playerOrder: [UUID] = []
        var createdDate = Date()
        var updatedDate = Date()

        init(
            role: LegacyPlayerOrderRole,
            id: UUID = UUID(),
            playerOrder: [UUID] = [],
            createdDate: Date = Date(),
            updatedDate: Date = Date()
        ) {
            self.id = id
            self.role = role
            self.playerOrder = playerOrder
            self.createdDate = createdDate
            self.updatedDate = updatedDate
        }
    }

    @Model
    final class Team {
        var id = UUID()
        var name: String = ""
        var sport: String = ""
        var preferredPlayTimeSeconds = 180
        var activePlayersCount = 4

        @Relationship(deleteRule: .nullify, inverse: \SchemaV2.RosterMembership.team)
        var rosterMemberships: [SchemaV2.RosterMembership]?

        @Relationship(deleteRule: .nullify, inverse: \SchemaV2.Game.team)
        var games: [SchemaV2.Game]?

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
        var player: SchemaV2.Player?

        @Relationship(deleteRule: .nullify)
        var team: SchemaV2.Team?

        init(
            id: UUID = UUID(),
            position: String? = nil,
            player: SchemaV2.Player? = nil,
            team: SchemaV2.Team? = nil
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
        var team: SchemaV2.Team?

        @Relationship(deleteRule: .nullify, inverse: \SchemaV2.Stint.game)
        var stints: [SchemaV2.Stint]?

        init(
            id: UUID = UUID(),
            startDate: Date = Date(),
            endDate: Date? = nil,
            duration: TimeInterval = 0,
            substitutionCount: Int = 0,
            preferredPlayTimeSeconds: Int = 180,
            activePlayersCount: Int = 4,
            activeOrder: [UUID] = [],
            benchOrder: [UUID] = [],
            temporarilyOut: Set<UUID> = [],
            team: SchemaV2.Team? = nil
        ) {
            self.id = id
            self.startDate = startDate
            self.endDate = endDate
            self.duration = duration
            self.substitutionCount = substitutionCount
            self.preferredPlayTimeSeconds = preferredPlayTimeSeconds
            self.activePlayersCount = activePlayersCount
            self.activeOrder = activeOrder
            self.benchOrder = benchOrder
            self.temporarilyOut = temporarilyOut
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
        var player: SchemaV2.Player?

        @Relationship(deleteRule: .nullify)
        var game: SchemaV2.Game?

        init(
            id: UUID = UUID(),
            startDate: Date = Date(),
            endDate: Date? = nil,
            position: String? = nil,
            player: SchemaV2.Player? = nil,
            game: SchemaV2.Game? = nil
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

/// The live schema shape: `SchemaV3` (frozen in SchemaV3.swift) plus Running
/// Time, `Game.runningTimeAccumulated`/`runningSince`/`primaryTimerStart` and
/// `Stint.startRunningTime`/`endRunningTime` (#137). Every new attribute has a
/// default, so V3 → V4 is lightweight; Stints from before it have no Running
/// Time and are measured by their dates.
enum SchemaV4: VersionedSchema {
    static var versionIdentifier = Schema.Version(4, 0, 0)

    static var models: [any PersistentModel.Type] {
        [
            Player.self,
            Team.self,
            RosterMembership.self,
            Game.self,
            Stint.self
        ]
    }
}

/// Drives the one-time transform of legacy `Player`/`Session`/`AppConfiguration`
/// rows into the `Team`/`RosterMembership`/`Game` shape added by #57, on
/// `ModelContainer` open. See docs/architecture/data-model.md for the full
/// sequence diagram.
enum SubTimerMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [SchemaV1.self, SchemaV2.self, SchemaV3.self, SchemaV4.self]
    }

    static var stages: [MigrationStage] {
        [migrateV1toV2, migrateV2toV3, migrateV3toV4]
    }

    static let migrateV1toV2 = MigrationStage.custom(
        fromVersion: SchemaV1.self,
        toVersion: SchemaV2.self,
        willMigrate: nil,
        didMigrate: { context in
            try migrateLegacyDataToTeamModel(in: context)
        }
    )

    static let migrateV2toV3 = MigrationStage.lightweight(
        fromVersion: SchemaV2.self,
        toVersion: SchemaV3.self
    )

    static let migrateV3toV4 = MigrationStage.lightweight(
        fromVersion: SchemaV3.self,
        toVersion: SchemaV4.self
    )
}

/// Auto-creates exactly one `Team` — seeded from the existing `AppConfiguration`
/// singleton, falling back to its static defaults when none exists — a
/// `RosterMembership` (no position) for every existing `Player` into that
/// `Team`, and a `Game` for every existing `Session`, carrying over
/// `startDate`/`endDate`/`duration`/`substitutionCount`/`preferredPlayTimeSeconds`/
/// `activePlayersCount`.
func migrateLegacyDataToTeamModel(in context: ModelContext) throws {
    guard try context.fetchCount(FetchDescriptor<SchemaV2.Team>()) == 0 else {
        return
    }

    let configuration = try context.fetch(FetchDescriptor<SchemaV2.AppConfiguration>()).first
    let team = SchemaV2.Team(
        name: "",
        sport: "",
        preferredPlayTimeSeconds: configuration?.preferredPlayTimeSeconds ?? 180,
        activePlayersCount: configuration?.activePlayersCount ?? 4
    )
    context.insert(team)

    let players = try context.fetch(FetchDescriptor<SchemaV2.Player>())
    for player in players {
        context.insert(SchemaV2.RosterMembership(player: player, team: team))
    }

    let sessions = try context.fetch(FetchDescriptor<SchemaV2.Session>())
    for session in sessions {
        context.insert(
            SchemaV2.Game(
                startDate: session.startDate,
                endDate: session.endDate,
                duration: session.duration,
                substitutionCount: session.substitutionCount,
                preferredPlayTimeSeconds: session.preferredPlayTimeSeconds,
                activePlayersCount: session.activePlayersCount,
                team: team
            )
        )
    }

    try context.save()
}
