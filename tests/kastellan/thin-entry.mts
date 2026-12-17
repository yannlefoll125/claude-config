// Typecheck target only (never run): the thin entry this repo will run. No logic of its own.
import { bwrap } from "@ai-hero/sandcastle/sandboxes/bwrap";
import { runElsewhere, startLoop, taskHandler, documentationHandler } from "@ylefoll/kastellan";

await runElsewhere(() => startLoop({
  handlers: [taskHandler, documentationHandler],
  sandbox: bwrap(),
  worktree: {
    hooks: { sandbox: { onSandboxReady: [{ command: "npm install" }] } },
    copyToWorktree: ["node_modules"],
  },
  plannerModel: "claude-fable-5",
  mergerModel: "claude-sonnet-5-5",
  reconcilerModel: "claude-sonnet-5-5",
  maxCycles: 100,
  maxParallelSandboxes: 3,
}));
