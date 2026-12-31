# Triage Labels

The skills speak in terms of five canonical triage roles. This file maps those roles to the actual label strings used in this repo's issue tracker.

| Label in mattpocock/skills | Label in our tracker | Meaning                                  |
| -------------------------- | -------------------- | ---------------------------------------- |
| `needs-triage`             | `needs-triage`       | Maintainer needs to evaluate this issue  |
| `needs-info`               | `needs-info`         | Waiting on reporter for more information |
| `ready-for-agent`          | `ready-for-agent`    | Fully specified, ready for an AFK agent  |
| `ready-for-human`          | `ready-for-human`    | Requires human implementation            |
| `wontfix`                  | `wontfix`            | Will not be actioned                     |

When a skill mentions a role (e.g. "apply the AFK-ready triage label"), use the corresponding label string from this table.

Edit the right-hand column to match whatever vocabulary you actually use.

## `needs-triage` and the explore schedule

Twice a day the explore workflow adds to its batch the open `needs-triage` issues a collaborator (OWNER, MEMBER or COLLABORATOR) wrote; [ADR-0018](../adr/0018-explore-sweeps-collaborators-needs-triage-issues.md) has the schedule and which labels keep an issue out. Explore takes `needs-triage` off every issue it posts findings on, so an issue is explored once. To explore it again, or to retry one that failed (`agent:blocked`), label it `agent:explore`. Nothing adds `needs-triage` automatically: add it by hand. An issue someone without write access opened is never swept up; it reaches the agent only when a collaborator labels it `agent:explore`.

## Next-action labels

A `next:*` label says what the maintainer does next with a ticket, so the issue list shows it without opening the ticket. The explore workflow (`.github/workflows/agent-explore.yml`) applies them from its plan. The implement workflows add `next:human-task` to the PR and the ticket when a PR carries a workflow change for the maintainer to apply ([ADR-0020](../adr/0020-factory-agents-cannot-push-workflow-files.md)). A ticket can carry several, in no order; the explore comment's open questions give the order.

| Label             | Meaning                                                                    | Cleared by                                         |
| ----------------- | -------------------------------------------------------------------------- | -------------------------------------------------- |
| `next:grill`      | Open design questions need an interview session                            | The grilling session (`/grill-with-docs`)          |
| `next:decide`     | The options are set out; the maintainer picks                              | `/next-action`, once the decisions are posted      |
| `next:design`     | Needs mockups or Stitch work before it can be built                        | The session that finishes the design               |
| `next:split`      | Too big for one ticket; break it into sub-issues                           | The splitting session (`/to-tickets-ericmasiello`) |
| `next:wait`       | Waiting on time or data. The comment's `Waiting on:` line says what        | `/next-action`, once the condition is met          |
| `next:human-task` | A step only the maintainer can take (hardware, secrets, branch protection, a workflow patch) | `/next-action`, once the maintainer confirms it    |

- Every `next:*` label except `next:wait` means the ticket waits on a human. `needs-a-human` stays the factory's general "stopped here" flag; `next:*` says why.
- A ticket with any `next:*` label is not `ready-for-agent`. When explore finds nothing left to settle, it applies `ready-for-agent` instead, and on an issue a collaborator (OWNER, MEMBER or COLLABORATOR) wrote it adds `agent:implement` too, so the implementer builds it (ADR-0023).
- **When you finish the action a `next:*` label names, remove that label**, and add what comes next: another `next:*` label, `ready-for-agent`, or nothing. This holds in any session, whichever skill it ran.
- `/next-action <issue>` is the entry point when you don't know what to do with a ticket: it reads the labels and either does the action with you or hands it to the right skill.
