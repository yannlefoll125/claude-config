// The thin entry: this repo's AFK loop. No logic of its own; the loop, the handlers and their
// prompts come from the pinned kastellan release (docs/adr/0013). Models and iteration
// budgets per pipeline are in pipelines.yaml beside this file.
//
//   npm run sandcastle [-- --pipelines a,b]
import { bwrap } from "@ai-hero/sandcastle/sandboxes/bwrap";
import { startLoop, taskHandler, documentationHandler } from "@ylefoll/kastellan";

await startLoop({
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
});
