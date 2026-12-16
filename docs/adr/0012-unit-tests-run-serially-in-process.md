# Unit tests run serially in-process

> **Update:** Since ADR-0013, CI runs `xcodebuild test` directly instead of `test-without-building`. The test plan setting applies the same way.

`SubTimer.xctestplan` and `SubTimerCI.xctestplan` set `"parallelizable" : false` on the SubTimerTests target, so Swift Testing runs its suites one at a time instead of concurrently in the one test-host process. The generated `.xctestrun` that CI's `test-without-building` uses picks this up as `InProcessParallelizationEnabled = false`.

The reason is `DataMigrationTests`. It seeds legacy stores through the frozen `SchemaV1`/`SchemaV2` model classes, whose entity names (`Player`, …) match the live models. SwiftData crashes the process (`NSUnknownKeyException: the entity Player is not key value coding-compliant for the key "rosterMemberships"`) when a `SchemaV1` save runs while another suite is saving live `Player`s. A probe showed the two orders: live save then `SchemaV1` seed 50 times in a row passed, but the same seed with live saves running on another task crashed straight away. `@Suite(.serialized)` didn't help because it only orders the tests within that one suite. With parallel suites the crash happened in about 1 of 4 CI runs and on every local run under Xcode 27.3 (#111).

Running serially costs about 1.5 s on the full 130-test run (26 s vs 25 s locally), because most of the job's time is spent launching the simulator and app. It also covers future suites without asking anyone to remember a trait. We rejected two alternatives. Moving the migration tests into their own test target or CI step would isolate them by process, but it means pbxproj surgery and a second host launch, and running in-process parallel locally would still crash. A shared lock or a parent `.serialized` suite for every SwiftData suite would rely on each new suite opting in.

Revisit only if the unit job's own test time grows enough to matter. Re-enabling parallelism needs the migration tests isolated by process first.
