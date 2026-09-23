# ADR 0010: Anemic Persistence Model with Manager Layer

## Status

Accepted

## Context

Originally, the `Player`, `Session`, and `OrderManager` models stored mutable state directly on themselves, leading to consistency and state drift issues. There was no clean mechanism to manage multiple teams or custom roster setups, and because player status/rotation states were tracked as persistent fields on the individual player, multi-device sync and schema migrations were highly prone to conflicts.

## Decision

We have replaced the active-state attributes on `Player`, `Session`, and `AppConfiguration` with a highly normalized, anemic schema comprised of:
- `Player` (trimmed down to `id`, `name`, `createdDate`)
- `Team`
- `RosterMembership`
- `Game`
- `Stint`

All business logic, rotations, timing calculations, and database mutations are directed exclusively through centralized managers: `TeamManager` and `GameManager`. The entities themselves are kept purely as anemic structures representing persisted facts on disk.

This model does not affect or supersede our decision in [ADR 0001](./0001-local-only-persistence-no-cloudkit.md) to keep data storage local-only without CloudKit sync.

## Consequences

- **Atomic Mutations**: State changes (like transitioning a player from the Bench to Active) happen in atomic blocks inside `GameManager`, ensuring that stint creation and bucket adjustments never drift.
- **Alphabetical Roster**: Rosters are displayed alphabetically by default rather than using arbitrary drag-reordering, matching our design principles for youthful, non-rigid sport environments.
- **Safety**: State duplication is removed entirely since play times and current statuses are derived on-the-fly from active/closed `Stints` within a `Game`.
