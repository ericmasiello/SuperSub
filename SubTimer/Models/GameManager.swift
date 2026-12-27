//
//  GameManager.swift
//  SubTimer
//
//  Created by SubTimer on 8/7/26.
//

import Foundation
import SwiftData

/// The three mutually-exclusive rotation buckets a player can occupy within a `Game`.
/// Distinct from `PlayerStatus` (see `Player.swift`): `PlayerStatus` backs the in-use
/// `OrderManager`-based rotation, while `RotationBucket` backs the dormant `Game`
/// schema from #57. They share case names by coincidence of domain vocabulary, not
/// by design — see docs/architecture/data-model.md for the in-use/dormant split.
enum RotationBucket: String, Codable {
    case active = "active"
    case benched = "benched"
    case temporarilyOut = "temporarilyOut"
}

/// Errors raised by `GameManager` when a requested mutation can't be performed safely.
enum GameManagerError: Error, Equatable {
    /// `transition` needed to open a new `Stint` for a player but no `Player` with
    /// that id exists in the context.
    case playerNotFound
    /// `manualSubstitution`'s outgoing player isn't currently in `activeOrder`.
    case outgoingPlayerNotActive
    /// `manualSubstitution`'s incoming player is already in `activeOrder`.
    case incomingPlayerAlreadyActive
    /// `setPosition` was called for a player with no open `Stint` in the `Game`
    /// (i.e. not currently `.active`), so there's no Stint to record it on.
    case noOpenStint
}

/// The result of a successful substitution: who came out, who came in.
struct Substitution: Equatable {
    let outgoingPlayerId: UUID
    let incomingPlayerId: UUID
}

/// The old `Player.status`/`OrderManager`-driven rotation state, captured as
/// input to `GameManager.seedFromLegacyStatus`. These five values only ever
/// travel together, for that one purpose — see issue #60.
struct LegacyRotationSnapshot {
    let activePlayers: [Player]
    let benchedPlayers: [Player]
    let temporarilyOutPlayers: [Player]
    let existingActiveOrder: [UUID]
    let existingBenchOrder: [UUID]
}

/// Sole mutator of `Game.activeOrder`/`benchOrder`/`temporarilyOut` and sole
/// opener/closer of `Stint`s. Plain (non-`@Model`) class — see #58: nothing in the
/// app calls this yet, it operates purely on the dormant schema from #57 via an
/// injected `ModelContext`.
final class GameManager {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    /// Moves `playerId` into `bucket`, purging it from the other two buckets first so
    /// a player can never be a member of more than one bucket at once. Opens a new
    /// `Stint` when entering `.active` from elsewhere; closes the currently-open
    /// `Stint` when leaving `.active`. Both the bucket-membership change and the
    /// `Stint` open/close happen atomically within this single call.
    ///
    /// `position` is recorded on the new `Stint` (normalized, see `setPosition`)
    /// only when this call opens one; it's ignored for any other transition,
    /// including a redundant `.active` → `.active` call.
    func transition(playerId: UUID, to bucket: RotationBucket, in game: Game, position: String? = nil) throws {
        let wasActive = game.activeOrder.contains(playerId)
        let entersActive = bucket == .active && !wasActive

        // Resolve the `Player` before mutating anything: if this throws, the buckets
        // and Stints must be left exactly as they were, not partially updated.
        let enteringPlayer = entersActive ? try fetchPlayer(id: playerId) : nil
        if entersActive && enteringPlayer == nil {
            throw GameManagerError.playerNotFound
        }

        game.activeOrder.removeAll { $0 == playerId }
        game.benchOrder.removeAll { $0 == playerId }
        game.temporarilyOut.remove(playerId)

        switch bucket {
        case .active:
            game.activeOrder.append(playerId)
        case .benched:
            game.benchOrder.append(playerId)
        case .temporarilyOut:
            game.temporarilyOut.insert(playerId)
        }

        if let enteringPlayer {
            openNewStint(for: enteringPlayer, in: game, position: Self.normalizedPosition(position))
        } else if bucket != .active && wasActive {
            closeOpenStint(for: playerId, in: game)
        }
    }

    /// Sets (or, with `nil`/blank, clears) the position `playerId` is covering on
    /// their currently-open `Stint` in `game`. Earlier, closed `Stint`s keep their
    /// own positions. Throws `GameManagerError.noOpenStint` when the player isn't
    /// currently `.active`, rather than silently dropping the position.
    func setPosition(_ position: String?, forOpenStintOf playerId: UUID, in game: Game) throws {
        guard let openStint = findOpenStint(for: playerId, in: game) else {
            throw GameManagerError.noOpenStint
        }
        openStint.position = Self.normalizedPosition(position)
    }

    /// The position recorded on `playerId`'s currently-open `Stint` in `game`, or
    /// `nil` when none is set or they have no open `Stint`.
    func currentPosition(playerId: UUID, in game: Game) -> String? {
        findOpenStint(for: playerId, in: game)?.position
    }

    /// Trims surrounding whitespace; an empty result means "no position".
    private static func normalizedPosition(_ position: String?) -> String? {
        guard let trimmed = position?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }

    private func openNewStint(for player: Player, in game: Game, position: String? = nil, at date: Date = Date()) {
        let stint = Stint(
            startDate: date, position: position, startRunningTime: runningTime(in: game, now: date),
            player: player, game: game
        )
        context.insert(stint)
        if game.stints == nil {
            game.stints = []
        }
        game.stints?.append(stint)
    }

    private func closeOpenStint(for playerId: UUID, in game: Game, at date: Date = Date()) {
        guard let openStint = findOpenStint(for: playerId, in: game) else { return }
        closeStint(openStint, in: game, at: date)
    }

    /// Ends `stint` at `date`, stamping the Game's Running Time then.
    func closeStint(_ stint: Stint, in game: Game, at date: Date) {
        stint.endDate = date
        stint.endRunningTime = runningTime(in: game, now: date)
    }

    private func findOpenStint(for playerId: UUID, in game: Game) -> Stint? {
        game.stints?.first { $0.player?.id == playerId && $0.endDate == nil }
    }

    private func fetchPlayer(id: UUID) throws -> Player? {
        let descriptor = FetchDescriptor<Player>(predicate: #Predicate { $0.id == id })
        return try context.fetch(descriptor).first
    }

    /// An Automatic Substitution: swaps Next Out (the top of `activeOrder`) for
    /// Next Up (the front of `benchOrder`), incrementing `substitutionCount`.
    /// Returns the pairing that was made, or `nil` (leaving state untouched) when
    /// there is no Next Out or no Next Up.
    @discardableResult
    func automaticSubstitution(game: Game) throws -> Substitution? {
        guard let incomingPlayerId = game.benchOrder.first else { return nil }
        guard let outgoingPlayerId = game.activeOrder.first else { return nil }

        // Validate the incoming player exists before mutating anything: a swap is
        // two `transition` calls with no rollback, so if the second one threw after
        // the first succeeded, the outgoing player would be left benched with no
        // incoming replacement.
        guard try fetchPlayer(id: incomingPlayerId) != nil else {
            throw GameManagerError.playerNotFound
        }

        try transition(playerId: outgoingPlayerId, to: .benched, in: game)
        try transition(playerId: incomingPlayerId, to: .active, in: game)
        game.substitutionCount += 1
        zeroPrimaryTimer(in: game)

        return Substitution(outgoingPlayerId: outgoingPlayerId, incomingPlayerId: incomingPlayerId)
    }

    /// Swaps a coach-specified `outgoingPlayerId` (must currently be `.active`) for
    /// `incomingPlayerId` (must not already be `.active`), incrementing
    /// `substitutionCount`. Throws rather than swapping nonsensical pairings.
    /// `incomingPosition` is recorded on the incoming player's new `Stint`
    /// (normalized, see `setPosition`); the outgoing player's closed `Stint`
    /// keeps its own.
    func manualSubstitution(
        outgoing outgoingPlayerId: UUID,
        incoming incomingPlayerId: UUID,
        game: Game,
        incomingPosition: String? = nil
    ) throws {
        guard game.activeOrder.contains(outgoingPlayerId) else {
            throw GameManagerError.outgoingPlayerNotActive
        }
        guard !game.activeOrder.contains(incomingPlayerId) else {
            throw GameManagerError.incomingPlayerAlreadyActive
        }
        guard try fetchPlayer(id: incomingPlayerId) != nil else {
            throw GameManagerError.playerNotFound
        }

        try transition(playerId: outgoingPlayerId, to: .benched, in: game)
        try transition(playerId: incomingPlayerId, to: .active, in: game, position: incomingPosition)
        game.substitutionCount += 1
        zeroPrimaryTimer(in: game)
    }

    /// Adds `player` to `game`'s bench, with no `RosterMembership` required — an
    /// ad-hoc player can still appear in `benchOrder`/`activeOrder` and accrue
    /// `Stint`s once transitioned to `.active`.
    func addAdHocPlayer(_ player: Player, to game: Game) throws {
        try transition(playerId: player.id, to: .benched, in: game)
    }

    /// The elapsed time of `playerId`'s currently-open `Stint` in `game`, or `0` if
    /// they have none open. Measured in Running Time, so it stands still while
    /// the timer is paused. Never cached — always derived by locating the open
    /// `Stint`.
    func currentPlayDuration(playerId: UUID, in game: Game, now: Date = Date()) -> TimeInterval {
        guard let openStint = findOpenStint(for: playerId, in: game) else { return 0 }
        return duration(of: openStint, in: game, now: now)
    }

    /// `playerId`'s total play time in `game`, derived by summing every `Stint`
    /// belonging to them (see `duration(of:in:now:)`). Never cached redundantly.
    func totalPlayTime(playerId: UUID, in game: Game, now: Date = Date()) -> TimeInterval {
        (game.stints ?? [])
            .filter { $0.player?.id == playerId }
            .reduce(0) { total, stint in
                total + duration(of: stint, in: game, now: now)
            }
    }

    /// How long `stint` has lasted: from its Running Time at opening to its
    /// Running Time at closing, or to `game`'s current Running Time while it's
    /// open. A Stint from before Running Time is measured by its dates, a
    /// still-open one up to `now`.
    func duration(of stint: Stint, in game: Game, now: Date = Date()) -> TimeInterval {
        guard let start = stint.startRunningTime else {
            return (stint.endDate ?? now).timeIntervalSince(stint.startDate)
        }
        let end = stint.endRunningTime ?? runningTime(in: game, now: now)
        return max(0, end - start)
    }

    /// Creates and inserts a new open `Game` for `team`, copying the Team's
    /// default Preferred Play Time and Active Players Count, with every Roster
    /// player on the Bench. The Game keeps its own copy of both values, so a
    /// later override (`updateSettings`) or Team-default change never leaks
    /// between Games.
    @discardableResult
    func createGame(for team: Team, bench: [Player]) -> Game {
        let game = Game(
            preferredPlayTimeSeconds: team.preferredPlayTimeSeconds,
            activePlayersCount: team.activePlayersCount,
            team: team
        )
        context.insert(game)
        let snapshot = LegacyRotationSnapshot(
            activePlayers: [],
            benchedPlayers: bench,
            temporarilyOutPlayers: [],
            existingActiveOrder: [],
            existingBenchOrder: []
        )
        seedFromLegacyStatus(snapshot, in: game)
        return game
    }

    /// Overrides `game`'s own Preferred Play Time and Active Players Count for
    /// this occasion only; its Team's defaults are never touched.
    /// `activePlayersCount` is clamped to `1...participantCount(in: game)`.
    /// Lowering it below the number of players currently Active benches nobody:
    /// it only blocks further activations until the Active count drops.
    func updateSettings(game: Game, preferredPlayTimeSeconds: Int, activePlayersCount: Int) {
        game.preferredPlayTimeSeconds = preferredPlayTimeSeconds
        game.activePlayersCount = min(max(1, activePlayersCount), max(1, participantCount(in: game)))
    }

    /// How many players take part in `game`: its Team's Roster plus any
    /// Ad-hoc Players in its rotation. Ids of players that no longer exist
    /// are not counted.
    func participantCount(in game: Game) -> Int {
        let rosterIds = (game.team?.rosterMemberships ?? []).compactMap { $0.player?.id }
        let rotationIds = game.activeOrder + game.benchOrder + Array(game.temporarilyOut)
        let candidateIds = Set(rosterIds + rotationIds)
        let players = (try? context.fetch(FetchDescriptor<Player>())) ?? []
        return players.filter { candidateIds.contains($0.id) }.count
    }

    /// Resolves which `RotationBucket` `playerId` currently occupies in `game`.
    /// Defaults to `.benched` when the player is in none of the three buckets
    /// (e.g. a roster player never yet transitioned into this `Game`'s
    /// rotation) — matching the old, now-removed `Player.status`'s own
    /// default, so a player's very first appearance renders the same way.
    func status(playerId: UUID, in game: Game) -> RotationBucket {
        if game.activeOrder.contains(playerId) {
            return .active
        }
        if game.temporarilyOut.contains(playerId) {
            return .temporarilyOut
        }
        return .benched
    }

    /// Replaces `bucket`'s order in `game` with `playerIds`, without changing
    /// bucket membership — the caller is responsible for passing the same
    /// membership, just reordered (e.g. drag-to-reorder). A `.temporarilyOut`
    /// bucket is a no-op, since `Game.temporarilyOut` is an unordered `Set`.
    /// Kept alongside `transition` so `Game.activeOrder`/`benchOrder` still
    /// only ever change through `GameManager`.
    func setOrder(_ playerIds: [UUID], for bucket: RotationBucket, in game: Game) {
        switch bucket {
        case .active:
            game.activeOrder = playerIds
        case .benched:
            game.benchOrder = playerIds
        case .temporarilyOut:
            break
        }
    }

    /// Drag-to-reorder within one section of the Timer screen: moves the rows
    /// at `source` in `displayedOrder` (the section's players, top first) to
    /// `destination`, with `Array.move(fromOffsets:toOffset:)` semantics, and
    /// saves the new order into `bucket`'s stored order. Stored IDs that
    /// aren't displayed keep their place, since `activeOrder` is also who's
    /// Active. Moving the top Active row changes Next Out; moving the top
    /// Bench row changes Next Up.
    func move(
        _ displayedOrder: [UUID], fromOffsets source: IndexSet, toOffset destination: Int,
        for bucket: RotationBucket, in game: Game
    ) {
        var reordered = displayedOrder
        reordered.moveElements(fromOffsets: source, toOffset: destination)
        let stored: [UUID]
        switch bucket {
        case .active:
            stored = game.activeOrder
        case .benched:
            stored = game.benchOrder
        case .temporarilyOut:
            return
        }
        setOrder(stored.reorderingSubset(reordered), for: bucket, in: game)
    }

    /// One-time migration bridge (see issue #60): seeds a freshly-created,
    /// history-less `game`'s bucket membership and `Stint`s from the old
    /// `Player.status`-driven model, so an in-progress rotation (or a
    /// `--uitesting` fixture launch) carries over exactly instead of
    /// resetting the first time `TimerView` starts operating on `Game`. Not
    /// part of the ordinary `transition`/substitution API — only ever
    /// called once, immediately after `game` is created.
    ///
    /// `snapshot.existingActiveOrder`/`existingBenchOrder` (typically the
    /// legacy `OrderManager.playerOrder`) are preserved for players present
    /// in each, so a coach's existing custom order survives. Each player's
    /// prior `totalPlayTime` becomes a closed, synthetic `Stint` (only its
    /// duration matters — `totalPlayTime`/`currentPlayDuration` are always
    /// derived by summing `Stint`s, never by a `Stint`'s actual dates); an
    /// `.active` player additionally gets a second, open `Stint` starting
    /// at their existing `activatedAtDate`, so their current segment's
    /// elapsed time carries over too.
    func seedFromLegacyStatus(_ snapshot: LegacyRotationSnapshot, in game: Game) {
        game.activeOrder = preservingOrder(of: snapshot.activePlayers, matching: snapshot.existingActiveOrder)
        game.benchOrder = preservingOrder(of: snapshot.benchedPlayers, matching: snapshot.existingBenchOrder)
        game.temporarilyOut = Set(snapshot.temporarilyOutPlayers.map { $0.id })

        let now = Date()
        var stints: [Stint] = []
        for player in snapshot.activePlayers {
            stints.append(Stint(
                startDate: now, startRunningTime: runningTime(in: game, now: now), player: player, game: game
            ))
        }

        for stint in stints {
            context.insert(stint)
        }
        game.stints = stints
    }

    private func preservingOrder(of matchingPlayers: [Player], matching existingOrder: [UUID]) -> [UUID] {
        let matchedIds = Set(matchingPlayers.map { $0.id })
        let ordered = existingOrder.filter { matchedIds.contains($0) }
        let orderedSet = Set(ordered)
        let remaining = matchingPlayers.filter { !orderedSet.contains($0.id) }.map { $0.id }
        return ordered + remaining
    }
}
