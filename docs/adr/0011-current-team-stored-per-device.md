# ADR 0011: Current Team stored per device, outside SwiftData

## Status

Accepted

## Context

Phase 2 (#56) lets a coach create more than one Team and switch between them (#88). The app needs to remember which Team is current across launches. Before #88, `TimerView` and `SettingsView` each used `teams.first`, so there was nothing to remember.

The selection could go in two places:

- **A field on a `@Model`**, such as `Team.isCurrent` or a singleton settings record. #56 rules out changes to the `Player`/`Team`/`RosterMembership`/`Game`/`Stint` shapes. The schema is also kept CloudKit-compatible (ADR-0001, ADR-0010). If sync is turned on later, anything in the store is shared between all of a coach's devices.
- **`UserDefaults`**, through `@AppStorage`, holding the selected `Team.id`.

Which Team a device is showing is a UI preference, not data about the Team. A coach might keep the soccer Team open on a phone and the basketball Team on a tablet. If that choice synced, switching Teams on one device would also switch the other, and could change it in the middle of a Game.

## Decision

Store the Current Team's `Team.id` as a UUID string in `UserDefaults` under `currentTeamId`, through `@AppStorage`. It is never stored in SwiftData.

`CurrentTeamResolver` turns the stored id into a Team:

1. The Team with that id, if it exists.
2. Otherwise the first Team by name. This covers first launch, a deleted Team and an id from another install.
3. If no Team exists, `TeamManager.firstTeamOrCreate()` creates "My Team", as the app did before #88.

The `@CurrentTeam` property wrapper is the only place views get the Current Team from. `TimerView`, `SettingsView` and the later Phase 2 slices all use it, so nothing reads `teams.first` directly.

## Consequences

- No schema change and no migration. The store stays the same shape for CloudKit.
- Each device has its own Current Team. When sync is added, a new device starts on the first Team by name until the coach picks one.
- If the stored Team disappears (deleted, or not yet synced), the app falls back quietly instead of failing.
- UI tests run against an in-memory store, but `UserDefaults` survives between launches. The app clears `currentTeamId` when launched with `--uitesting` so every test starts on the fixture Team.
