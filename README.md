# SubTimer

## Linting

Swift source is linted with [SwiftLint](https://github.com/realm/SwiftLint),
configured in [`.swiftlint.yml`](./.swiftlint.yml) at the repo root. It
covers `SubTimer/`, `SubTimerTests/`, `SubTimerUITests/`, and `ActiveBench/`.

### Install

```bash
brew install swiftlint
```

CI runs the version pinned in [`.swiftlint-version`](./.swiftlint-version).
The pre-commit hook below warns when your local version differs.

### Run

From the repo root:

```bash
swiftlint lint --strict
```

`--strict` treats warnings as failures, matching what CI enforces.

To auto-fix what's mechanically correctable (spacing, trailing commas,
`isEmpty` vs. `count == 0`, etc.) before addressing anything left by hand:

```bash
swiftlint --fix
```

### Pre-commit hook

A pre-commit hook that runs SwiftLint against your staged Swift files (using
the same `--strict` policy as CI) lives at
[`scripts/git-hooks/pre-commit`](./scripts/git-hooks/pre-commit). It isn't
installed by default — `.git/hooks` isn't version-controlled, so Git won't
run a script that just lives in the repo — activate it once per clone:

```bash
ln -s ../../scripts/git-hooks/pre-commit .git/hooks/pre-commit
```

(A symlink keeps the hook in sync if the script changes later; copying the
file to `.git/hooks/pre-commit` instead also works, but you'll need to
re-copy it after any update.)

Once installed, `git commit` is blocked whenever a staged `.swift` file has a
SwiftLint violation. If SwiftLint isn't installed locally, the hook warns and
lets the commit through rather than blocking on missing tooling.

## Continuous integration

Every pull request runs the following GitHub Actions checks, defined in
[`.github/workflows/ci.yml`](./.github/workflows/ci.yml):

- **Detect changes** (Ubuntu) — decides whether the PR changes anything the
  test shards exercise. Docs, the factory (`.sandcastle/`, `.agents/`, the
  workflows other than `ci.yml`, its npm and script files) and files
  **SwiftLint** already checks skip the shards; any other file, `ci.yml`
  included, runs them.
- **SwiftLint** (Ubuntu) — runs `swiftlint lint --strict` in the upstream
  Docker image at the pinned version, against the same scope as the local
  command above, then checks every UI test class is listed in a shard.
- **Test / unit-player, Test / ui-settings, Test / ui-timer** (macOS) — a
  3-way matrix that each builds against the `SubTimerCI` test plan (see
  below) and runs `xcodebuild test -only-testing:...` on its own slice of
  `SubTimerTests`/`SubTimerUITests`. They run concurrently on separate
  runners and are skipped when the PR changes nothing they exercise. See ADR-0013 for why each shard
  builds for itself, and ADR-0008 for why each runs its classes serially.
- **CI** (Ubuntu) — passes only if every job above passed, or the test
  shards were skipped because the PR changes nothing they exercise. It's the only check branch
  protection requires.

GitHub sometimes finds no hosted macOS runner for a test shard and cancels it
after about 15 minutes ("The job was not acquired by Runner of type hosted
even after multiple attempts"), which fails **CI**. When a CI run finishes,
the **Re-run unacquired CI jobs** workflow
([`.github/workflows/rerun-unacquired-jobs.yml`](./.github/workflows/rerun-unacquired-jobs.yml))
re-runs its failed jobs if that is the only thing that went wrong, at most
twice per run. It never re-runs a real failure, a run a newer push cancelled,
or a commit that is no longer the PR's head. Its job summary in the Actions
tab says what it re-ran or why it didn't. To see what it would decide for a
run, use
`scripts/rerun-unacquired-jobs.sh --dry-run RUN_ID ATTEMPT` (or `--replay` to
judge an old attempt as it was when it finished). Because it runs
on `workflow_run`, changes to it only take effect once they're on `main`.

### Performance test tiering

The XCTest `measure{}` tests listed in
[`scripts/ui-performance-tests.txt`](./scripts/ui-performance-tests.txt)
are skipped in CI. Repeated-iteration timing measurement is inherently slow
and signals "did it get slower", not "did it break", so it isn't worth
paying on every PR push.

Apply the `test-ui-performance` label to a PR to run them in the separate
**Performance tests** workflow
([`.github/workflows/perf.yml`](./.github/workflows/perf.yml)). It starts as
soon as the label is applied, re-runs on every push while the label stays
on, and isn't a required check.

All macOS jobs pin the runner image and Xcode version, and every job that
builds or runs tests also pins the simulator OS, so the pass/fail signal doesn't
silently drift as GitHub updates its macOS images. Today that's the `xcode-27`
runner image, Xcode 27.3 and an iPhone 17 simulator on iOS 27.2 (see ADR-0005).
If a job starts failing only in CI, check whether the pinned versions are
still available on the runner before assuming the code regressed.

## Running tests from the command line

This is an Xcode project, so tests run via `xcodebuild test` rather than a
package-manager script.

### Run the pre-push checks

`scripts/check.sh` runs SwiftLint, the UI-shard check, a build, and the unit
tests against the CI test plan, on the same simulator CI pins. Pass extra
`xcodebuild` arguments to add UI test classes:

```bash
scripts/check.sh
scripts/check.sh -only-testing:SubTimerUITests/TimerViewUITests
```

Set `SIMULATOR_DESTINATION` to use a different simulator. The default needs
the iOS 27.2 simulator runtime; if Xcode doesn't have it, install it with
`xcodebuild -downloadPlatform iOS -buildVersion 27.2`.

### Targets

- `SubTimerTests` — unit tests
- `SubTimerUITests` — UI tests

Both are exercised through the shared `SubTimer` scheme.

### Run all tests (unit + UI) on a simulator

```bash
xcodebuild test \
  -project SubTimer.xcodeproj \
  -scheme SubTimer \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

### Run only the unit tests

Skips the (slower) UI test target:

```bash
xcodebuild test \
  -project SubTimer.xcodeproj \
  -scheme SubTimer \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -only-testing:SubTimerTests
```

### Run a single test

```bash
xcodebuild test \
  -project SubTimer.xcodeproj \
  -scheme SubTimer \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -only-testing:SubTimerTests/YourTestClass/testYourMethod
```

### Run on macOS instead of a simulator

Faster since there's no simulator boot time:

```bash
xcodebuild test \
  -project SubTimer.xcodeproj \
  -scheme SubTimer \
  -destination 'platform=macOS'
```

### Listing available simulators

Swap `name=iPhone 17` for any simulator installed on your machine:

```bash
xcodebuild -showdestinations -project SubTimer.xcodeproj -scheme SubTimer
```

### Prettier output (optional)

If you have [`xcbeautify`](https://github.com/cpisciotta/xcbeautify) or
`xcpretty` installed, pipe the output through it:

```bash
xcodebuild test \
  -project SubTimer.xcodeproj \
  -scheme SubTimer \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  | xcbeautify
```

### Test plan

Tests for the `SubTimer` scheme are driven by an explicit test plan,
[`SubTimer.xctestplan`](./SubTimer.xctestplan), which lists `SubTimerTests`
and `SubTimerUITests` as test targets. The scheme's `TestAction` references
this file directly (`<TestPlans><TestPlanReference reference="container:SubTimer.xctestplan" .../></TestPlans>`)
instead of relying on Xcode's "autocreated" test plan.

This matters because `shouldAutocreateTestPlan="YES"` (the default) manages
tests through an **in-memory** plan that Xcode regenerates whenever it opens
or edits the scheme — any test targets added by hand via
**Edit Scheme… ▸ Test** or by editing `<Testables>` directly in the
`.xcscheme` XML get silently dropped the next time Xcode touches the file.
Using a real, version-controlled `.xctestplan` avoids that.

A second test plan, [`SubTimerCI.xctestplan`](./SubTimerCI.xctestplan), is
attached to the same scheme as a non-default entry and is what CI passes via
`-testPlan SubTimerCI`. It lists the same two test targets as the default
plan. The only reason it exists separately is so that an individually-flaky
UI test can be added to its `SubTimerUITests` entry's `skippedTests` array
without touching the CI workflow YAML and without affecting local runs
(which use the default `SubTimer.xctestplan`, where nothing is skipped).
Leave `skippedTests` empty until a specific test actually proves flaky in
CI — don't pre-populate it speculatively.

### Troubleshooting

**`xcodebuild: error: Scheme SubTimer is not currently configured for the test action.`**

This means the scheme's `TestAction` has lost its test plan reference (or an
autocreated plan with 0 test targets got substituted in). Check
`SubTimer.xcodeproj/xcshareddata/xcschemes/SubTimer.xcscheme`:

- If `<TestAction>` has `shouldAutocreateTestPlan="YES"` and no `<TestPlans>`
  block, Xcode is relying on its fragile autocreated plan again.
- Fix it by pointing `TestAction` at `SubTimer.xctestplan` instead:

  ```xml
  <TestAction ... >
     <TestPlans>
        <TestPlanReference
           reference = "container:SubTimer.xctestplan"
           default = "YES">
        </TestPlanReference>
     </TestPlans>
  </TestAction>
  ```

- In Xcode's UI this is equivalent to **Edit Scheme… ▸ Test**, confirming
  `SubTimer.xctestplan` is listed under **Test Plans** and marked
  **Default**, rather than an entry labeled "(Autocreated)".
- Commit the updated `.xcscheme` and the `.xctestplan` file so the fix
  survives future edits made through Xcode's UI.

## Software factory

Four GitHub Actions workflows hand issues and pull requests to Claude Code
agents. Each one runs a [Sandcastle](https://www.npmjs.com/package/@ai-hero/sandcastle)
script from `.sandcastle/agent-workflows/`. That and the agents' own tooling
are the only reason this repo has a `package.json` (see ADR-0014).

| Label | On | Workflow | What happens |
| --- | --- | --- | --- |
| `agent:explore` | issue | `agent-explore.yml` | Reads every issue with the label as one batch, posts findings on each, and closes duplicates. Read-only. Twice a day it also sweeps up `needs-triage` issues a collaborator wrote (ADR-0018). A collaborator's issue with nothing left to settle gets `agent:implement` as well (ADR-0023). |
| `agent:implement` | issue | `agent-implement.yml` | Builds the ticket on macOS, opens a draft PR, and hands it to review by adding `agent:review`. |
| `agent:review` | PR | `agent-review.yml` | Added by the implement workflows to each PR they open, or by hand. Reviews the PR against `CODING_STANDARDS.md` and the issue it closes, commits fixes, answers and resolves the open threads, leaves inline comments, and marks it ready. |
| `agent:implement-spec` | issue | `agent-implement-spec.yml` | Splits a spec into a queue of `spec:<n>` tickets, then builds them one at a time, handing each PR to review. |

The workflows set `agent:in-progress` while they run, `agent:blocked` when a
run fails (re-add the trigger label to retry; for an issue the explore
schedule swept up, add `agent:explore`; when an implement run failed after
opening its PR, add `agent:review` to the PR instead, so it isn't built twice), and `agent:queued` on spec tickets
waiting their turn. Explore takes `needs-triage` off an issue it has
explored. When GitHub finds no macOS runner for an
implement or review run, the workflow puts the trigger label back on to
retry, at most twice in two hours (ADR-0015).

The factory chains itself from issue to reviewed PR (ADR-0023). When explore
finds nothing left to settle on an issue a collaborator wrote, it adds
`agent:implement` next to `ready-for-agent`; an issue anyone else wrote stops
at `ready-for-agent`. Implement hands its PR to `agent:review`. Merging stays
yours. To stop the chain, run `gh workflow disable agent-implement.yml`.

The workflows need two repository secrets:

- `CLAUDE_CODE_OAUTH_TOKEN`: from `claude setup-token`.
- `FACTORY_PAT`: a fine-grained personal access token on this repository
  with Issues, Pull requests, Contents and Actions set to read/write.
  Leave Workflows off: without it the factory can't push a workflow file
  (ADR-0020).

The agents commit through `scripts/git-hooks/pre-commit` and run
`scripts/check.sh` before they finish, with the SwiftLint version CI pins.
Only the jobs that build run on macOS; ADR-0015 explains which and why.
Explore and the spec decomposer run in a Bubblewrap sandbox; the agents
that build with Xcode can't yet (ADR-0021). Each workflow file's header
comment explains its trigger, its tokens and where it runs.

### Who can reach the agents

Only a collaborator's words reach an agent: issues a collaborator wrote or
labelled, comments from people with write access, and labels only a
collaborator can apply. The agents that build run unsandboxed on the same
machine as the steps that hold `FACTORY_PAT`, so this rule is what keeps
the token safe (ADR-0020). `scripts/check-factory-invariants.rb` fails CI
when a change loosens it. Read ADR-0020 before changing that script, adding
a collaborator, or widening what the explore sweep picks up.

### When a ticket can't be built as decided

When a ticket decided something the code or the ticket itself rules out, the
implementer builds the rest and posts the question as a review thread,
tagged `[Factory:Implementer] **Needs a decision.**`. `main` requires every
thread resolved before a merge, so the PR waits for you. `agent:review`
answers open threads, and resolves a decision thread only when it can build
the requirement as decided. A choice between options stays yours. Work the
threads with `/address-pr-feedback`. Every factory comment carries a
`[Factory:<role>]` tag, because `FACTORY_PAT` posts as you (ADR-0022).

### Changing a workflow

`FACTORY_PAT` can't push files under `.github/workflows/`, so a workflow
change always gets read by a person before it runs. Change one yourself the
usual way, with your own `gh` login. When an agent needs one:

1. The implementer writes the change to a patch instead of committing it.
   The workflow posts the patch on the PR as a review thread marked
   `<!-- factory:workflow-patch -->`, so the PR can't merge until the thread
   is resolved, and adds `next:human-task` to the PR and the ticket.
2. `agent:review` reviews the patch with the rest of the PR. It can't
   change the patch; its verdict lists what should change.
3. Before merging, apply the patch on the PR's branch. The
   `apply-workflow-patch` skill does this with you. By hand:

   ```bash
   gh pr checkout <pr>
   # Save the patch from the comment (between the four-backtick diff fence) to a file
   git apply --check workflow.patch
   git apply workflow.patch
   ./scripts/check-factory-invariants.rb
   git add .github
   git commit -m "ci: apply the workflow change from #<pr>"
   git push
   ```

4. CI runs again with the new workflow. Resolve the patch's thread, take
   `next:human-task` off the PR and the ticket, and merge.

Apply it before merging, not after: a merged PR without its workflow change
leaves docs on `main` that describe something that doesn't run (#158).

A new UI test class is a workflow change too, because it joins a shard in
`ci.yml`. Its PR fails the UI-shard check until the patch is applied.
