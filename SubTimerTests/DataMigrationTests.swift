//
//  DataMigrationTests.swift
//  SubTimerTests
//
//  Created by SubTimer on 8/17/26.
//

import Foundation
@testable import SubTimer
import SwiftData
import Testing

/// Exercises `SubTimerMigrationPlan` end-to-end: a fixture pre-#57 store is
/// seeded under `SchemaV1` alone (no migration plan involved yet, matching
/// what a real pre-#57 install would have on disk), then reopened through the
/// full plan the way `SubTimerApp` does on every launch. Also covers
/// `SubTimerApp.openModelContainer`'s recovery from stores the plan alone can't open.
/// These tests open stores through the nested `SchemaV1`/`SchemaV2` model
/// classes, which share entity names with the live models. SwiftData crashes
/// (`NSUnknownKeyException` on `Player.rosterMemberships`) when a `SchemaV1`
/// save overlaps a live-model save anywhere in the process, so `.serialized`
/// here is not enough on its own: it only orders this suite's tests. The
/// SubTimerTests target also runs non-parallel in both test plans; see ADR-0012.
@Suite(.serialized)
struct DataMigrationTests {
    private func makeStoreURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("DataMigrationTests-\(UUID().uuidString)")
            .appendingPathExtension("sqlite")
    }

    private func removeStore(at url: URL) {
        try? FileManager.default.removeItem(at: url)
        try? FileManager.default.removeItem(
            at: url.deletingPathExtension().appendingPathExtension("sqlite-shm")
        )
        try? FileManager.default.removeItem(
            at: url.deletingPathExtension().appendingPathExtension("sqlite-wal")
        )
    }

    private func seedLegacyStore(at url: URL) throws {
        let schema = Schema(versionedSchema: SchemaV1.self)
        let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = ModelContext(container)

        // Explicitly SchemaV1.Player, not the real (post-#57) `Player`: an
        // unqualified `Player(...)` here would resolve to the top-level class,
        // which carries relationships this schema's compiled model doesn't
        // declare — defeating the point of seeding a genuine pre-#57 store.
        context.insert(SchemaV1.Player(name: "Alice"))
        context.insert(SchemaV1.Player(name: "Bob"))
        context.insert(SchemaV1.AppConfiguration(preferredPlayTimeSeconds: 240, activePlayersCount: 6))
        context.insert(SchemaV1.Session(
            startDate: Date(timeIntervalSince1970: 1_000),
            endDate: Date(timeIntervalSince1970: 1_900),
            duration: 900,
            substitutionCount: 3,
            preferredPlayTimeSeconds: 240,
            activePlayersCount: 6
        ))

        try context.save()
    }

    private func openMigratedStore(at url: URL) throws -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV4.self)
        let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        return try ModelContainer(
            for: schema,
            migrationPlan: SubTimerMigrationPlan.self,
            configurations: [configuration]
        )
    }

    @Test func migratesLegacyPlayersSessionsAndConfigurationIntoNewModel() throws {
        let url = makeStoreURL()
        defer { removeStore(at: url) }
        try seedLegacyStore(at: url)

        let container = try openMigratedStore(at: url)
        let context = ModelContext(container)

        let teams = try context.fetch(FetchDescriptor<Team>())
        #expect(teams.count == 1)
        let team = try #require(teams.first)
        #expect(team.preferredPlayTimeSeconds == 240)
        #expect(team.activePlayersCount == 6)

        let memberships = try context.fetch(FetchDescriptor<RosterMembership>())
        #expect(memberships.count == 2)
        #expect(memberships.allSatisfy { $0.team?.id == team.id })
        #expect(memberships.allSatisfy { $0.position == nil })
        #expect(Set(memberships.compactMap { $0.player?.name }) == ["Alice", "Bob"])

        let games = try context.fetch(FetchDescriptor<Game>())
        #expect(games.count == 1)
        let game = try #require(games.first)
        #expect(game.team?.id == team.id)
        #expect(game.startDate == Date(timeIntervalSince1970: 1_000))
        #expect(game.endDate == Date(timeIntervalSince1970: 1_900))
        #expect(game.duration == 900)
        #expect(game.substitutionCount == 3)
    }

    @Test func reopeningMigratedStoreDoesNotDuplicateRows() throws {
        let url = makeStoreURL()
        defer { removeStore(at: url) }
        try seedLegacyStore(at: url)

        _ = try openMigratedStore(at: url)
        let context = ModelContext(try openMigratedStore(at: url))

        #expect(try context.fetch(FetchDescriptor<Team>()).count == 1)
        #expect(try context.fetch(FetchDescriptor<RosterMembership>()).count == 2)
        #expect(try context.fetch(FetchDescriptor<Game>()).count == 1)
    }

    @Test func seedsTeamDefaultsWhenNoAppConfigurationExists() throws {
        let url = makeStoreURL()
        defer { removeStore(at: url) }

        let schema = Schema(versionedSchema: SchemaV1.self)
        let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        let legacyContainer = try ModelContainer(for: schema, configurations: [configuration])
        try ModelContext(legacyContainer).save()

        let context = ModelContext(try openMigratedStore(at: url))
        let team = try #require(try context.fetch(FetchDescriptor<Team>()).first)

        #expect(team.preferredPlayTimeSeconds == Team.defaultPreferredPlayTimeSeconds)
        #expect(team.activePlayersCount == Team.defaultActivePlayersCount)
    }

    // MARK: - SchemaV3 → SchemaV4 (Running Time, #137)

    /// Seeds a store at `SchemaV3`: an open Game with one closed and one
    /// open Stint, from before Running Time.
    private func seedSchemaV3Store(at url: URL) throws {
        let schema = Schema(versionedSchema: SchemaV3.self)
        let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = ModelContext(container)

        let player = SchemaV3.Player(name: "Alice")
        let game = SchemaV3.Game(duration: 450, substitutionCount: 2, activeOrder: [player.id])
        context.insert(player)
        context.insert(game)
        context.insert(SchemaV3.Stint(
            startDate: Date(timeIntervalSince1970: 1_000), endDate: Date(timeIntervalSince1970: 1_120),
            position: "Keeper", player: player, game: game
        ))
        context.insert(SchemaV3.Stint(startDate: Date(timeIntervalSince1970: 2_000), player: player, game: game))

        try context.save()
    }

    @Test func schemaV3StoreGainsRunningTimeAndKeepsItsStints() throws {
        let url = makeStoreURL()
        defer { removeStore(at: url) }
        try seedSchemaV3Store(at: url)

        let context = ModelContext(try openMigratedStore(at: url))

        let game = try #require(try context.fetch(FetchDescriptor<Game>()).first)
        #expect(game.duration == 450)
        #expect(game.substitutionCount == 2)
        #expect(game.runningTimeAccumulated == 0)
        #expect(game.runningSince == nil)
        #expect(game.primaryTimerStart == 0)

        let stints = try context.fetch(FetchDescriptor<Stint>())
        #expect(stints.count == 2)
        #expect(stints.allSatisfy { $0.startRunningTime == nil && $0.endRunningTime == nil })
        let closed = try #require(stints.first { $0.endDate != nil })
        #expect(closed.position == "Keeper")
        // Stints from before Running Time are still measured by their dates.
        #expect(GameManager(context: context).duration(of: closed, in: game) == 120)
    }

    // MARK: - SubTimerApp.openModelContainer recovery

    /// Seeds a store the way #57 shipped it: all eight models in one flat,
    /// unversioned `Schema([...])`, so no version identifier is stamped.
    private func seedUnversionedFlatStore(at url: URL) throws {
        let schema = Schema(SchemaV2.models)
        let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = ModelContext(container)

        context.insert(SchemaV2.Player(name: "Alice"))
        context.insert(SchemaV2.Player(name: "Bob"))
        context.insert(SchemaV2.AppConfiguration(preferredPlayTimeSeconds: 240, activePlayersCount: 6))
        context.insert(SchemaV2.Session(
            startDate: Date(timeIntervalSince1970: 1_000),
            endDate: Date(timeIntervalSince1970: 1_900),
            duration: 900,
            substitutionCount: 3,
            preferredPlayTimeSeconds: 240,
            activePlayersCount: 6
        ))

        try context.save()
    }

    private func openViaApp(at url: URL) -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV4.self)
        let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        return SubTimerApp.openModelContainer(schema: schema, modelConfiguration: configuration)
    }

    @Test func unversionedFlatStoreIsMigratedWithoutDataLoss() throws {
        let url = makeStoreURL()
        defer { removeStore(at: url) }
        try seedUnversionedFlatStore(at: url)

        let context = ModelContext(openViaApp(at: url))

        let players = try context.fetch(FetchDescriptor<Player>())
        #expect(Set(players.map(\.name)) == ["Alice", "Bob"])

        let team = try #require(try context.fetch(FetchDescriptor<Team>()).first)
        #expect(try context.fetch(FetchDescriptor<Team>()).count == 1)
        #expect(team.preferredPlayTimeSeconds == 240)
        #expect(team.activePlayersCount == 6)

        let memberships = try context.fetch(FetchDescriptor<RosterMembership>())
        #expect(memberships.count == 2)
        #expect(memberships.allSatisfy { $0.team?.id == team.id })

        let game = try #require(try context.fetch(FetchDescriptor<Game>()).first)
        #expect(try context.fetch(FetchDescriptor<Game>()).count == 1)
        #expect(game.team?.id == team.id)
        #expect(game.startDate == Date(timeIntervalSince1970: 1_000))
        #expect(game.endDate == Date(timeIntervalSince1970: 1_900))
        #expect(game.duration == 900)
        #expect(game.substitutionCount == 3)
    }

    @Test func corruptStoreFallsBackToDeleteAndRecreate() throws {
        let url = makeStoreURL()
        defer { removeStore(at: url) }
        try Data("not a sqlite database".utf8).write(to: url)

        let context = ModelContext(openViaApp(at: url))

        #expect(try context.fetch(FetchDescriptor<Player>()).isEmpty)
        #expect(try context.fetch(FetchDescriptor<Team>()).isEmpty)
    }
}
