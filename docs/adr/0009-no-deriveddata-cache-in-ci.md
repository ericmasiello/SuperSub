# CI does not cache DerivedData across runs

> **Update:** ADR-0013 removed the `build-for-testing` job. Each `test` shard (and `perf.yml`) now builds for itself, still cold and with no cache.

`build-for-testing` in `.github/workflows/ci.yml` always builds cold - no `actions/cache` step for `~/Library/Developer/Xcode/DerivedData` or the workspace-relative `DerivedData` it actually uses.

A cache was tried during #72. Its key only hashed `SubTimer.xcodeproj/project.pbxproj`, so it never invalidated on an ordinary source-file edit. When it started actually hitting (a separate bug had it silently caching the wrong, unused directory before that), 3 real PR runs in a row failed on the same assertion in `PlayerComponentsUITests.testPlayerRowStatusTransitionFlow` - initially suspected as Xcode's incremental build getting confused by a restored `DerivedData` whose file mtimes don't reflect real edit history. That turned out to be a red herring: the same failure reproduced locally with no cache involved at all, and the actual cause was an unrelated test bug (an ambiguously-matched "Return to Bench" button, fixed separately). The cache stays removed anyway - not because it was proven to cause that failure, but because caching `DerivedData` across CI runs is a generally known-flaky pattern in its own right, and this cache key specifically never invalidated on source edits.

Cold builds are already fast enough to not need it: `build-for-testing` measured ~1-2 minutes on #72's real PR runs. That's a small enough share of total PR-blocking wall time that the risk of intermittent, hard-to-diagnose test failures from a stale incremental build isn't worth chasing back.
