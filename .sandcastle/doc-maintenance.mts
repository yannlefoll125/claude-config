// Doc-maintenance logic: pure, mechanically testable pieces of the Documenter
// leg. Outcomes are derived from observable facts (completion signal, commits,
// commit paths) — never from agent self-reporting.

import { execFileSync } from "node:child_process";

export type DocOutcome = "no-doc-impact" | "docs-updated" | "escalated" | "incomplete" | "errored";

/** Doc scope: CONTEXT.md plus everything under docs/. */
export const isDocScope = (path: string): boolean => path === "CONTEXT.md" || path.startsWith("docs/");

/** The standing HITL effort's directory. */
export const HITL_DIR = ".scratch/doc-upkeep/issues/";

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
