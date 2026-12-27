# The agent factory spends macOS runners only where it must

The software-factory workflows (`.github/workflows/agent-*.yml`, ADR-0014) were ported from a course whose app is a website, so everything there ran on Ubuntu. SubTimer's agents need macOS to build the app and run its tests, and macOS runners are this account's scarce resource: about 5 at once, shared with `ci.yml`'s 3 test shards per push (ADR-0013, #96). So each factory job runs on macOS only if it has to build.

- **On macOS:** `agent-implement`, `agent-review`, and the `implement` job of `agent-implement-spec`. They write code, so they have to build it and run `scripts/check.sh`.
- **On Ubuntu:** `agent-explore`, and `survey`, `decompose` and `chain` in `agent-implement-spec`. They read issues and code and write comments or tickets.

Explore can start macOS work itself: a collaborator's issue with nothing left to settle gets `agent:implement`, one implement job each, with no cap (ADR-0023). That ADR says when to add one.

## No screenshots from explore or decompose

The course's explore and decompose runs attach screenshots of the current UI to their findings and tickets. That needs the iOS simulator, which needs macOS. We dropped the screenshots instead of moving these jobs to macOS. A screenshot of the bug isn't worth taking a runner from CI and adding a cold build (about 2 minutes) to every explore run. Explore verifies an issue's claims by reading the code and the tests that cover it. The macOS jobs still attach before-and-after screenshots to their PRs.

Revisit if macOS runners stop being scarce, or if explore findings keep being wrong in ways a screenshot would have caught.

## `agent-implement-spec` checks the queue hourly, not every 15 minutes

The course's schedule runs every 15 minutes. Ours runs hourly, at `:17`. The schedule is a backstop: the `chain` job already starts the next ticket when one finishes, so the clock only restarts a queue that stopped. That happens when a spec is labelled while a run is in progress, or when a chain hand-off failed. Hourly still restarts it the same day. `:17` avoids the top of the hour, when GitHub's scheduled runs are most often late. Each tick with no spec labelled is one short Ubuntu job.

## A job GitHub never starts is retried

GitHub sometimes finds no hosted macOS runner and cancels a job after about 15 minutes without running a step (#119). `rerun-unacquired-jobs.yml` re-runs CI when that happens, but it only watches `CI`. In the factory, such a job would vanish without a trace: the trigger label stays on, and nothing says the run never started.

`agent-implement` and `agent-review` each end with a `no-runner` job on Ubuntu. It uses the same test as `scripts/rerun-unacquired-jobs.sh` (no runner, no steps, and GitHub's "not acquired" annotation). It retries by removing and re-adding the trigger label, at most twice in two hours, then marks the issue or PR `agent:blocked`. It runs only `gh` and `jq`, with no checkout. `FACTORY_PAT` therefore never meets code from the repo or a PR.

`agent-implement-spec` needs no such job. A ticket whose `implement` job never started is still `agent:queued`, so the `chain` job's next `survey` picks it again.

## The agents lint with CI's SwiftLint

The macOS factory jobs install the SwiftLint version pinned in `.swiftlint-version`, not Homebrew's newest. Otherwise the pre-commit hook could pass an agent's commit that the PR's CI then fails, or the reverse.
