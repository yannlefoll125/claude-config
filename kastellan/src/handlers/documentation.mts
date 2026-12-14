// The `documentation` handler: all documentation tickets of a cycle run one after another in one
// sandbox on one shared branch, then the branch gets one review. No escalation, no Documenter leg.
import { z } from "zod";
import { shippedPrompt, type Handler, type PlannedTicket } from "../loop.mts";

/** The shared branch: fixed and owned by this handler; the planner's branch names are ignored. */
export const DOCUMENTATION_BRANCH = "sandcastle/documentation";

export const documentationSettings = z.object({
  implement: z.object({ model: z.string(), maxIterations: z.number().int().positive() }),
  review: z.object({ model: z.string() }),
});

export const documentationHandler: Handler = {
  name: "documentation",
  settings: documentationSettings,
  legs: {
    implement: shippedPrompt("documentation-implement-prompt.md"),
    review: shippedPrompt("documentation-review-prompt.md"),
  },
  run: async (tickets: PlannedTicket[], ctx, rawSettings, prompts = {}) => {
    const settings = documentationSettings.parse(rawSettings);
    const branch = DOCUMENTATION_BRANCH;
    const sandbox = await ctx.createSandbox({
      branch, sandbox: ctx.sandbox, hooks: ctx.worktree.hooks, copyToWorktree: ctx.worktree.copyToWorktree,
    });
    const done: { id: string; title: string }[] = [];
    try {
      const implementModel = settings.implement.model;
      for (const t of tickets) {
        try {
          const r = await sandbox.run({
            name: "implementer",
            maxIterations: settings.implement.maxIterations,
            agent: ctx.agent(implementModel),
            promptFile: prompts.implement!,
            promptArgs: { TASK_ID: t.id, ISSUE_TITLE: t.plannedTitle, BRANCH: branch },
            kastellan: {
              role: "implementer", model: implementModel, ticket: t.id,
              assess: async (res) => (res.commits.length === 0 ? { outcome: "failed" } : {}),
            },
          });
          if (r.commits.length > 0) done.push({ id: t.id, title: t.plannedTitle });
          else console.error(`  ✗ ${t.id}: documentation leg committed nothing; ticket left open`);
        } catch (e) {
          console.error(`  ✗ ${t.id}: documentation leg failed: ${e}; ticket left open`);
        }
      }
      if (await ctx.isAheadOfHead(branch)) {
        const model = settings.review.model;
        await sandbox.run({
          name: "reviewer",
          maxIterations: 1,
          agent: ctx.agent(model),
          promptFile: prompts.review!,
          promptArgs: { BRANCH: branch },
          kastellan: { role: "reviewer", model, branch },
        });
      }
    } finally {
      await sandbox.close();
    }
    return { completed: done.length > 0 ? [{ branch, tickets: done }] : [] };
  },
};
