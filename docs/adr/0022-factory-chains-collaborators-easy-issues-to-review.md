# The factory chains a collaborator's easy issue from explore to review

Until #165 the factory stopped for a person twice before the merge. After explore, a collaborator had to read the findings and label `agent:implement`. After implement, they had to label the draft PR `agent:review`. The spec path (`agent-implement-spec.yml`) already skipped the second stop. #165 compared the factory with the course's "chain the factory from a filed issue to a reviewed PR" step and kept two of its changes.

## Decision

- **Implement hands its PR to review.** `agent-implement.yml` labels its own PR `agent:review` with `FACTORY_PAT`, the same step as the spec path. The step has no `|| true`: if it fails, the run goes red, and the report says to add `agent:review` to the PR rather than build the ticket again.
- **Explore starts implement on an easy issue a collaborator wrote.** When explore finds nothing left to settle (an empty `next_actions`), apply adds `agent:implement` next to `ready-for-agent`, but only when the issue's `author_association` is OWNER, MEMBER or COLLABORATOR. An issue anyone else wrote stops at `ready-for-agent`, even when a collaborator labelled it `agent:explore`.
- **The bar for an empty `next_actions` goes up.** The explore prompt says to leave it empty only when the maintainer would be happy for the PR to land without reading the plan first. A one-way door is never empty.
- **The merge stays human.** Review marks the PR ready, and a person merges it behind the `CI` gate (ADR-0013).
- **`scripts/check-factory-invariants.rb` guards the author check.** A workflow step that adds `agent:implement` without an `author_association` filter fails CI.

## Why the author, not the `agent:explore` label

Before this, `agent:implement` was the approval to build: a label only a collaborator can apply, and the implementer runs unsandboxed on a runner whose later steps hold `FACTORY_PAT` (ADR-0020, ADR-0021). With the chain, explore applies that label itself, so something else has to stand in for the approval. A collaborator's `agent:explore` on an outsider's issue means "read this", not "build this": the words the implementer would build from are still the outsider's. Filtering on the author keeps the rule ADR-0018 set for the sweep: only a collaborator's words reach an agent unless a collaborator approves them. The sweep only picks up collaborators' issues, so every swept issue with nothing to settle chains.

## No concurrency cap, and no kill switch

`agent-implement.yml`'s concurrency group is per issue, so a batch with N easy issues starts N macOS jobs at once, competing with CI's shards for about 5 runners (ADR-0015). A batch rarely yields more than one or two, so there is no cap yet. Add one when CI's jobs queue behind factory jobs, or when more runs are cancelled for want of a runner (#119). Use the spec path's pattern, `agent:queued` plus a `chain` job that starts the next one: a shared concurrency group would cancel pending runs, because GitHub keeps only one pending run per group.

There is no pause label or variable. In an emergency, run `gh workflow disable agent-implement.yml`; explore still posts findings and `ready-for-agent`, and the labels it adds start nothing until the workflow is enabled again.

## Consequences

- A collaborator's issue with nothing to settle goes from filed to a reviewed, ready PR with no one touching it. The first person to read the code is the one who merges it.
- Explore's judgment now decides whether a macOS build starts. A wrong empty `next_actions` costs one implement and one review run, and a PR to close.
- The `agent:implement` label is no longer only a person's approval. The header of `agent-implement.yml` says so.

Revisit if outsiders' issues should chain, if CI starts queueing behind factory runs, or if explore's empty `next_actions` turn out wrong often enough that the stop after explore should come back.
