import * as path from "node:path";
import * as sandcastle from "@ai-hero/sandcastle";
import { bwrap } from "@ai-hero/sandcastle/sandboxes/bwrap";
import { agentIdleTimeoutSeconds, claudeAgent, writeJson } from "../shared/common";
import { extractionPrompt } from "../shared/extraction-prompt";
import { runWithExtraction } from "../shared/run-with-extraction";
import { explorePlanSchema } from "./plan-schema";

// Explore only reads and needs no Xcode, so it runs in Bubblewrap: the
// runner's files and environment, `$GITHUB_PATH` included, are out of its
// reach (ADR-0021). The sandbox's `/tmp` is private, so the batch the
// workflow wrote is mounted in, read-only.
const result = await runWithExtraction({
  name: "explore",
  agent: claudeAgent(),
  idleTimeoutSeconds: agentIdleTimeoutSeconds,
  sandbox: bwrap({
    mounts: [{ hostPath: "/tmp/explore", sandboxPath: "/tmp/explore", readonly: true }],
  }),
  logging: { type: "stdout" },
  promptFile: path.join(import.meta.dirname, "prompt.md"),
  output: sandcastle.Output.object({ tag: "plan", schema: explorePlanSchema }),
  extractionPrompt: extractionPrompt("plan", explorePlanSchema),
});

writeJson("plan.json", result.output);
