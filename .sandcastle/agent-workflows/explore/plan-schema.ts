import { z } from "zod/v4";

// The next-action labels, without their `next:` prefix. Defined in
// docs/agents/triage-labels.md. The apply job's check repeats this list.
export const NEXT_ACTIONS = [
  "grill",
  "decide",
  "design",
  "split",
  "wait",
  "human-task",
] as const;

// The plan the explore run hands back. The apply job in agent-explore.yml
// checks the whole plan, then does what it says.
export const explorePlanSchema = z
  .strictObject({
    issues: z
      .array(
        z.strictObject({
          number: z.number().int().describe("The issue this entry is for."),
          duplicate_of: z
            .number()
            .int()
            .optional()
            .describe(
              "Only on a duplicate: the oldest issue in the batch it duplicates. That issue survives. Leave it out when this issue survives."
            ),
          comment: z
            .string()
            .min(1)
            .describe("The Markdown comment to post on the issue, as-is."),
          next_actions: z
            .array(z.enum(NEXT_ACTIONS))
            .optional()
            .describe(
              "Only on a survivor: what the maintainer does next, unordered. Each becomes a `next:<action>` label. An empty list means nothing is left to settle, and the issue gets `ready-for-agent`; a collaborator's issue then goes straight to the implementer. Never empty on a one-way door. Leave it out on a duplicate."
            ),
        })
      )
      .describe("One entry per issue in the batch. Every issue exactly once."),
  })
  .describe("The explore plan.");
