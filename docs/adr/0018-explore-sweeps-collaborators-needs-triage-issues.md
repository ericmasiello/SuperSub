# Explore sweeps collaborators' `needs-triage` issues twice a day

Until #142, an issue reached the explore agent only when a collaborator labelled it `agent:explore`. That label was the factory's only check on who wrote what the agent reads. The repo is public, and the agent runs without a sandbox on a runner whose later jobs hold `FACTORY_PAT` (see the header of `agent-implement.yml`).

`agent-explore.yml` now also runs on a schedule, `17 5,17 * * *`. A scheduled run's batch is:

- every open `agent:explore` issue, as on a label run, so a label event GitHub dropped isn't lost; and
- every open `needs-triage` issue **written by an OWNER, MEMBER or COLLABORATOR**, without an `agent:in-progress`, `agent:blocked`, `next:*` or `ready-for-agent` label.

The batch stays capped at 100. Apply removes `needs-triage` from every issue it posts findings on, duplicates included, so the schedule explores an issue once. `agent:in-progress` and `agent:blocked` keep a running or failed issue out of the sweep, so a failure isn't retried every tick.

## Why the author filter

Without a label, the author is the only check left. Filtering on `author_association` keeps the rule from before: only a collaborator's words reach the agent unless a collaborator approves them. An outsider's `needs-triage` issue still needs a collaborator's `agent:explore` label. `gh issue list` doesn't return the author association, so the workflow lists the candidates with `gh api .../issues` and drops pull requests.

The explore prompt no longer says the issues were hand-checked by a human. A swept issue was written by a collaborator but not individually approved.

## Why twice a day at :17

Often enough that a ticket filed in the morning has findings by the evening, and rarely enough that each Opus run explores a batch rather than one issue. `:17` avoids the top of the hour, when GitHub's scheduled runs are most often late (ADR-0015). A tick with nothing to explore stops after listing the batch.

The same author filter decides which explored issues chain into implement on their own (ADR-0023).

Revisit if outsiders' issues should be swept too. That would need the prompt and the `agent-implement.yml` header rewritten to treat every issue as untrusted.
