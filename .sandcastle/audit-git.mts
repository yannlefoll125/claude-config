// Git helpers for the audit log: commit it, and the dirty-tree guard with its
// one carve-out (a leftover dirty audit log alone is committed, not refused).
import { execFileSync } from "node:child_process";

export const AUDIT_LOG_PATH = ".sandcastle/audit.jsonl";
const git = (cwd: string, args: string[]) => execFileSync("git", args, { cwd, encoding: "utf8" });

// Commit the audit log if it has changes; no-op otherwise. Returns true if committed.
export function commitAuditLog(cwd: string, message = "sandcastle-audit: record session"): boolean {
  if (!git(cwd, ["status", "--porcelain", "--", AUDIT_LOG_PATH]).trim()) return false;
  git(cwd, ["add", "--", AUDIT_LOG_PATH]);
  git(cwd, ["commit", "-m", message, "--", AUDIT_LOG_PATH]);
  return true;
}

// Returns "" when clean to proceed (committing leftover audit log if it was the
// only dirt), else the dirty porcelain output to refuse with.
export function guardDirtyTree(cwd: string): string {
  const dirty = git(cwd, ["status", "--porcelain"]).trimEnd();
  if (!dirty) return "";
  const paths = dirty.split("\n").map((l) => l.slice(3).trim());
  if (paths.every((p) => p === AUDIT_LOG_PATH)) {
    commitAuditLog(cwd, "sandcastle-audit: commit leftover log from earlier session");
    return "";
  }
  return dirty;
}
