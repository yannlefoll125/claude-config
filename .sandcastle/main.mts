// Parallel Planner with Review — four-phase orchestration loop
//
// This template drives a multi-phase workflow:
//   Phase 1 (Plan):             An opus agent analyzes open issues, builds a
//                               dependency graph, and outputs a <plan> JSON
//                               listing unblocked issues with branch names.
//   Phase 2 (Execute + Review): For each issue, a sandbox is created via
//                               createSandbox(). The implementer runs first
//                               (100 iterations). If the branch is then ahead
//                               of the current branch, a reviewer runs in the
//                               same sandbox on the same branch (1 iteration).
//                               All issue pipelines run concurrently via
//                               Promise.allSettled().
//   Phase 3 (Merge):            A single agent merges all completed branches
//                               into the current branch.
//
// The outer loop repeats up to MAX_ITERATIONS times so that newly unblocked
// issues are picked up after each round of merges.
//
// Usage:
//   npx tsx .sandcastle/main.mts
// Or add to package.json:
//   "scripts": { "sandcastle": "npx tsx .sandcastle/main.mts" }

import { spawn } from "node:child_process";
import { once } from "node:events";
import { execFileSync, execSync } from "node:child_process";
import { randomUUID } from "node:crypto";
import process from "node:process";
import * as sandcastle from "@ai-hero/sandcastle";
import { bwrap } from "@ai-hero/sandcastle/sandboxes/bwrap";
import { z } from "zod";
import { createAudit, type AuditFacts, type AuditIteration } from "./audit.mts";
import { commitAuditLog, guardDirtyTree } from "./audit-git.mts";
import { createRecorder, type Role, type AgentInfo } from "./recorder.mts";

// Only a leftover dirty audit log is auto-committed; any other dirt refuses.
const dirty = guardDirtyTree(".");
if (dirty) {
  console.error("Working tree is dirty — commit or stash before running Sandcastle:\n" + dirty);
  process.exit(1);
}

// The planner emits its plan as JSON inside <plan> tags; Output.object extracts
// and validates it against this schema. We use Zod here, but any Standard
// Schema validator works just as well — Valibot, ArkType, etc. See
// https://standardschema.dev.
const planSchema = z.object({
  issues: z.array(
    z.object({ id: z.string(), title: z.string(), branch: z.string() }),
  ),
});

// createSandbox() reuses an existing branch of the requested name, so a
// leftover sandcastle/* branch at or behind HEAD (merged last cycle, or
// abandoned before its first commit) would check out a stale tree — missing
// package.json or other branches' merged work. Delete those; a branch ahead
// of HEAD carries unmerged work and is kept for isAheadOfHead to pick up.
const deleteStaleSandcastleBranches = (): void => {
  execSync("git worktree prune");
  const stale = execFileSync(
    "git",
    [
      "for-each-ref",
      "--format=%(refname:short)",
      "--merged=HEAD",
      "refs/heads/sandcastle/",
    ],
    { encoding: "utf8" },
  )
    .split("\n")
    .filter(Boolean);
  if (stale.length === 0) return;

  // sandbox.close() can leave the worktree directory and its registration
  // behind, which prune won't clear and which blocks `git branch -D`.
  // Map branch → worktree path so each stale branch's worktree goes first.
  const worktreeFor = new Map<string, string>();
  let path = "";
  for (const line of execSync("git worktree list --porcelain", {
    encoding: "utf8",
  }).split("\n")) {
    if (line.startsWith("worktree ")) path = line.slice("worktree ".length);
    else if (line.startsWith("branch refs/heads/"))
      worktreeFor.set(line.slice("branch refs/heads/".length), path);
  }

  for (const branch of stale) {
    const worktree = worktreeFor.get(branch);
    if (worktree) {
      console.log(`Removing leftover worktree ${worktree}`);
      execFileSync("git", ["worktree", "remove", "--force", worktree]);
    }
    console.log(`Deleting stale branch ${branch} (at or behind HEAD)`);
    execFileSync("git", ["branch", "-D", branch]);
  }
};

// True when `branch` has commits the current branch doesn't. The review and
// merge phases ask git rather than trusting this cycle's `commits`: a branch
// an earlier cycle advanced but never merged gets no new commits when its
// issue comes round again, so gating on `commits.length` would skip its
// review and strand it forever.
const isAheadOfHead = async (branch: string): Promise<boolean> => {
  const git = spawn("git", ["rev-list", "--count", `HEAD..${branch}`], {
    stdio: ["ignore", "pipe", "inherit"],
  });
  const closed = once(git, "close");
  let count = "";
  for await (const chunk of git.stdout) {
    count += String(chunk);
  }
  await closed;
  return git.exitCode === 0 && Number(count.trim()) > 0;
};

// ---------------------------------------------------------------------------
// Configuration
// ---------------------------------------------------------------------------

// Maximum number of plan→execute→merge cycles before stopping.
// Raise this if your backlog is large; lower it for a quick smoke-test run.
const MAX_ITERATIONS = 100;

// Model tiers: PLAN_MODEL steers the run; FAST_MODEL handles the bounded
// roles (review, merge) and every first implementation attempt;
// ESCALATION_MODEL retries a ticket whose fast attempt produced nothing.
const PLAN_MODEL = "claude-fable-5";
const FAST_MODEL = "claude-sonnet-5-5";
const ESCALATION_MODEL = "claude-opus-5-5";

// Install hooks only for worktree phases (execute + review). Planner and
// merger bind-mount the real checkout (no branch), so an install
// there would rewrite the host's node_modules — e.g. Linux native binaries
// on macOS, or packages removed from the host tree.
const installHooks = {
  sandbox: { onSandboxReady: [{ command: "npm install" }] },
};

// Copy node_modules from the host into the worktree before each execute
// sandbox starts. Avoids a full install from scratch; the hook above
// handles platform-specific binaries and any packages added since the last
// copy. Safe only with a worktree — never pair this with a head bind-mount.
const copyToWorktree = ["node_modules"];

// Status recording for the board's Sandcastle tab (best-effort, never throws).
const recorder = createRecorder(".sandcastle/status.json");
recorder.startSession();
// Durable audit log: one JSONL record per agent run, git-tracked (best-effort).
const audit = createAudit(".sandcastle/audit.jsonl");
audit.startSession({
  sessionId: randomUUID(),
  baseCommit: execSync("git rev-parse HEAD", { encoding: "utf8" }).trim(),
  // Optional experiment label, read once here (the writer never reads env).
  variant: process.env.SANDCASTLE_VARIANT || undefined,
});
// Lines added+deleted across a run's commits (reviewer findings proxy); 0 if none.
const linesChangedBy = (shas: string[]): number => {
  const first = shas[0], last = shas[shas.length - 1];
  if (!first || !last) return 0;
  let total = 0;
  for (const l of execFileSync("git", ["diff", "--numstat", `${first}^`, last], { encoding: "utf8" }).split("\n")) {
    const [a, d] = l.split("\t");
    total += (Number(a) || 0) + (Number(d) || 0);
  }
  return total;
};
// Logging option whose stream-event hook feeds the agent's heartbeat.
const beat = (id: string, auditId: string) => ({
  type: "file" as const,
  path: `.sandcastle/logs/${id.replace(/\W+/g, "-")}.log`,
  onAgentStreamEvent: (e: { type: string; line?: string }) => {
    recorder.heartbeat(id);
    if (e.type === "raw" && e.line) audit.raw(auditId, e.line);
  },
});
// Runs `fn` as a recorded agent: queued -> running -> finished/failed.
// `assess` turns the result into audit facts (git-derived values, outcome override).
type RunLike = { iterations?: AuditIteration[]; completionSignal?: string; commits?: { sha: string }[] };
const tracked = async <T,>(name: string, role: Role, info: AgentInfo & { escalatesFromAudit?: string }, fn: (id: string, auditId: string) => Promise<T>, assess?: (r: T) => Promise<AuditFacts> | AuditFacts): Promise<T> => {
  const id = recorder.queue(name, role, info);
  recorder.start(id);
  const auditId = audit.start(name, role, { ...info, escalatesFrom: info.escalatesFromAudit });
  try {
    const result = await fn(id, auditId);
    recorder.finish(id);
    let facts: AuditFacts = {};
    try { facts = (await assess?.(result)) ?? {}; } catch { /* best-effort */ }
    const r = result as RunLike | undefined;
    audit.finish(auditId, r?.iterations, { completionSignal: r?.completionSignal, commits: r?.commits?.map((c) => c.sha), ...facts });
    return result;
  } catch (e) {
    recorder.fail(id);
    audit.fail(auditId);
    throw e;
  }
};

// ---------------------------------------------------------------------------
// Main loop
// ---------------------------------------------------------------------------

for (let iteration = 1; iteration <= MAX_ITERATIONS; iteration++) {
  console.log(`\n=== Iteration ${iteration}/${MAX_ITERATIONS} ===\n`);

  recorder.setCycle(iteration, MAX_ITERATIONS);
  audit.setCycle(iteration);
  deleteStaleSandcastleBranches();

  // -------------------------------------------------------------------------
  // Phase 1: Plan
  //
  // The planning agent (opus, for deeper reasoning) reads the open issue list,
  // builds a dependency graph, and selects the issues that can be worked in
  // parallel right now (i.e., no blocking dependencies on other open issues).
  //
  // It outputs a <plan> JSON block — Output.object parses and validates it.
  // -------------------------------------------------------------------------
  const plan = await tracked("planner", "planner", { model: PLAN_MODEL }, (id, auditId) => sandcastle.run({
    logging: beat(id, auditId),
    sandbox: bwrap(),
    name: "planner",
    // One iteration is enough: the planner just needs to read and reason,
    // not write code. (Structured output requires maxIterations: 1.)
    maxIterations: 1,
    agent: sandcastle.claudeCode(PLAN_MODEL),
    promptFile: "./.sandcastle/plan-prompt.md",
    // Extract and validate the <plan> JSON into a typed object. Throws
    // StructuredOutputError if the tag is missing, the JSON is malformed, or
    // validation fails — which aborts the loop.
    output: sandcastle.Output.object({ tag: "plan", schema: planSchema }),
  }));

  const issues = plan.output.issues;

  if (issues.length === 0) {
    // No unblocked work — either everything is done or everything is blocked.
    console.log("No unblocked issues to work on. Exiting.");
    break;
  }

  console.log(
    `Planning complete. ${issues.length} issue(s) to work in parallel:`,
  );
  for (const issue of issues) {
    console.log(`  ${issue.id}: ${issue.title} → ${issue.branch}`);
  }

  // -------------------------------------------------------------------------
  // Phase 2: Execute + Review
  //
  // For each issue, create a sandbox via createSandbox() so the implementer
  // and reviewer share the same sandbox instance per branch. The implementer
  // runs first; if the branch is ahead of the current branch, the reviewer
  // runs in the same sandbox.
  //
  // Promise.allSettled means one failing pipeline doesn't cancel the others.
  // -------------------------------------------------------------------------

  const settled = await Promise.allSettled(
    issues.map(async (issue) => {
      const sandbox = await sandcastle.createSandbox({
        branch: issue.branch,
        sandbox: bwrap(),
        hooks: installHooks,
        copyToWorktree,
      });

      try {
        let fastId = "";
        let fastAuditId = "";
        const runImplementer = (name: string, model: string, escalatesFrom?: string) =>
          tracked(name, "implementer", { model, ticket: issue.id, branch: issue.branch, escalatesFrom, escalatesFromAudit: escalatesFrom ? fastAuditId : undefined }, (id, auditId) => {
            if (!escalatesFrom) { fastId = id; fastAuditId = auditId; }
            return sandbox.run({
              logging: beat(id, auditId),
              name,
              maxIterations: 100,
              agent: sandcastle.claudeCode(model),
              promptFile: "./.sandcastle/implement-prompt.md",
              promptArgs: {
                TASK_ID: issue.id,
                ISSUE_TITLE: issue.title,
                BRANCH: issue.branch,
              },
            });
          }, async (r) => ({
            // The fast leg that produced nothing (and escalates) is a failed record.
            ...(!escalatesFrom && r.commits.length === 0 && !(await isAheadOfHead(issue.branch)) ? { outcome: "failed" as const } : {}),
          }));

        // Fast attempt first. Escalate when it throws or commits nothing —
        // unless the branch is already ahead from an earlier cycle, where a
        // run with no new commits is normal and review/merge handle it.
        let implement = await runImplementer("implementer", FAST_MODEL).catch(
          () => undefined,
        );
        if (
          (implement === undefined || implement.commits.length === 0) &&
          !(await isAheadOfHead(issue.branch))
        ) {
          console.log(
            `  ${issue.id}: fast attempt produced nothing — escalating to ${ESCALATION_MODEL}`,
          );
          recorder.fail(fastId); // produced nothing: mark the fast leg failed
          implement = await runImplementer(
            "implementer-escalated",
            ESCALATION_MODEL,
            fastId,
          );
        }

        // Review whenever the branch has work the current branch lacks, not
        // only when this run committed. An earlier cycle may have committed
        // and then failed before or during its review; the merge phase picks
        // that branch up (see isAheadOfHead), so it must be reviewed here first.
        if (await isAheadOfHead(issue.branch)) {
          const review = await tracked("reviewer", "reviewer", { model: FAST_MODEL, ticket: issue.id, branch: issue.branch }, (id, auditId) =>
            sandbox.run({
              logging: beat(id, auditId),
              name: "reviewer",
              maxIterations: 1,
              agent: sandcastle.claudeCode(FAST_MODEL),
              promptFile: "./.sandcastle/review-prompt.md",
              promptArgs: {
                BRANCH: issue.branch,
              },
            }),
            (r) => ({ linesChanged: linesChangedBy(r.commits.map((c) => c.sha)) }),
          );

          // Merge commits from both runs so the merge phase sees all of them.
          // Each sandbox.run() only returns commits from its own run.
          return {
            ...review,
            commits: [...(implement?.commits ?? []), ...review.commits],
          };
        }

        return implement;
      } finally {
        await sandbox.close();
      }
    }),
  );

  // Log any agents that threw (network error, sandbox crash, etc.), and
  // only pass branches that are ahead of the current branch to the merge
  // phase, whichever cycle made their commits (see isAheadOfHead). Each one
  // was reviewed in this cycle's Phase 2.
  const finishedIssues: typeof issues = [];
  for (const [i, issue] of issues.entries()) {
    const outcome = settled[i];
    if (outcome?.status === "rejected") {
      console.error(
        `  ✗ ${issue.id} (${issue.branch}) failed: ${outcome.reason}`,
      );
    } else if (outcome?.status === "fulfilled") {
      finishedIssues.push(issue);
    }
  }
  const ahead = await Promise.all(
    finishedIssues.map(async (issue) => isAheadOfHead(issue.branch)),
  );
  const completedIssues = finishedIssues.filter((_, i) => ahead[i] === true);

  const completedBranches = completedIssues.map((i) => i.branch);

  console.log(
    `\nExecution complete. ${completedBranches.length} branch(es) ahead of HEAD:`,
  );
  for (const branch of completedBranches) {
    console.log(`  ${branch}`);
  }

  if (completedBranches.length === 0) {
    // No branch has work the current branch lacks — nothing to merge.
    console.log("No branches ahead of HEAD. Nothing to merge.");
    continue;
  }

  // -------------------------------------------------------------------------
  // Phase 3: Merge
  //
  // One agent merges all completed branches into the current branch,
  // resolving any conflicts and running tests to confirm everything works.
  //
  // The {{BRANCHES}} and {{ISSUES}} prompt arguments are lists that the agent
  // uses to know which branches to merge and which issues to close.
  // -------------------------------------------------------------------------
  await tracked("merger", "merger", { model: FAST_MODEL }, (id, auditId) => sandcastle.run({
    logging: beat(id, auditId),
    sandbox: bwrap(),
    name: "merger",
    maxIterations: 1,
    agent: sandcastle.claudeCode(FAST_MODEL),
    promptFile: "./.sandcastle/merge-prompt.md",
    promptArgs: {
      // A markdown list of branch names, one per line.
      BRANCHES: completedBranches.map((b) => `- ${b}`).join("\n"),
      // A markdown list of issue IDs and titles, one per line.
      ISSUES: completedIssues.map((i) => `- ${i.id}: ${i.title}`).join("\n"),
    },
  }));

  console.log("\nBranches merged.");
}

try { commitAuditLog("."); } catch (e) { console.error("audit: commit failed", e instanceof Error ? e.message : e); }
console.log("\nAll done.");
