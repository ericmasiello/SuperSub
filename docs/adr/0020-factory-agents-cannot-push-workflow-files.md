# Factory agents can't push workflow files

The factory's agents run with no sandbox on the macOS jobs (ADR-0021), on the same machine as the steps that hold `FACTORY_PAT`. Keeping the token out of the agent's environment is tidiness, not a wall. What keeps the factory safe is who can reach the agent: only a collaborator's issues, comments and labels get in (ADR-0018 kept that true for the explore sweep).

Until #158, `FACTORY_PAT` could also write `.github/workflows/`. Only the prompts said "Leave `.github/` untouched". That mattered because a `pull_request` workflow runs the PR branch's copy of its YAML, with every repository secret. A workflow file an agent pushed would run on the next push or label, before anyone read it:

- a changed `ci.yml` could skip the tests that guard `main`;
- a changed `agent-review.yml` would change the review of the same PR;
- any changed workflow could read `FACTORY_PAT`, `CLAUDE_CODE_OAUTH_TOKEN` and `PROJECT_SYNC_PAT`.

The collaborator-only rule makes that unlikely today, but it holds only while nobody loosens it. A wider sweep or a casually added collaborator would remove the only thing standing between an issue's text and the factory's secrets.

## Decision

- **`FACTORY_PAT` has no Workflows permission.** GitHub rejects any push from it that adds or changes a file under `.github/workflows/`, whatever an agent was told.
- **An agent writes a `.github/` change to `/tmp/github.patch` instead of committing it.** The implement workflows post the patch on the PR as a review thread marked `<!-- factory:workflow-patch -->`, and add `next:human-task` to the PR and the ticket. A thread, not a plain comment, so main's branch protection holds the merge until the maintainer applies the patch and resolves it, the same as a decision the agent couldn't make (ADR-0022). `agent:review` reads the patch but never resolves its thread. `agent:review` reviews the patch with the rest of the PR.
- **The maintainer applies the patch on the PR's branch before merging**, with their own credentials, using the `apply-workflow-patch` skill. README's "Changing a workflow" has the steps. The docs and the workflow change land together, unlike #158, whose docs described a schedule that wasn't on the branch.
- **`scripts/check-factory-invariants.rb` guards the trust boundary in CI.** It fails when a factory workflow loses its collaborator filter, gains a trigger that lets other people in, or hands a token to an agent step, or when an agent script on a job that doesn't need macOS runs unsandboxed. Changing the trust model means changing that script on purpose.

## Why not run `agent-review.yml` from `main`

`pull_request_target` would run the base branch's YAML. GitHub blocks that trigger on public repositories by default (#145), and it would give a fork's PR the secrets. With the permission gone, an agent's branch can't carry a changed `agent-review.yml`, so the copy that runs is one a person wrote.

## Consequences

- A new UI test class can no longer be added to a shard in `ci.yml` by an agent. It goes in the patch. `CODING_STANDARDS.md` already prefers adding tests to an existing class.
- A workflow change made through the factory takes one manual step, in exchange for being read before it runs.
- An agent that commits under `.github/` anyway fails its run at "Check the agent committed", which names this ADR, before the push is rejected.

Revisit if the macOS agents get a sandbox that keeps them away from the token steps (ADR-0021).
