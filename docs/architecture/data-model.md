# Data model

The persisted model has been migrated to its final cleaned state. All legacy schemas (`AppConfiguration`, `Session`, and `OrderManager`) have been fully removed from the live compiled model, and the trimmed, anemic models are accessed exclusively through `TeamManager` and `GameManager`.

```mermaid
classDiagram
    class Player {
        +UUID id
        +String name
        +Date createdDate
    }
    class Team {
        +String name
        +String sport
        +Int preferredPlayTimeSeconds
        +Int activePlayersCount
    }
    class RosterMembership {
        +String? position
    }
    class Game {
        +Date startDate
        +Date? endDate
        +Int substitutionCount
        +Int preferredPlayTimeSeconds
        +Int activePlayersCount
        +UUID[] activeOrder
        +UUID[] benchOrder
        +UUID[] temporarilyOut
        +TimeInterval runningTimeAccumulated
        +Date? runningSince
        +TimeInterval primaryTimerStart
    }
    class Stint {
        +Date startDate
        +Date? endDate
        +String? position
        +TimeInterval? startRunningTime
        +TimeInterval? endRunningTime
    }
    Player "1" o-- "0..*" RosterMembership : optional
    Team "1" o-- "0..*" RosterMembership : optional
    Team "1" o-- "0..*" Game : optional
    Game "1" o-- "0..*" Stint : optional
    Player "1" o-- "0..*" Stint : optional
```

## Notes

- Every relationship is optional, no type uses `@Attribute(.unique)`, and ordered/unordered ID collections (`activeOrder`, `benchOrder`, `temporarilyOut`) are plain value attributes rather than `@Relationship` arrays. These are CloudKit sync constraints, not stylistic choices — see [ADR-0001](../adr/0001-local-only-persistence-no-cloudkit.md).
- Play time is measured in **Running Time**, each Game's hidden stopwatch (`runningTimeAccumulated` plus the run since `runningSince`), so it stands still while the timer is paused. A Stint's duration is `(endRunningTime ?? current Running Time) - startRunningTime`; a Stint from before `SchemaV4` has no Running Time and is measured by its dates. The primary timer is the current Running Time minus `primaryTimerStart`, the reading at the last Substitution or Reset. See [ADR-0019](../adr/0019-running-time-measures-play-time.md).
- The app's shipped `ModelConfiguration` remains local-only (`cloudKitDatabase: .none`) per ADR-0001, even though the schema above is already shaped to be CloudKit-compatible.

## GameManager and TeamManager

`GameManager` and `TeamManager` are the only code allowed to mutate `Game`/`Stint`/`RosterMembership`/`Team` — the models themselves stay anemic (no methods except initializers). Both are plain (non-`@Model`) classes, fully unit-tested against in-memory `ModelContainer`s.

```mermaid
classDiagram
    class GameManager {
        +transition(playerId: UUID, to: RotationBucket, in: Game, position: String?)
        +setPosition(position: String?, forOpenStintOf: UUID, in: Game)
        +currentPosition(playerId: UUID, in: Game) String?
        +automaticSubstitution(game: Game) Substitution?
        +manualSubstitution(outgoing: UUID, incoming: UUID, game: Game, incomingPosition: String?)
        +addAdHocPlayer(player: Player, to: Game)
        +currentPlayDuration(playerId: UUID, in: Game) TimeInterval
        +totalPlayTime(playerId: UUID, in: Game) TimeInterval
        +duration(of: Stint, in: Game) TimeInterval
        +closeStint(stint: Stint, in: Game, at: Date)
        +runningTime(in: Game) TimeInterval
        +isRunning(game: Game) Bool
        +startRunningTime(in: Game, at: Date)
        +pauseRunningTime(in: Game, at: Date)
        +primaryTimerReading(in: Game) TimeInterval
        +zeroPrimaryTimer(in: Game, at: Date)
        +resetPrimaryTimer(in: Game, at: Date)
        +endGame(game: Game, at: Date)
        +status(playerId: UUID, in: Game) RotationBucket
        +setOrder(playerIds: [UUID], for: RotationBucket, in: Game)
        +createGame(for: Team, bench: [Player]) Game
        +updateSettings(game: Game, preferredPlayTimeSeconds: Int, activePlayersCount: Int)
        +participantCount(in: Game) Int
    }
    class TeamManager {
        +createTeam(name: String, sport: String) Team
        +updateTeam(team: Team, name: String, sport: String)
        +firstTeamOrCreate() Team
        +addToRoster(player: Player, team: Team) RosterMembership
        +playersOnOtherRosters(excluding: Team) Player[]
        +removeFromRoster(player: Player, team: Team)
        +membership(player: Player, team: Team) RosterMembership?
        +updatePreferredPosition(membership: RosterMembership, position: String?)
        +updateDefaults(team: Team, preferredPlayTimeSeconds: Int, activePlayersCount: Int)
        +rosterPlayers(for: Team) Player[]
    }
    class RotationBucket {
        <<enumeration>>
        active
        benched
        temporarilyOut
    }
    class Game {
        <<anemic>>
    }
    class Stint {
        <<anemic>>
    }
    class Team {
        <<anemic>>
    }
    class RosterMembership {
        <<anemic>>
    }

    GameManager ..> RotationBucket : uses
    GameManager --> Game : creates; sole mutator of activeOrder/benchOrder/temporarilyOut and per-Game settings
    GameManager --> Stint : sole opener/closer, sets position
    TeamManager --> RosterMembership : sole creator/deleter, enforces (Player,Team) uniqueness
    TeamManager --> Player : deletes a Player when their last RosterMembership is removed
    TeamManager --> Team : creates, renames, updates defaults
```

### Team defaults vs. this Game

A Game copies its Team's Preferred Play Time and Active Players Count when `GameManager.createGame` creates it, and from then on uses only its own copy. Settings' "Team Defaults for New Games" section writes only the `Team` (`TeamManager.updateDefaults`), so it never changes an open Game. The Timer screen's "This Game" sheet writes only the open `Game` (`GameManager.updateSettings`), and the Timer display, Overtime and Live Activity pick the new Preferred Play Time up immediately. `updateSettings` clamps Active Players Count to `1...participantCount(in:)` (Roster plus Ad-hoc Players). Lowering it below the number of Active players benches nobody; it only blocks further activations. After "Clear Current Session" ends the Game, the Timer creates the next one from the Team's defaults.

```mermaid
sequenceDiagram
    participant Coach
    participant TimerView
    participant GameManager
    participant Game
    participant Team

    Coach->>TimerView: This Game → 2:00, 3 active
    TimerView->>GameManager: updateSettings(game, 120, 3)
    GameManager->>Game: preferredPlayTimeSeconds = 120, activePlayersCount = 3
    Note over Team: untouched — defaults for new Games
    TimerView-->>Coach: Timer, Overtime, Live Activity use 2:00
```

### Current Team

Which Team is current is not stored on any model. `@CurrentTeam` (in `Utilities/CurrentTeam.swift`) reads the selected `Team.id` from `@AppStorage` and resolves it through `CurrentTeamResolver`. If the stored id doesn't match a Team, the first Team by name is used. If no Team exists, `TeamManager.firstTeamOrCreate()` creates one. `TimerView` and `SettingsView` both get their Team this way; see [ADR-0011](../adr/0011-current-team-stored-per-device.md).

```mermaid
sequenceDiagram
    participant View as TimerView / SettingsView
    participant CurrentTeam as @CurrentTeam
    participant Defaults as @AppStorage currentTeamId
    participant TeamManager

    View->>CurrentTeam: team
    CurrentTeam->>Defaults: stored Team.id
    CurrentTeam->>CurrentTeam: CurrentTeamResolver.resolve(storedId, in: teams)
    alt no Team exists
        CurrentTeam->>TeamManager: firstTeamOrCreate()
    end
    CurrentTeam-->>View: Current Team
    View->>CurrentTeam: $team.select(other)
    CurrentTeam->>Defaults: currentTeamId = other.id
```

Each Team keeps its own open Game (the one with no `endDate`). When the Current Team changes, `TimerView` resets the running clock and ends the Live Activity, as Reset Timer does, then resumes the new Team's open Game or creates one from its defaults. Neither Team's Game is ended.

### Ad-hoc Players

An Ad-hoc Player is a `Player` with no `RosterMembership`, added from the Timer screen by `GameManager.addAdHocPlayer` to the back of the current Game's `benchOrder`. `TimerView` builds Active/Bench/Temporarily Out from the Game's participants: the Roster plus every Player referenced by `activeOrder`, `benchOrder` or `temporarilyOut`. Anyone in that set who isn't on the Roster is marked "Guest" on their row. Settings' Roster comes from `TeamManager.rosterPlayers(for:)`, so Ad-hoc Players never appear there. A new Game is seeded from the Roster only, so after "Clear Current Session" ends the Game, `TimerView` opens a new Game without them. The `Player` row stays in the store because the ended Game's `Stint`s still point at it.

`transition` stays a single gateway that updates bucket membership and the open/closed `Stint` together, so the two facts can never drift apart:

```mermaid
sequenceDiagram
    participant Caller
    participant GameManager
    participant Game
    participant Stint

    Caller->>GameManager: transition(playerId, to: .active, in: game, position: nil)
    GameManager->>Game: purge playerId from benchOrder/temporarilyOut
    GameManager->>Game: append playerId to activeOrder
    GameManager->>Stint: open new Stint(player, game, startDate: now, position)
    GameManager-->>Caller: bucket membership + Stint updated atomically, in one call
```

### Per-Stint position

The position an Active player is covering lives on their open `Stint.position`, so each Stint in a Game can record a different one. `transition`'s optional `position` applies only when the call opens a new Stint. `setPosition(_:forOpenStintOf:in:)` sets or clears it later and throws `GameManagerError.noOpenStint` when the player has no open Stint. `currentPosition(playerId:in:)` reads it. Positions are trimmed, and a blank one is stored as `nil`. Automatic Substitution and the Bench row's quick activate open the incoming Stint with a `nil` position. The coach can set one afterwards from the player actions sheet. Position never affects play-time totals.

When the coach deliberately puts a player in, they can give a position up front, but never have to. Activating from the player actions sheet passes the sheet's optional Position field to `transition(...position:)`. Picking the incoming player in the Manual Substitution sheet passes its field to `manualSubstitution(...incomingPosition:)`, which records it on the incoming player's new Stint and leaves the outgoing player's closed Stint alone. A blank field gives a `nil` position, with the same taps as before. If the player has a Preferred Position on the Current Team (`RosterMembership.position`), it shows as a one-tap suggestion. It is never applied unless tapped.

```mermaid
sequenceDiagram
    participant Coach
    participant TimerView
    participant GameManager
    participant Stint

    Coach->>TimerView: tap Active player, Position "Goalie"
    TimerView->>GameManager: setPosition("Goalie", forOpenStintOf: id, in: game)
    GameManager->>Stint: openStint.position = "Goalie"
    TimerView->>GameManager: currentPosition(id, in: game)
    GameManager-->>TimerView: "Goalie"
    TimerView-->>Coach: Active row shows "Goalie"
```

### Live Activity state

`ActiveBenchAttributes.ContentState` isn't stored. `TimerView` builds it from the open Game each time it starts or updates the Live Activity. Its counts are `activeCount` (the number of players Active right now), `activePlayersCount` (the Game's Active Players Count, the same meaning as on `Game` and `Team`), and `benchedPlayersCount`. The expanded Dynamic Island shows the first two as "5/6 active" (#104). The Swap Recommendation is `subOutPlayerName` (the Active player Next Out) and `subInPlayerName` (the Bench player Next Up, `nil` when the Bench is empty).

## Legacy data migration

A multi-version migration plan (`SchemaV1` → `SchemaV2` → `SchemaV3` → `SchemaV4`) is handled by `SubTimerMigrationPlan` on `ModelContainer` open.

`SchemaV1` represents the pre-#57 layout containing `Player`, `Session`, `OrderManager`, and `AppConfiguration`.
`SchemaV2` is a fully self-contained frozen snapshot of the shape introduced by #57 — the full-fields `Player`, `Session`, `OrderManager`, and `AppConfiguration`, plus `Team`/`RosterMembership`/`Game`/`Stint` — kept as its own nested types so the live model classes (below) can keep evolving without changing what `SchemaV2` describes.
`SchemaV3` is the trimmed `Player`, plus `Team`/`RosterMembership`/`Game`/`Stint`, with `AppConfiguration`/`Session`/`OrderManager` dropped entirely. It is frozen as nested types in `SchemaV3.swift`, as `SchemaV2` is.
`SchemaV4` is the live shape: `SchemaV3` plus Running Time on `Game` and `Stint` (#137). `migrateV3toV4` is `.lightweight`: every new attribute has a default or is optional.

`migrateV1toV2` stays a `.custom` stage (unchanged in spirit from #59 — synthesizing `Team`/`RosterMembership`/`Game` rows from legacy data). `migrateV2toV3` is a `.lightweight` stage: dropping `Player`'s removed fields and the `AppConfiguration`/`Session`/`OrderManager` entities entirely needs no custom data synthesis, since all the real business data already lives on `Team`/`RosterMembership`/`Game`/`Stint` by the time V2 exists.

```mermaid
sequenceDiagram
    participant App as App launch
    participant Plan as SchemaMigrationPlan
    participant Legacy as V1 store (Player, Session, AppConfiguration)
    participant intermediate as V2 store
    participant New as V3 store (Team, RosterMembership, Game)

    App->>Plan: open ModelContainer
    Plan->>New: execute custom V1->V2 migration then lightweight V2->V3 migration
    Plan-->>App: migration complete (only live models remain)
```
