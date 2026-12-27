# Agents run sandboxed unless they need Xcode

Sandcastle runs each factory agent through a sandbox provider. Until #158's retro, every script passed `noSandbox()`: the agent ran as the runner's own user, with the runner's environment, filesystem and home directory.

That matters because the steps after the agent hold `FACTORY_PAT`. An unsandboxed agent can write to files every later step reads. `$GITHUB_PATH` is one example: a directory added there goes in front of `PATH` for every later step, so a fake `git` there would run inside "Push" with the token in its environment.

## Decision

**Explore and implement-spec's decompose step run in Sandcastle's Bubblewrap sandbox (`bwrap()`).** Both run on Ubuntu, only read, and don't build. Bubblewrap needs no image: the agent gets the host's system dirs and toolchain read-only, the checkout at its own path, a private `/tmp` and home, and only the environment variables Sandcastle passes in. `$GITHUB_PATH`, `$GITHUB_ENV` and the runner's other files are out of reach. Each agent's input folder is mounted read-only: explore's batch at `/tmp/explore`, decompose's spec at `/tmp/spec`. The workflows install `bubblewrap` and allow unprivileged user namespaces, which Ubuntu 24.04's AppArmor blocks by default. If Bubblewrap can't start, Sandcastle fails the run rather than falling back to no sandbox.

**Implement, review and implement-spec's build step stay unsandboxed.** They build the app and run its tests with Xcode and the iOS simulator on macOS:
- Docker and the other image-based providers run Linux, which has no Xcode.
- Sandcastle's Seatbelt provider (`seatbelt()`, macOS `sandbox-exec`) is untested here. CoreSimulator boots simulators through launchd services outside the agent's process tree, and DerivedData, the simulator's data and Xcode's caches all live outside the checkout.

For these jobs the defence is ADR-0020: only collaborators reach the agent, and `FACTORY_PAT` can't push workflow files.

`scripts/check-factory-invariants.rb` fails CI when a script under `.sandcastle/agent-workflows/` uses `noSandbox()` without being on its list of scripts that need Xcode.

## Consequences

- A sandboxed agent that needs another host path, outside the checkout and its input folder, has to mount it in its script.
- The first sandboxed explore and decompose runs are the test that Bubblewrap starts on the hosted runner. Nothing local can show it: the maintainer's machine is macOS.

Revisit by trying `seatbelt()` on the implement job, with DerivedData and the simulator's paths mounted. If `scripts/check.sh` passes inside it, move the macOS agents over and revisit ADR-0020.
