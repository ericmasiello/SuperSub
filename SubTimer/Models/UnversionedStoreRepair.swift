//
//  UnversionedStoreRepair.swift
//  SubTimer
//
//  Created by SubTimer on 8/17/26.
//

import CoreData
import Foundation
import SwiftData

/// Repairs for stores created before `VersionedSchema`/`SubTimerMigrationPlan`
/// existed: the flat, unversioned `Schema([...])` from #57. Without these,
/// `SubTimerApp`'s recovery fallback would delete such a store, losing the
/// user's data instead of migrating it.
enum UnversionedStoreRepair {
    /// A flat schema is stamped with `Schema`'s default version, `1.0.0`, which
    /// is also `SchemaV1`'s version even though the store holds `SchemaV2`'s
    /// shape. SwiftData matches it to `SchemaV2` by entity hashes and never
    /// runs the V1 -> V2 stage, so no `Team`/`RosterMembership`/`Game` rows are
    /// created and the V2 -> V3 stage then drops `Session` and `AppConfiguration`.
    /// This reads the store's metadata to spot that mismatch.
    static func isUnversionedFlatStore(at url: URL) -> Bool {
        guard FileManager.default.fileExists(atPath: url.path),
              let metadata = try? NSPersistentStoreCoordinator.metadataForPersistentStore(
                  ofType: NSSQLiteStoreType,
                  at: url
              ),
              let identifiers = metadata[NSStoreModelVersionIdentifiersKey] as? [String],
              let hashes = metadata[NSStoreModelVersionHashesKey] as? [String: Any]
        else {
            return false
        }
        let legacy = SchemaV1.versionIdentifier
        return identifiers == ["\(legacy.major).\(legacy.minor).\(legacy.patch)"] && hashes["Team"] != nil
    }

    /// Opens the store under `SchemaV2` (its true shape) and runs the V1 -> V2
    /// data transform by hand, so the rows survive into the V2 -> V3 stage.
    /// A failure is logged and left for `SubTimerApp`'s later fallbacks.
    static func migrateFlatStore(at url: URL) {
        do {
            let schema = Schema(versionedSchema: SchemaV2.self)
            let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
            let container = try ModelContainer(for: schema, configurations: [configuration])
            try migrateLegacyDataToTeamModel(in: ModelContext(container))
        } catch {
            print("Flat store migration failed: \(error)")
        }
    }

    /// Opens the store once under `SchemaV1` alone, with no migration plan, and
    /// saves. That stamps a version identifier SwiftData recognizes without
    /// touching existing rows, which fixes "Cannot use staged migration with an
    /// unknown model version". Returns `false` when the store can't be opened
    /// this way, i.e. it is genuinely corrupt rather than merely unversioned.
    static func stampVersion(at url: URL) -> Bool {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return false
        }
        do {
            let schema = Schema(versionedSchema: SchemaV1.self)
            let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
            let container = try ModelContainer(for: schema, configurations: [configuration])
            try ModelContext(container).save()
            return true
        } catch {
            print("Version stamp repair failed: \(error)")
            return false
        }
    }
}
