// Typecheck target only (never run): a representative main file ported onto instrument().
import { execFileSync, execSync, spawn } from "node:child_process";
import { once } from "node:events";
import { randomUUID } from "node:crypto";
import process from "node:process";
import * as sandcastle from "@ai-hero/sandcastle";
import { bwrap } from "@ai-hero/sandcastle/sandboxes/bwrap";
import { z } from "zod";
import { DEFAULT_DOC_RETRIES, reconcileGate, reconcilerPromptArgs, runDocumenterLeg, runReconcilerLeg, type DocFailureFlag } from "../../.sandcastle/doc-maintenance.mts";
import { commitAuditLog, guardDirtyTree, instrument } from "@ylefoll/kastellan";

if (process.env.KASTELLAN_TYPECHECK_ONLY !== "run") {
  console.error("typecheck target — set KASTELLAN_TYPECHECK_ONLY=run to execute (runs real agents!)");
  process.exit(2);
}

const dirty = guardDirtyTree(".");
if (dirty) {
  console.error("Working tree is dirty — commit or stash before running Sandcastle:\n" + dirty);
  process.exit(1);
}

const planSchema = z.object({
  issues: z.array(z.object({ id: z.string(), title: z.string(), branch: z.string() })),
});

// Unchanged template logic (see ../main.mts for the commented originals).
const deleteStaleSandcastleBranches = (): void => {
  execSync("git worktree prune");
  const stale = execFileSync(
    "git",
    ["for-each-ref", "--format=%(refname:short)", "--merged=HEAD", "refs/heads/sandcastle/"],
    { encoding: "utf8" },
  ).split("\n").filter(Boolean);
  if (stale.length === 0) return;
  const worktreeFor = new Map<string, string>();
  let path = "";
  for (const line of execSync("git worktree list --porcelain", { encoding: "utf8" }).split("\n")) {
    if (line.startsWith("worktree ")) path = line.slice("worktree ".length);
    else if (line.startsWith("branch refs/heads/")) worktreeFor.set(line.slice("branch refs/heads/".length), path);
  }
  for (const branch of stale) {
    const worktree = worktreeFor.get(branch);
    if (worktree) execFileSync("git", ["worktree", "remove", "--force", worktree]);
    execFileSync("git", ["branch", "-D", branch]);
  }
};

const isAheadOfHead = async (branch: string): Promise<boolean> => {
  const git = spawn("git", ["rev-list", "--count", `HEAD..${branch}`], { stdio: ["ignore", "pipe", "inherit"] });
  const closed = once(git, "close");
  let count = "";
  for await (const chunk of git.stdout) count += String(chunk);
  await closed;
  return git.exitCode === 0 && Number(count.trim()) > 0;
};

const MAX_ITERATIONS = 10;
const PLAN_MODEL = "claude-fable-5";
const FAST_MODEL = "claude-sonnet-5-5";
const ESCALATION_MODEL = "claude-opus-5-5";
const installHooks = { sandbox: { onSandboxReady: [{ command: "npm install" }] } };
const copyToWorktree = ["node_modules"];

// All of yesterday's recorder/audit/tracked/beat wiring is now one call.
const inst = instrument(sandcastle, {
  session: {
    sessionId: randomUUID(),
    baseCommit: execSync("git rev-parse HEAD", { encoding: "utf8" }).trim(),
    variant: process.env.KASTELLAN_VARIANT || undefined,
  },
});

for (let iteration = 1; iteration <= MAX_ITERATIONS; iteration++) {
  console.log(`\n=== Iteration ${iteration}/${MAX_ITERATIONS} ===\n`);
  inst.setCycle(iteration, MAX_ITERATIONS);
  deleteStaleSandcastleBranches();

  const plan = await inst.run({
    sandbox: bwrap(),
    name: "planner",
    maxIterations: 1,
    agent: sandcastle.claudeCode(PLAN_MODEL),
    promptFile: "./.sandcastle/plan-prompt.md",
    output: sandcastle.Output.object({ tag: "plan", schema: planSchema }),
    kastellan: { role: "planner", model: PLAN_MODEL },
  });

  const issues = plan.output.issues;
  if (issues.length === 0) {
    console.log("No unblocked issues to work on. Exiting.");
    break;
  }

  const docFlags: DocFailureFlag[] = [];

  const settled = await Promise.allSettled(
    issues.map(async (issue) => {
      const sandbox = await inst.createSandbox({
        branch: issue.branch,
        sandbox: bwrap(),
        hooks: installHooks,
        copyToWorktree,
        kastellan: { ticket: issue.id, branch: issue.branch }, // defaults for every run inside
      });
      try {
        const runImplementer = (name: string, model: string, escalatesFrom?: { runId: string; auditId: string }) =>
          sandbox.run({
            name,
            maxIterations: 100,
            agent: sandcastle.claudeCode(model),
            promptFile: "./.sandcastle/implement-prompt.md",
            promptArgs: { TASK_ID: issue.id, ISSUE_TITLE: issue.title, BRANCH: issue.branch },
            kastellan: {
              role: "implementer",
              model,
              escalatesFrom,
              // The fast leg that produced nothing (and escalates) is a failed record.
              assess: async (r) =>
                !escalatesFrom && r.commits.length === 0 && !(await isAheadOfHead(issue.branch))
                  ? { outcome: "failed" as const }
                  : {},
            },
          });

        const fast = await runImplementer("implementer", FAST_MODEL).catch(() => undefined);
        let implement = fast;
        if ((fast === undefined || fast.commits.length === 0) && !(await isAheadOfHead(issue.branch))) {
          console.log(`  ${issue.id}: fast attempt produced nothing — escalating to ${ESCALATION_MODEL}`);
          if (fast) inst.markFailed(fast.kastellan);
          implement = await runImplementer("implementer-escalated", ESCALATION_MODEL, fast?.kastellan);
        }

        if (await isAheadOfHead(issue.branch)) {
          const review = await sandbox.run({
            name: "reviewer",
            maxIterations: 1,
            agent: sandcastle.claudeCode(FAST_MODEL),
            promptFile: "./.sandcastle/review-prompt.md",
            promptArgs: { BRANCH: issue.branch },
            kastellan: { role: "reviewer", model: FAST_MODEL }, // linesChanged now derived by the wrapper
          });
          const doc = await runDocumenterLeg({
            ticket: issue.id,
            branch: issue.branch,
            retries: DEFAULT_DOC_RETRIES,
            run: () =>
              sandbox.run({
                name: "documenter",
                maxIterations: 1,
                agent: sandcastle.claudeCode(FAST_MODEL),
                promptFile: "./.sandcastle/document-prompt.md",
                promptArgs: { TASK_ID: issue.id, ISSUE_TITLE: issue.title, BRANCH: issue.branch },
                kastellan: { role: "documenter", model: FAST_MODEL },
              }),
            markFailed: (r) => inst.markFailed(r.kastellan),
          });
          if (doc.flag) docFlags.push(doc.flag);
          return { ...review, commits: [...(implement?.commits ?? []), ...review.commits, ...doc.commits] };
        }
        return implement;
      } finally {
        await sandbox.close();
      }
    }),
  );

  const finishedIssues: typeof issues = [];
  for (const [i, issue] of issues.entries()) {
    const outcome = settled[i];
    if (outcome?.status === "rejected") console.error(`  ✗ ${issue.id} (${issue.branch}) failed: ${outcome.reason}`);
    else if (outcome?.status === "fulfilled") finishedIssues.push(issue);
  }
  const ahead = await Promise.all(finishedIssues.map(async (issue) => isAheadOfHead(issue.branch)));
  const completedIssues = finishedIssues.filter((_, i) => ahead[i] === true);
  const completedBranches = completedIssues.map((i) => i.branch);
  if (completedBranches.length === 0) {
    console.log("No branches ahead of HEAD. Nothing to merge.");
    continue;
  }

  const preMergeHead = execSync("git rev-parse HEAD", { encoding: "utf8" }).trim();
  await inst.run({
    sandbox: bwrap(),
    name: "merger",
    maxIterations: 1,
    agent: sandcastle.claudeCode(FAST_MODEL),
    promptFile: "./.sandcastle/merge-prompt.md",
    promptArgs: {
      BRANCHES: completedBranches.map((b) => `- ${b}`).join("\n"),
      ISSUES: completedIssues.map((i) => `- ${i.id}: ${i.title}`).join("\n"),
    },
    kastellan: { role: "merger", model: FAST_MODEL },
  });

  console.log("\nBranches merged.");

  // Phase 4: Reconcile — only when merged branches overlapped on a doc file or
  // a doc pass failed this cycle. A failed run leaves a backstop HITL ticket.
  const gate = reconcileGate(".", preMergeHead, completedBranches, docFlags);
  const reconciled = await runReconcilerLeg({
    gate,
    run: () =>
      inst.run({
        kastellan: { role: "reconciler", model: FAST_MODEL },
        sandbox: bwrap(),
        name: "reconciler",
        maxIterations: 1,
        agent: sandcastle.claudeCode(FAST_MODEL),
        promptFile: "./.sandcastle/reconcile-prompt.md",
        promptArgs: reconcilerPromptArgs(preMergeHead, gate),
      }),
  });
  if (reconciled.backstop) console.log(`  backstop ticket: ${reconciled.backstop}`);
}

try { commitAuditLog("."); } catch (e) { console.error("audit: commit failed", e instanceof Error ? e.message : e); }
console.log("\nAll done.");
