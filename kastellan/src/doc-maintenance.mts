// Doc-maintenance logic: pure, mechanically testable pieces of the Documenter
// leg. Outcomes are derived from observable facts (completion signal, commits,
// commit paths) — never from agent self-reporting.

import { execFileSync } from "node:child_process";
import { mkdirSync, readdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";

export type DocOutcome = "no-doc-impact" | "docs-updated" | "escalated" | "incomplete" | "errored";

/** Doc scope: CONTEXT.md plus everything under docs/. */
export const isDocScope = (path: string): boolean => path === "CONTEXT.md" || path.startsWith("docs/");

/** The standing doc-upkeep effort's directory under the configured tracker root. */
export const docUpkeepDir = (trackerRoot: string = ".scratch"): string =>
  `${trackerRoot.replace(/\/+$/, "")}/doc-upkeep/issues/`;

/** The directory under the default tracker root. */
export const HITL_DIR = docUpkeepDir();

export const DEFAULT_DOC_RETRIES = 1;

export interface DocRunResult {
  commits: { sha: string }[];
  /** Present when the agent emitted its completion signal. */
  completionSignal?: string;
}

export interface Classification {
  outcome: DocOutcome;
  /** True when commits touched doc scope (may coexist with `escalated`). */
  docsUpdated: boolean;
  /** Out-of-scope commit paths; an overlay that never changes the outcome. */
  warnings: string[];
}

interface Change {
  status: string;
  path: string;
}

const changes = (repo: string, sha: string): Change[] =>
  execFileSync("git", ["-C", repo, "diff-tree", "--root", "--no-commit-id", "-r", "--name-status", sha], {
    encoding: "utf8",
  })
    .split("\n")
    .filter(Boolean)
    .map((line) => {
      const [status = "", ...paths] = line.split("\t");
      return { status, path: paths[paths.length - 1] ?? "" };
    });

/** Warnings for paths outside doc scope and outside the HITL directory. */
export const scopeWarnings = (paths: string[], hitlDir: string = HITL_DIR): string[] =>
  paths
    .filter((p) => !isDocScope(p) && !p.startsWith(hitlDir))
    .map((p) => `doc pass committed outside doc scope: ${p}`);

/** Classify a completed (non-throwing) Documenter run from git facts. */
export const classifyDocRun = (
  repo: string,
  result: DocRunResult,
  hitlDir: string = HITL_DIR,
): Classification => {
  const all = result.commits.flatMap((c) => changes(repo, c.sha));
  const paths = [...new Set(all.map((c) => c.path))];
  const warnings = scopeWarnings(paths, hitlDir);
  const docsUpdated = paths.some(isDocScope);
  const escalated = all.some((c) => c.status.startsWith("A") && c.path.startsWith(hitlDir));
  return { outcome: pickOutcome(result, escalated), docsUpdated, warnings };
};

const pickOutcome = (result: DocRunResult, escalated: boolean): DocOutcome => {
  if (result.completionSignal === undefined) return "incomplete";
  if (escalated) return "escalated";
  if (result.commits.length === 0) return "no-doc-impact";
  return "docs-updated";
};

export type RetryState<T> =
  | { state: "ok"; result: T; attempts: number }
  | { state: "errored"; error: unknown; attempts: number };

/** Re-run a throwing async run up to `retries` extra times; report the final state. */
export const withRetry = async <T,>(
  fn: () => Promise<T>,
  retries: number = DEFAULT_DOC_RETRIES,
): Promise<RetryState<T>> => {
  let attempts = 0;
  for (;;) {
    attempts++;
    try {
      return { state: "ok", result: await fn(), attempts };
    } catch (error) {
      if (attempts > retries) return { state: "errored", error, attempts };
    }
  }
};

/** A doc pass that failed (Incomplete or finally Errored), collected for the cycle. */
export interface DocFailureFlag {
  ticket: string;
  branch: string;
  outcome: "incomplete" | "errored";
}

export interface DocLegOptions<R extends DocRunResult> {
  ticket: string;
  branch: string;
  /** Starts one Documenter run in the ticket's sandbox. */
  run: () => Promise<R>;
  /** Marks a finished run failed on the dashboard (soft failure: Incomplete). */
  markFailed: (result: R) => void;
  repo?: string;
  retries?: number;
  warn?: (message: string) => void;
}

export interface DocLegResult {
  /** Commits to fold into the pipeline result; empty when the run errored. */
  commits: { sha: string }[];
  outcome: DocOutcome;
  /** Set for Incomplete / final-Errored passes. */
  flag?: DocFailureFlag;
}

/**
 * The Documenter leg, isolated: never throws, so the ticket pipeline and its
 * merge are unaffected by whatever the doc pass does.
 */
export const runDocumenterLeg = async <R extends DocRunResult>(opts: DocLegOptions<R>): Promise<DocLegResult> => {
  const { ticket, branch, repo = ".", warn = console.warn } = opts;
  const erroredFlag: DocFailureFlag = { ticket, branch, outcome: "errored" };
  const attempt = await withRetry(opts.run, opts.retries);
  if (attempt.state === "errored") {
    warn(`  ${ticket} (${branch}): doc pass errored after ${attempt.attempts} attempt(s): ${String(attempt.error)}`);
    return { commits: [], outcome: "errored", flag: erroredFlag };
  }
  const { result } = attempt;
  try {
    const { outcome, warnings } = classifyDocRun(repo, result);
    for (const w of warnings) warn(`  ${ticket} (${branch}): ${w}`);
    if (outcome !== "incomplete") return { commits: result.commits, outcome };
    opts.markFailed(result);
    return { commits: result.commits, outcome, flag: { ticket, branch, outcome: "incomplete" } };
  } catch (error) {
    // Classification itself must not reject the pipeline.
    warn(`  ${ticket} (${branch}): doc pass could not be classified: ${String(error)}`);
    return { commits: result.commits, outcome: "errored", flag: erroredFlag };
  }
};

// ---------------------------------------------------------------------------
// Reconciler gate, leg, and backstop
// ---------------------------------------------------------------------------

const git = (repo: string, args: string[]): string => execFileSync("git", ["-C", repo, ...args], { encoding: "utf8" });

const bullets = (items: string[], none: string): string =>
  items.length ? items.map((i) => `- ${i}`).join("\n") : none;

const describeFlags = (flags: DocFailureFlag[], none: string): string =>
  bullets(flags.map((f) => `${f.ticket} (${f.branch}): ${f.outcome}`), none);

/** Doc-scope files changed on `branch` since it diverged from `base`. */
const docFilesChanged = (repo: string, base: string, branch: string): string[] =>
  git(repo, ["diff", "--name-only", `${base}...${branch}`])
    .split("\n")
    .filter((p) => p !== "" && isDocScope(p));

/** Doc-scope files touched by two or more of the merged branches (file-level). */
export const docOverlap = (repo: string, preMergeHead: string, branches: string[]): string[] => {
  const seen = new Map<string, number>();
  for (const branch of branches)
    for (const f of new Set(docFilesChanged(repo, preMergeHead, branch))) seen.set(f, (seen.get(f) ?? 0) + 1);
  return [...seen].filter(([, n]) => n >= 2).map(([f]) => f).sort();
};

export interface ReconcileGate {
  run: boolean;
  overlap: string[];
  flags: DocFailureFlag[];
}

/** Run the Reconciler on doc-file overlap or any doc-pass failure flag; else skip. */
export const reconcileGate = (
  repo: string,
  preMergeHead: string,
  branches: string[],
  flags: DocFailureFlag[],
): ReconcileGate => {
  const overlap = docOverlap(repo, preMergeHead, branches);
  return { run: overlap.length > 0 || flags.length > 0, overlap, flags };
};

/** Prompt args for the Reconciler: diff scope and failed passes, as markdown. */
export const reconcilerPromptArgs = (preMergeHead: string, gate: ReconcileGate): Record<string, string> => ({
  PRE_MERGE_HEAD: preMergeHead,
  OVERLAP: bullets(gate.overlap, "(none)"),
  FAILED_PASSES: describeFlags(gate.flags, "(none)"),
});

/**
 * Deterministic backstop: write one HITL ticket (no agent) naming the failed
 * passes and the Reconciler failure, and commit it. Returns the ticket path.
 */
export const writeBackstopTicket = (
  repo: string,
  gate: ReconcileGate,
  reason: string,
  hitlDir: string = HITL_DIR,
): string => {
  const dir = join(repo, hitlDir);
  mkdirSync(dir, { recursive: true });
  const used = readdirSync(dir).map((n) => /^(\d+)-/.exec(n)?.[1]).filter((n): n is string => n !== undefined);
  const next = String(Math.max(0, ...used.map(Number)) + 1).padStart(2, "0");
  const rel = `${hitlDir}${next}-reconciler-failed.md`;
  const passes = describeFlags(gate.flags, "- (none; the run was gated in by doc-file overlap)");
  const overlap = bullets(gate.overlap, "- (none)");
  writeFileSync(
    join(repo, rel),
    `# ${next}: Reconciler failed — doc coherence unchecked\n\n` +
      `**What happened:** the post-merge Reconciler run failed (${reason}), so concurrently ` +
      `written doc claims from this cycle were not reconciled.\n\n` +
      `**Failed doc passes:**\n\n${passes}\n\n**Doc files touched by 2+ merged branches:**\n\n${overlap}\n\n` +
      `**Do:** review these docs by hand for contradictions.\n\n**Status:** ready-for-agent\n`,
  );
  git(repo, ["add", "--", rel]);
  git(repo, ["-c", "user.name=sandcastle", "-c", "user.email=sandcastle@localhost", "commit", "-q", "-m",
    `doc-upkeep: backstop ticket — Reconciler failed`, "--", rel]);
  return rel;
};

export interface ReconcilerLegOptions {
  gate: ReconcileGate;
  /** Starts the Reconciler run on the host checkout. */
  run: () => Promise<unknown>;
  repo?: string;
  warn?: (message: string) => void;
}

export interface ReconcilerLegResult {
  ran: boolean;
  ok: boolean;
  /** Backstop ticket path, set when the run failed. */
  backstop?: string;
}

/** The Reconciler leg: skipped when the gate is cold; never throws; backstops failure. */
export const runReconcilerLeg = async (opts: ReconcilerLegOptions): Promise<ReconcilerLegResult> => {
  const { gate, repo = ".", warn = console.warn } = opts;
  if (!gate.run) return { ran: false, ok: true };
  try {
    await opts.run();
    return { ran: true, ok: true };
  } catch (error) {
    warn(`  reconciler failed: ${String(error)}`);
    try {
      return { ran: true, ok: false, backstop: writeBackstopTicket(repo, gate, String(error)) };
    } catch (e) {
      warn(`  backstop ticket could not be written: ${String(e)}`);
      return { ran: true, ok: false };
    }
  }
};
