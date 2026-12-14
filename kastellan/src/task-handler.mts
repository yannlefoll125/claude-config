// The `task` handler: the recipe run for every ordinary ticket. One sandbox and one branch per ticket
// (the planner's), tickets in parallel. Implement leg (fast attempt, then an escalated attempt when the
// first produced nothing and the branch is not ahead), then, when the branch is ahead, a review and the
// Documenter leg in the same sandbox. Escalation is a path inside the implement leg, not a leg.
import { z } from "zod";
import { DEFAULT_DOC_RETRIES, runDocumenterLeg, type DocFailureFlag } from "./doc-maintenance.mts";
import type { RunTag } from "./instrument.mts";
import { shippedPrompt, type CompletedBranch, type Handler, type HandlerContext, type PlannedTicket } from "./loop.mts";

export const taskSettings = z.object({
  implement: z.object({ model: z.string(), escalationModel: z.string(), maxIterations: z.number().int().positive() }),
  review: z.object({ model: z.string() }),
  document: z.object({ model: z.string() }),
});
export type TaskSettings = z.infer<typeof taskSettings>;

async function runTicket(
  t: PlannedTicket, ctx: HandlerContext, s: TaskSettings, prompts: Record<string, string>, docFlags: DocFailureFlag[],
): Promise<CompletedBranch | undefined> {
  const sandbox = await ctx.createSandbox({
    branch: t.branch, sandbox: ctx.sandbox, hooks: ctx.worktree.hooks, copyToWorktree: ctx.worktree.copyToWorktree,
  });
  try {
    const promptArgs = { TASK_ID: t.id, ISSUE_TITLE: t.plannedTitle, BRANCH: t.branch };
    const runImplementer = (name: string, model: string, escalatesFrom?: RunTag) =>
      sandbox.run({
        name, maxIterations: s.implement.maxIterations, agent: ctx.agent(model), promptFile: prompts.implement!, promptArgs,
        kastellan: {
          role: "implementer", model, ticket: t.id, escalatesFrom,
          // The fast leg that produced nothing (and escalates) is a failed record.
          assess: async (r) =>
            !escalatesFrom && r.commits.length === 0 && !(await ctx.isAheadOfHead(t.branch)) ? { outcome: "failed" } : {},
        },
      });

    // Escalate when the fast attempt throws or commits nothing, unless the branch is already ahead
    // from an earlier cycle (a run with no new commits is then normal).
    let implement = await runImplementer("implementer", s.implement.model).catch(() => undefined);
    if ((implement === undefined || implement.commits.length === 0) && !(await ctx.isAheadOfHead(t.branch))) {
      console.log(`  ${t.id}: fast attempt produced nothing — escalating to ${s.implement.escalationModel}`);
      if (implement) ctx.markFailed(implement.kastellan);
      implement = await runImplementer("implementer-escalated", s.implement.escalationModel, implement?.kastellan);
    }

    if (!(await ctx.isAheadOfHead(t.branch))) return undefined;

    await sandbox.run({
      name: "reviewer", maxIterations: 1, agent: ctx.agent(s.review.model), promptFile: prompts.review!,
      promptArgs: { BRANCH: t.branch },
      kastellan: { role: "reviewer", model: s.review.model, ticket: t.id },
    });
    const doc = await runDocumenterLeg({
      ticket: t.id, branch: t.branch, retries: DEFAULT_DOC_RETRIES,
      run: () => sandbox.run({
        name: "documenter", maxIterations: 1, agent: ctx.agent(s.document.model), promptFile: prompts.document!, promptArgs,
        kastellan: { role: "documenter", model: s.document.model, ticket: t.id },
      }),
      markFailed: (r) => ctx.markFailed(r.kastellan),
    });
    if (doc.flag) docFlags.push(doc.flag);
    return { branch: t.branch, tickets: [{ id: t.id, title: t.plannedTitle }] };
  } finally {
    await sandbox.close();
  }
}

export const taskHandler: Handler = {
  name: "task",
  settings: taskSettings,
  legs: {
    implement: shippedPrompt("task-implement-prompt.md"),
    review: shippedPrompt("task-review-prompt.md"),
    document: shippedPrompt("task-document-prompt.md"),
  },
  run: async (tickets, ctx, settings, prompts) => {
    const s = taskSettings.parse(settings);
    const docFlags: DocFailureFlag[] = [];
    const settled = await Promise.allSettled(tickets.map((t) => runTicket(t, ctx, s, prompts ?? {}, docFlags)));
    const completed: CompletedBranch[] = [];
    settled.forEach((o, i) => {
      if (o.status === "rejected") console.error(`  ✗ ${tickets[i]!.id} (${tickets[i]!.branch}) failed: ${o.reason}`);
      else if (o.value) completed.push(o.value);
    });
    return { completed, docFlags };
  },
};
