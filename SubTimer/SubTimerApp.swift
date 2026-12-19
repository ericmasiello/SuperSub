//
//  SubTimerApp.swift
//  SubTimer
//
//  Created by Eric Masiello on 2/13/26.
//

import SwiftData
import SwiftUI

@main
struct SubTimerApp: App {
    var sharedModelContainer: ModelContainer = Self.makeModelContainer()
    /// Read once at launch, so Settings doesn't wait on StoreKit (#128).
    @State private var showsDeveloperTools = DeveloperBuild.isForcedOn(by: CommandLine.arguments)

    init() {
        // Sheet/transition animations make UI tests timing-dependent on slow
        // CI runners, so skip them (and speed the suite up) under UI testing.
        if CommandLine.arguments.contains("--uitesting") {
            UIView.setAnimationsEnabled(false)
            // The UI-test store is in-memory, but the Current Team selection
            // persists in UserDefaults; start every launch on the fixture Team.
            UserDefaults.standard.removeObject(forKey: CurrentTeamResolver.storageKey)
        }
    }

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environment(\.showsDeveloperTools, showsDeveloperTools)
                .task {
                    showsDeveloperTools = await DeveloperBuild.resolve()
                }
        }
        .modelContainer(sharedModelContainer)
    }

    // MARK: - Model Container Setup

    private static func makeModelContainer() -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV3.self)

        // Use in-memory storage for UI testing
        let isUITesting = CommandLine.arguments.contains("--uitesting")
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: isUITesting,
            cloudKitDatabase: .none
        )

        let container = openModelContainer(schema: schema, modelConfiguration: modelConfiguration)
        if isUITesting {
            setupTestData(in: container)
        }
        return container
    }

    /// Opens the store, escalating through progressively more destructive
    /// recovery steps: repair of stores that predate `VersionedSchema` (see
    /// `UnversionedStoreRepair`), then delete-and-recreate.
    static func openModelContainer(schema: Schema, modelConfiguration: ModelConfiguration) -> ModelContainer {
        let url = modelConfiguration.url
        if UnversionedStoreRepair.isUnversionedFlatStore(at: url) {
            UnversionedStoreRepair.migrateFlatStore(at: url)
        }

        do {
            return try ModelContainer(
                for: schema,
                migrationPlan: SubTimerMigrationPlan.self,
                configurations: [modelConfiguration]
            )
        } catch {
            print("ModelContainer creation failed: \(error)")
        }

        if UnversionedStoreRepair.stampVersion(at: url) {
            do {
                return try ModelContainer(
                    for: schema,
                    migrationPlan: SubTimerMigrationPlan.self,
                    configurations: [modelConfiguration]
                )
            } catch {
                print("ModelContainer creation failed after version stamp: \(error)")
            }
        }

        return recoverModelContainer(schema: schema, modelConfiguration: modelConfiguration)
    }

    /// Deletes the existing database files and retries container creation.
    /// Last resort when the store can't be opened or repaired.
    private static func recoverModelContainer(
        schema: Schema,
        modelConfiguration: ModelConfiguration
    ) -> ModelContainer {
        print("Attempting to delete old database and create new one...")

        // Delete the existing database files
        let url = modelConfiguration.url
        try? FileManager.default.removeItem(at: url)
        try? FileManager.default.removeItem(
            at: url.deletingPathExtension().appendingPathExtension("sqlite-shm")
        )
        try? FileManager.default.removeItem(
            at: url.deletingPathExtension().appendingPathExtension("sqlite-wal")
        )

        do {
            return try ModelContainer(
                for: schema,
                migrationPlan: SubTimerMigrationPlan.self,
                configurations: [modelConfiguration]
            )
        } catch {
            fatalError("Could not create ModelContainer even after cleanup: \(error)")
        }
    }

    // MARK: - Test Data Setup

    private static func setupTestData(in container: ModelContainer) {
        let context = ModelContext(container)

        let team = Team(name: "Dream Team", sport: "Soccer", preferredPlayTimeSeconds: 120, activePlayersCount: 5)
        context.insert(team)

        let players = seedRoster(in: context, team: team)
        try? context.save()
        let game = seedGame(in: context, team: team, players: players)
        try? context.save()
        seedStints(in: context, game: game, players: players)

        do {
            try context.save()
        } catch {
            print("Failed to save test data: \(error)")
        }
    }

    private static func seedRoster(in context: ModelContext, team: Team) -> [Player] {
        let players = [
            Player(name: "Alice Johnson"),
            Player(name: "Bob Smith"),
            Player(name: "Charlie Brown"),
            Player(name: "Diana Prince"),
            Player(name: "Eve Martinez")
        ]
        // Charlie (benched) has a Preferred Position so the UI tests can tap
        // it as a suggestion when putting him in (#92).
        let preferredPositions = ["Charlie Brown": "Defender"]
        for player in players {
            context.insert(player)
            context.insert(RosterMembership(position: preferredPositions[player.name], player: player, team: team))
        }
        return players
    }

    private static func seedGame(in context: ModelContext, team: Team, players: [Player]) -> Game {
        let game = Game(
            preferredPlayTimeSeconds: 120,
            activePlayersCount: 5,
            activeOrder: [players[0].id, players[1].id],
            benchOrder: [players[2].id, players[3].id],
            temporarilyOut: [players[4].id],
            team: team
        )
        context.insert(game)
        return game
    }

    /// Reproduces the old fixture's play durations per-`Stint`: each active
    /// player (`players[0]`/`players[1]`) gets a closed stint plus an open
    /// one (so their total matches the old `totalPlayTime` while their open
    /// segment matches the old `currentPlayDuration`); each benched/
    /// temporarily-out player gets one closed stint totaling their old
    /// `totalPlayTime`.
    private static func seedStints(in context: ModelContext, game: Game, players: [Player]) {
        // players[0] ("Alice"): closed 180s + open since 120s ago -> total 300s
        context.insert(Stint(
            startDate: Date().addingTimeInterval(-480), endDate: Date().addingTimeInterval(-300),
            player: players[0], game: game
        ))
        context.insert(Stint(startDate: Date().addingTimeInterval(-120), player: players[0], game: game))

        // players[1] ("Bob"): closed 160s + open since 90s ago -> total 250s
        context.insert(Stint(
            startDate: Date().addingTimeInterval(-340), endDate: Date().addingTimeInterval(-180),
            player: players[1], game: game
        ))
        context.insert(Stint(startDate: Date().addingTimeInterval(-90), player: players[1], game: game))

        // players[2] ("Charlie"): closed 180s
        context.insert(Stint(
            startDate: Date().addingTimeInterval(-500), endDate: Date().addingTimeInterval(-320),
            player: players[2], game: game
        ))

        // players[3] ("Diana"): closed 200s
        context.insert(Stint(
            startDate: Date().addingTimeInterval(-400), endDate: Date().addingTimeInterval(-200),
            player: players[3], game: game
        ))

        // players[4] ("Eve"): closed 150s
        context.insert(Stint(
            startDate: Date().addingTimeInterval(-450), endDate: Date().addingTimeInterval(-300),
            player: players[4], game: game
        ))
    }
}
