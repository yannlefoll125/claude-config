// Audit writer: appends one JSONL record per finished/failed agent run to a
// git-tracked log. Best-effort — every failure is swallowed (with a stderr
// warning) so auditing can never fail the run. Never reads process argv or
// environment; the entrypoint passes facts in.
import { appendFileSync, mkdirSync } from "node:fs";
import { dirname } from "node:path";
import type { Role } from "./recorder.mts";

export const SCHEMA_VERSION = 1;
export const COST_BASIS = "claude-code-reported-estimate";
// Facts passed straight from the plan/config — never inferred.
export type AuditAgentInfo = { model?: string; ticket?: string; branch?: string; escalatesFrom?: string };
// Outcome-time facts from the entrypoint (git-derived values passed in, never computed here).
export type AuditFacts = { outcome?: "finished" | "failed"; completionSignal?: string; commits?: string[]; linesChanged?: number };
export type AuditSession = { sessionId: string; baseCommit: string; variant?: string };
type Counts = { input: number; output: number; cacheRead: number; cacheWrite: number };
type Open = {
  id: string; name: string; role: Role; info: AuditAgentInfo; startedAt: Date;
  tokens?: Counts; byModel: Record<string, Counts>; costUsd?: number; version?: string;
  pointers: { sessionId: string; transcriptPath?: string }[];
};
// Library iteration results; only their transcript paths are used (never `usage`).
export type AuditIteration = { sessionId?: string; sessionFilePath?: string };
const num = (v: unknown): number => (typeof v === "number" && Number.isFinite(v) ? v : 0);
const zero = (): Counts => ({ input: 0, output: 0, cacheRead: 0, cacheWrite: 0 });
const add = (c: Counts, input: unknown, output: unknown, cacheRead: unknown, cacheWrite: unknown) => {
  c.input += num(input); c.output += num(output); c.cacheRead += num(cacheRead); c.cacheWrite += num(cacheWrite);
};

export function createAudit(file: string, now: () => Date = () => new Date()) {
  let session: (AuditSession & { startedAt: string }) | null = null;
  let cycle = 0;
  let seq = 0;
  const open = new Map<string, Open>();
  const warn = (e: unknown) => {
    try { console.error(`audit: write failed (${e instanceof Error ? e.message : String(e)})`); } catch { /* ignore */ }
  };
  const safe = <A extends unknown[], R>(fn: (...a: A) => R, fallback: R) => (...a: A): R => {
    try { return fn(...a); } catch (e) { warn(e); return fallback; }
  };
  const close = (id: string, outcome: "finished" | "failed", iterations: AuditIteration[] = [], facts: AuditFacts = {}) => {
    const o = open.get(id);
    if (!o || !session) return;
    for (const it of iterations) {
      const p = o.pointers.find((x) => x.sessionId === it.sessionId);
      if (p && it.sessionFilePath) p.transcriptPath = it.sessionFilePath;
    }
    open.delete(id);
    const endedAt = now();
    const record: Record<string, unknown> = {
      schemaVersion: SCHEMA_VERSION,
      recordId: o.id,
      sessionId: session.sessionId,
      sessionStart: session.startedAt,
      cycle,
      role: o.role,
      agent: o.name,
      model: o.info.model ?? null,
      // Cycle-level agents are never apportioned to tickets.
      ticket: o.role === "planner" || o.role === "merger" ? null : (o.info.ticket ?? null),
      branch: o.info.branch ?? null,
      baseCommit: session.baseCommit,
      ...(session.variant ? { variant: session.variant } : {}),
      startedAt: o.startedAt.toISOString(),
      endedAt: endedAt.toISOString(),
      durationMs: endedAt.getTime() - o.startedAt.getTime(),
      outcome: facts.outcome ?? outcome,
      escalatesFrom: o.info.escalatesFrom ?? null,
    };
    // Only agents that ran to a result (implementer/reviewer) have a completion story.
    if ((o.role === "implementer" || o.role === "reviewer") && (facts.outcome ?? outcome) === "finished") {
      record.completion = facts.completionSignal ? "signaled" : "exhausted";
      record.innerIterations = iterations.length;
    }
    if (Array.isArray(facts.commits)) record.commits = facts.commits.filter((c) => typeof c === "string");
    if (o.role === "reviewer" && Number.isFinite(facts.linesChanged)) record.linesChanged = facts.linesChanged;
    if (o.tokens) record.tokens = o.tokens;
    if (Object.keys(o.byModel).length) record.tokensByModel = o.byModel;
    if (o.costUsd !== undefined) record.estimatedCost = { usd: o.costUsd, basis: COST_BASIS };
    if (o.version) record.claudeCodeVersion = o.version;
    if (o.pointers.length) record.iterations = o.pointers;
    mkdirSync(dirname(file), { recursive: true });
    appendFileSync(file, JSON.stringify(record) + "\n"); // one write: line-atomic append
  };
  return {
    startSession: safe((s: AuditSession) => { session = { ...s, startedAt: now().toISOString() }; cycle = 0; open.clear(); }, undefined),
    setCycle: safe((n: number) => { cycle = n; }, undefined),
    start: safe((name: string, role: Role, info: AuditAgentInfo = {}) => {
      const id = `${name}#${++seq}`;
      open.set(id, { id, name, role, info, startedAt: now(), byModel: {}, pointers: [] });
      return id;
    }, ""),
    // Feed every raw stdout line; only stream-json `result` lines are used.
    raw: safe((id: string, line: string) => {
      const o = open.get(id);
      if (!o || !line.includes('"result"')) return;
      let r: any;
      try { r = JSON.parse(line); } catch { return; }
      if (!r || typeof r !== "object" || r.type !== "result") return;
      const u = r.usage;
      if (u && typeof u === "object") add((o.tokens ??= zero()), u.input_tokens, u.output_tokens, u.cache_read_input_tokens, u.cache_creation_input_tokens);
      const mu = r.modelUsage;
      if (mu && typeof mu === "object") {
        for (const [m, v] of Object.entries<any>(mu)) {
          if (v && typeof v === "object") add((o.byModel[m] ??= zero()), v.inputTokens, v.outputTokens, v.cacheReadInputTokens, v.cacheCreationInputTokens);
        }
      }
      if (typeof r.total_cost_usd === "number" && Number.isFinite(r.total_cost_usd)) o.costUsd = (o.costUsd ?? 0) + r.total_cost_usd;
      if (typeof r.version === "string") o.version = r.version;
      if (typeof r.session_id === "string") o.pointers.push({ sessionId: r.session_id });
    }, undefined),
    finish: safe((id: string, iterations?: AuditIteration[], facts?: AuditFacts) => close(id, "finished", iterations, facts), undefined),
    fail: safe((id: string) => close(id, "failed"), undefined),
  };
}
