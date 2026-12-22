# Coding standards

The rules a change to SubTimer is reviewed against. Each one comes from a
decision already recorded in `docs/adr/` or `docs/architecture/`; follow the
link for the reasoning. SwiftLint (`.swiftlint.yml`) covers formatting and
style, so nothing here repeats it.

## Mutate through `GameManager` and `TeamManager`

`Player`, `Team`, `RosterMembership`, `Game` and `Stint` are anemic: stored
properties and initializers, no methods. Every change to a Team, Roster, Game
or Stint goes through `GameManager` or `TeamManager`, never a View or a
ViewModel writing to a model directly. The managers keep related writes in
one place, so a Stint can't close without its Game's order being updated.
See [ADR-0010](./docs/adr/0010-anemic-persistence-model-with-manager-layer.md)
and [the data model](./docs/architecture/data-model.md).

## Derive, don't store

Play time and status are worked out from a Game's Stints whenever they're
needed. Don't add a stored field for something you can compute from data you
already have: the two copies will drift apart, and that drift is what
ADR-0010 removed.

The same goes for code. A list that a test or a loop walks over is derived
from its source (a `CaseIterable` enum, say), not kept by hand next to it,
so a new case can't be added in one place and missed in the other.

## A write-back keeps what wasn't shown

When a View shows a filtered slice of a stored order (Active players only, say)
and writes the reordered slice back, the IDs it didn't show keep their
places. Replacing the whole order with the visible slice drops players. A
unit test covers each such write.

## Keep the schema CloudKit-compatible

Every relationship is optional, no attribute uses `@Attribute(.unique)`, and
ordered or unordered ID collections are plain `[UUID]` values, not
`@Relationship` arrays. Persistence stays local-only (`cloudKitDatabase:
.none`), but the schema is shaped so sync can be turned on later. See
[ADR-0001](./docs/adr/0001-local-only-persistence-no-cloudkit.md).

## A schema change ships with its migration

Changing a `@Model`'s stored shape adds a new version to
`SchemaMigrationPlan.swift` and a test in `DataMigrationTests` that opens a
store at the previous version and checks the migrated data.

## Views get the Current Team from `@CurrentTeam`

Don't read `teams.first` or store which Team is current in SwiftData. The
Current Team belongs to the device and lives in `UserDefaults`. See
[ADR-0011](./docs/adr/0011-current-team-stored-per-device.md).

## Player row actions open with a swipe

Active and Bench rows take their actions from a trailing `.swipeActions`:
"Out" and "Sub Out" on Active rows, "Out" on Bench rows. Tapping a row does
nothing, and there is no "More" button or player actions sheet. Swipe actions
only fire outside edit mode, so the Timer screen's `List` is in edit mode only
while Reorder mode is on. See
[ADR-0017](./docs/adr/0017-swipe-actions-for-player-rows-outside-edit-mode.md).

## Test logic with unit tests, flows with UI tests

Rules, calculations and state changes get Swift Testing unit tests in
`SubTimerTests`, run against an in-memory `ModelContainer` and set up through
the managers' own functions. UI tests in `SubTimerUITests` cover what a coach
does on screen, launch with `--uitesting`, and wait with `UITestTimeout`
instead of fixed timeouts.

A test fails when the behaviour it names is removed. Check that it would:
an assertion that goes through a function with a permissive default, or
that holds whatever the code does, tests nothing.

Keep `"parallelizable" : false` on the unit test target. See
[ADR-0012](./docs/adr/0012-unit-tests-run-serially-in-process.md).

## Every UI test class runs in a CI shard

Each `XCTestCase` class in `SubTimerUITests` is listed in exactly one
`only_testing` entry of the `test` matrix in `.github/workflows/ci.yml`.
`scripts/check-ui-test-shards.rb` fails otherwise. Prefer adding tests to an
existing class over adding a new class.

## Use the glossary's words

Name types, functions, tests and UI copy with the terms in
[GLOSSARY.md](./GLOSSARY.md): Bench, not queue; Stint, not shift; Game, not
Session. If a concept has no term yet, name it there first.

The glossary wins over a ticket's or a mockup's copy. Where they differ, use
the glossary's word and list the difference in the pull request description.

## Say each string once

A string shown or spoken in more than one place, a label and its VoiceOver
text say, is one constant in a `*Copy` enum in `SubTimer/Utilities/`
(`AdHocPlayerCopy`, `ManualSubstitutionCopy`), with a unit test. UI tests
keep the literal, so they check the words a coach hears.

## Build screens from the design system

A sheet takes its title bar and close button from `athleticSheetChrome`,
text fields are `AthleticTextField`, player rows are `AthleticPlayerRow` and
chips are `StatusChip`. A variant goes into the shared piece rather than a
hand-rolled copy beside it, unless the ticket asks for something the shared
piece doesn't do (the Manual Substitution sheet's text Cancel).

## Remove what a change orphans

When a change removes the last caller of a function, parameter, branch or
preview, it removes those too, with the doc comments that describe them.

## Don't silently overturn an ADR

CI's pinned Xcode and simulator (ADR-0005), the CI-only test plan (ADR-0006),
the plain pre-commit hook (ADR-0007), serial test shards (ADR-0008) and the
uncached cold builds (ADR-0009) are all deliberate. A change that
contradicts an ADR says so in its description and updates the ADR.
