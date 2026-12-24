# CI test shards build independently behind a single `CI` gate check

`.github/workflows/ci.yml` runs 3 macOS test shards (`unit-player`, `ui-settings`, `ui-timer`), each of which builds the app itself. There is no shared build-for-testing job. Everything else (change detection, SwiftLint, the gate) runs on Ubuntu, and the `CI` gate job is the only check branch protection on `main` requires.

The bottleneck is runner capacity, not build time (#96). This personal-account repo gets about 5 concurrent macOS jobs. The previous layout used 6 macOS jobs per push: lint, a build-for-testing job, and 4 shards that waited on its artifact. Two open PRs filled the pool, and jobs queued for 10–20 minutes while their actual run time was a few minutes. The new layout uses 3 macOS jobs per push. It keeps the same longest path (about 20 minutes, set by the slowest UI shard) because the old shards waited about 2 minutes for the build anyway. The cost is two extra cold builds (about 2 minutes each) of free runner time per push. That reverses #72's build-once design. ADR-0008's description of a build-for-testing job feeding 4 shards is therefore out of date, but its decision (no simulator-clone parallelism inside a shard) still stands. ADR-0009 (no DerivedData cache) still applies to each shard's build.

Requiring only `CI` means reshaping, renaming or path-filtering the jobs never needs a branch-protection change. It also avoids treating a skipped required job as passing: `CI` passes a skipped test matrix only when the change-detection job says the PR touches nothing the shards exercise. That job keeps a skip-list (docs, the factory's files, files the Ubuntu lint job checks), so any file it doesn't name, `ci.yml` itself included, runs the shards (#151).

## Considered Options

- **Keep one build job and run 3 test shards after it.** This also peaks at 3 macOS jobs, but uses 4 in total and keeps the artifact tar/upload hand-off.
- **Combine the build with some tests in one job.** This doesn't work, because `needs:` waits for a whole job, not for a step inside it, so the other shards would start late.
- **Two test shards (as #96 proposed).** The UI shards had grown to 10–18 minutes each, so merging them would push the longest path past 25 minutes.
