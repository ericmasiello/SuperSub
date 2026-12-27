import * as path from "node:path";
import * as sandcastle from "@ai-hero/sandcastle";
import { bwrap } from "@ai-hero/sandcastle/sandboxes/bwrap";
import { agentIdleTimeoutSeconds, claudeAgent, writeJson } from "../shared/common";
import { extractionPrompt } from "../shared/extraction-prompt";
import { runWithExtraction } from "../shared/run-with-extraction";
import { specDecompositionSchema } from "./decomposition-schema";

// This loop writes tickets, not code, and the workflow step after this one is
// what actually creates them. It needs no Xcode, so it runs in Bubblewrap,
// out of reach of the runner's files and environment (ADR-0021). The
// sandbox's `/tmp` is private, so the spec is mounted in, read-only.
const result = await runWithExtraction({
  name: "decompose",
  agent: claudeAgent(),
  idleTimeoutSeconds: agentIdleTimeoutSeconds,
  sandbox: bwrap({
    mounts: [{ hostPath: "/tmp/spec", sandboxPath: "/tmp/spec", readonly: true }],
  }),
  logging: { type: "stdout" },
  promptFile: path.join(import.meta.dirname, "decompose-prompt.md"),
  output: sandcastle.Output.object({
    tag: "queue",
    schema: specDecompositionSchema,
  }),
  extractionPrompt: extractionPrompt("queue", specDecompositionSchema),
});

writeJson("queue.json", result.output);
