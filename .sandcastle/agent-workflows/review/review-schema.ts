import { z } from "zod/v4";

// The findings the review left unfixed, and its answers to the PR's open
// threads. The workflow posts each finding as an inline comment on its file
// and line, and each answer as a reply on its thread.
export const reviewSchema = z
  .strictObject({
    comments: z
      .array(
        z.strictObject({
          path: z
            .string()
            .min(1)
            .describe("The file, relative to the repository root."),
          line: z
            .number()
            .int()
            .positive()
            .describe(
              "A line in the file as it is now, inside a hunk of the diff against the base. A comment outside the hunks is dropped."
            ),
          body: z
            .string()
            .min(1)
            .describe(
              "The finding, in Markdown: the rule or spec line it breaks, and what to do instead."
            ),
        })
      )
      .describe("One entry per finding you left unfixed. Empty is fine."),
    threads: z
      .array(
        z.strictObject({
          id: z
            .string()
            .min(1)
            .describe("The thread's id, from /tmp/review-threads.json."),
          reply: z
            .string()
            .min(1)
            .describe(
              "Your reply, in Markdown: what you did about it, with the commit, or what a person still has to answer."
            ),
          resolve: z
            .boolean()
            .describe(
              "True only when the thread's ask is done. A thread that still needs a person stays open."
            ),
        })
      )
      .describe(
        "One entry per open thread you have something new to say on. Leave out a thread when nothing changed since the last reply."
      ),
  })
  .describe("The review's inline comments and its answers to open threads.");
