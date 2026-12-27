# A decided requirement the implementer can't build becomes a review thread

Sometimes a ticket decides something the implementer can't build as written, because it contradicts the code or itself. Until now the implementer put it under "Left out, on purpose" in the PR body, and the PR went through the review and toward a merge as if it were complete. #157 dropped "/max" because `ContentState` was to stay unchanged. #161 skipped per-Stint Overtime in the Live Activity, which the #137 grilling had decided, because `ContentState` can't carry it. Neither PR made a person answer the question.

## Decision

- **The implementer builds the rest, and writes each decision it can't make to `/tmp/needs-decision.json`**: the file and line it's about, what was decided, what stops it, and the options with a recommendation.
- **The implement workflows post each one as a review thread** tagged `[Factory:Implementer] **Needs a decision.**`, and list them under `## Needs a decision` in the PR body. `main` requires every conversation to be resolved before a merge, so the PR can't go in until someone resolves the thread. The block comes from branch protection, not from a prompt. There's no `next:decide` label: nothing would clear it, and the thread is the one record.
- **The review answers the PR's open threads**, the maintainer's included, a collaborator's only. It fixes what a thread asks under the same rules as its own findings, replies, and resolves the threads it finished. It resolves a decision thread only when it built the requirement as decided, without choosing between options. A decision that needs a choice gets the review's recommendation and stays open for the maintainer.
- **Every comment the factory posts is tagged** `[Factory:Implementer]` or `[Factory:Reviewer]` and carries `<!-- factory:author=<role> -->`. `FACTORY_PAT` posts as the maintainer, so without the tag neither a person nor the `address-pr-feedback` skill could tell an agent's comment from the maintainer's.

## Why the review may read the implementer's words

`agent-review.yml` keeps the review out of the build run's context, so an implementer that argued itself into a shortcut can't argue the review into it too. A decision thread is the exception. It's a claim posted on the PR, where a person reads it too, not a transcript, and the review checks it against the code rather than taking it on trust. That's the reason it may resolve a decision thread only by building the requirement.

## Consequences

- The spec chain still closes a ticket once its PR opens, so a ticket that depends on it can be built before the decision is made. #169 is about that ordering.
- A rejected review push leaves every thread open: the fixes a reply names are on the fallback branch.
- `scripts/check-factory-invariants.rb` counts a GraphQL `reviewThreads(...)` query as a read of comments, so the threads keep the collaborator filter.
