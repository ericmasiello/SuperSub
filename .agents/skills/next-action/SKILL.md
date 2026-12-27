---
name: next-action
description: "Work through a ticket's `next:*` labels (decide, wait, human-task, grill, split, design) with the maintainer, then clear them. Use when the user asks what to do next with an issue, says \"next action on #N\", or wants to work a `next:` label."
---

The `next:*` labels are defined in `docs/agents/triage-labels.md`. Read it first.

## 1. Read the ticket

Run `gh issue view <n> --json title,labels,comments` and find the latest explore comment: the one ending in "Explored. Next: …". Its open questions give the order the actions go in. With no issue number, list the open issues that have a `next:*` label and let the user pick one.

Done when you know the ticket's `next:*` labels and their order.

## 2. Take the first action

Work one label at a time, in the comment's order.

- **`next:decide`**: take each decision from "Decisions for the maintainer", with its options and the comment's recommendation. Ask them in rounds the way the `grilling` skill does: every decision with its prerequisites settled goes in the same round, numbered, each with a recommended answer. Once all are answered, post a `## Decisions` comment on the ticket, one line per decision: the choice and its reason.
- **`next:wait`**: find the `Waiting on:` line and check it yourself: `gh run list`, `gh api` for job timings, the issues or PRs it names. Report each measurement against the condition. When it isn't met, say what is still missing, leave the label on, and stop.
- **`next:human-task`**: when the ticket's PR has a `<!-- factory:workflow-patch -->` comment, the task is applying it: run the `apply-workflow-patch` skill. Otherwise, turn the task into a checklist of steps only the user can take. Give each command as a `bash` block the user runs; use the `wizard` skill for a multi-step flow through a dashboard or a purchase. Wait for the user to confirm every step is done.
- **`next:grill`**: run `/grill-with-docs` on the ticket's open questions.
- **`next:split`**: run `/to-tickets-ericmasiello` with the ticket as its source.
- **`next:design`**: the design work happens in Stitch. Point the user at the screens it touches and wait for them to say the design is settled.

Done when the action's outcome is on the ticket as a comment: the decisions, the measurements, the confirmed steps, the grilling summary, the sub-issues, or the link to the design.

## 3. Clear the label

Ask the user to confirm the action is done, then:

```bash
gh issue edit <n> --remove-label "next:<action>"
```

Propose what comes next, with your reason: another `next:*` label the outcome uncovered, `ready-for-agent` when nothing is left to settle, or nothing. Apply it once the user agrees. When more `next:*` labels remain, return to step 2.

Done when the ticket's labels match what is left to do.
