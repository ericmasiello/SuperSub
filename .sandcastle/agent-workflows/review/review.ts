import { execFileSync } from "node:child_process";
import * as fs from "node:fs";
import * as path from "node:path";
import * as sandcastle from "@ai-hero/sandcastle";
import { noSandbox } from "@ai-hero/sandcastle/sandboxes/no-sandbox";
import type { z } from "zod/v4";
import { agentIdleTimeoutSeconds, claudeAgent, outputDir, required, writeJson } from "../shared/common";
import { extractionPrompt } from "../shared/extraction-prompt";
import { runWithExtraction } from "../shared/run-with-extraction";
import { diffLines } from "./diff-lines";
import { reviewSchema } from "./review-schema";

const BASE_REF = required("BASE_REF");
// The workflow's copy of the PR's open threads, taken before the agent ran.
const THREADS_FILE = path.join(outputDir(), "open-threads.json");

// The agent fixes and commits, writes the verdict file, and hands back the
// findings it left and its answers to the PR's open threads. The workflow
// pushes the commits, posts the verdict, the inline comments and the
// replies, resolves the threads the agent finished, and marks the PR ready.
const result = await runWithExtraction({
  name: "review",
  agent: claudeAgent(),
  idleTimeoutSeconds: agentIdleTimeoutSeconds,
  sandbox: noSandbox(),
  logging: { type: "stdout" },
  promptFile: path.join(import.meta.dirname, "prompt.md"),
  promptArgs: {
    PR_NUMBER: required("PR_NUMBER"),
    BRANCH: required("BRANCH"),
    BASE_REF,
  },
  output: sandcastle.Output.object({ tag: "comments", schema: reviewSchema }),
  extractionPrompt: extractionPrompt("comments", reviewSchema),
});

const git = (...args: string[]): string =>
  execFileSync("git", args, { encoding: "utf8", maxBuffer: 64 * 1024 * 1024 });

// Every comment the factory posts says which agent wrote it. FACTORY_PAT posts
// as the maintainer, so without the tag a person (or the address-pr-feedback
// skill) would take it for the maintainer's own.
const tag = (body: string): string =>
  `[Factory:Reviewer] ${body}\n\n<!-- factory:author=reviewer -->`;

// The diff after the agent's commits: the comments land on that.
const hunks = diffLines(git("diff", `origin/${BASE_REF}...HEAD`));
const { comments: found, threads: answers }: z.infer<typeof reviewSchema> = result.output;
const comments = found.filter(({ path: file, line }) => {
  if (hunks.get(file)?.has(line)) return true;
  console.error(`Dropping the comment on ${file}:${line}: not in the diff.`);
  return false;
});

// The request body for POST /repos/{owner}/{repo}/pulls/{n}/reviews.
writeJson("review-comments.json", {
  commit_id: git("rev-parse", "HEAD").trim(),
  event: "COMMENT",
  body: tag("The findings this review left for you, on their lines. The verdict is in its own comment."),
  comments: comments.map((comment) => ({ ...comment, body: tag(comment.body), side: "RIGHT" })),
});

// Only the threads the workflow handed the agent: an id it made up, or one
// from a thread a stranger opened, gets no reply and is never resolved.
const open = new Set(
  (JSON.parse(fs.readFileSync(THREADS_FILE, "utf8")) as { id: string }[]).map(({ id }) => id)
);
writeJson(
  "review-replies.json",
  answers.flatMap(({ id, reply, resolve }) => {
    if (open.has(id)) return [{ id, body: tag(reply), resolve }];
    console.error(`Dropping the reply to thread ${id}: not one of the PR's open threads.`);
    return [];
  })
);
