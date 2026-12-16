// The thin entry: this repo's AFK loop. No logic of its own; the loop, the handlers and their
// prompts come from the pinned kastellan release (docs/adr/0013). Models and iteration
// budgets per pipeline are in pipelines.yaml beside this file.
//
//   npm run sandcastle [-- [--pipelines a,b] [--run-dir <dir>]]
//
// runElsewhere runs the loop in a clone at the run directory when one is set (flag,
// KASTELLAN_RUN_DIR or .sandcastle/.kastellan.env), and in place otherwise.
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
}));
