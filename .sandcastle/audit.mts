// Audit writer: appends one JSONL record per finished/failed agent run to a
// git-tracked log. Best-effort — every failure is swallowed (with a stderr
// warning) so auditing can never fail the run. Never reads process argv or
// environment; the entrypoint passes facts in.
import { appendFileSync, mkdirSync } from "node:fs";
import { dirname } from "node:path";
import type { Role } from "./recorder.mts";

export const SCHEMA_VERSION = 1;
// Facts passed straight from the plan/config — never inferred.
export type AuditAgentInfo = { model?: string; ticket?: string; branch?: string };
export type AuditSession = { sessionId: string; baseCommit: string };
type Open = { name: string; role: Role; info: AuditAgentInfo; startedAt: Date };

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
  const close = (id: string, outcome: "finished" | "failed") => {
    const o = open.get(id);
    if (!o || !session) return;
    open.delete(id);
    const endedAt = now();
    const record = {
      schemaVersion: SCHEMA_VERSION,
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
      startedAt: o.startedAt.toISOString(),
      endedAt: endedAt.toISOString(),
      durationMs: endedAt.getTime() - o.startedAt.getTime(),
      outcome,
    };
    mkdirSync(dirname(file), { recursive: true });
    appendFileSync(file, JSON.stringify(record) + "\n"); // one write: line-atomic append
  };
  return {
    startSession: safe((s: AuditSession) => { session = { ...s, startedAt: now().toISOString() }; cycle = 0; open.clear(); }, undefined),
    setCycle: safe((n: number) => { cycle = n; }, undefined),
    start: safe((name: string, role: Role, info: AuditAgentInfo = {}) => {
      const id = `${name}#${++seq}`;
      open.set(id, { name, role, info, startedAt: now() });
      return id;
    }, ""),
    finish: safe((id: string) => close(id, "finished"), undefined),
    fail: safe((id: string) => close(id, "failed"), undefined),
  };
}
