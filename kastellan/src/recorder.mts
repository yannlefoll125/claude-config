// Status recorder: writes the current Sandcastle session's agents to a JSON
// file the dashboard serves. Best-effort — every failure is swallowed so recording
// can never fail the run. Never reads process argv or environment.
import { mkdirSync, renameSync, writeFileSync } from "node:fs";
import { dirname } from "node:path";

// Any string; the canonical four keep special dashboard affordances.
export type Role = "planner" | "implementer" | "reviewer" | "merger" | (string & {});
type Agent = {
  id: string; name: string; role: Role; status: "queued" | "running" | "finished" | "failed";
  startedAt: string | null; endedAt: string | null; lastActivityAt: string | null;
  model: string | null; ticket: string | null; branch: string | null;
  escalatesFrom: string | null; // id of the failed entry this run replaces
};
// Facts passed straight from the plan/config — never inferred.
export type AgentInfo = { model?: string; ticket?: string; branch?: string; escalatesFrom?: string };

const HEARTBEAT_THROTTLE_MS = 1000;

export function createRecorder(file: string, now: () => Date = () => new Date()) {
  let session: { startedAt: string; cycle: number; maxCycles: number | null } | null = null;
  let agents: Agent[] = [];
  let seq = 0;
  const save = () => {
    try {
      mkdirSync(dirname(file), { recursive: true });
      const tmp = `${file}.${process.pid}.tmp`;
      writeFileSync(tmp, JSON.stringify({ session, agents }));
      renameSync(tmp, file); // atomic: readers never see a torn file
    } catch { /* recording must never fail the run */ }
  };
  const safe = <A extends unknown[], R>(fn: (...a: A) => R, fallback: R) => (...a: A): R => {
    try { return fn(...a); } catch { return fallback; }
  };
  const update = (id: string, patch: Partial<Agent>) => {
    const a = agents.find((x) => x.id === id);
    if (a) Object.assign(a, patch);
    save();
  };
  return {
    // A new session replaces any previous status file.
    startSession: safe(() => { session = { startedAt: now().toISOString(), cycle: 0, maxCycles: null }; agents = []; save(); }, undefined),
    setCycle: safe((cycle: number, max?: number) => { if (session) { session.cycle = cycle; session.maxCycles = max ?? session.maxCycles; } save(); }, undefined),
    queue: safe((name: string, role: Role, info: AgentInfo = {}) => {
      const id = `${name}#${++seq}`;
      agents.push({ id, name, role, status: "queued", startedAt: null, endedAt: null, lastActivityAt: null,
        model: info.model ?? null, ticket: info.ticket ?? null, branch: info.branch ?? null, escalatesFrom: info.escalatesFrom ?? null });
      save();
      return id;
    }, ""),
    start: safe((id: string) => { const t = now().toISOString(); update(id, { status: "running", startedAt: t, lastActivityAt: t }); }, undefined),
    // Called per stream event; writes are throttled but the timestamp keeps
    // moving while events keep coming. Only running agents have activity.
    heartbeat: safe((id: string) => {
      const a = agents.find((x) => x.id === id);
      if (!a || a.status !== "running") return;
      const t = now();
      if (a.lastActivityAt && t.getTime() - Date.parse(a.lastActivityAt) < HEARTBEAT_THROTTLE_MS) return;
      update(id, { lastActivityAt: t.toISOString() });
    }, undefined),
    finish: safe((id: string) => update(id, { status: "finished", endedAt: now().toISOString() }), undefined),
    fail: safe((id: string) => update(id, { status: "failed", endedAt: now().toISOString() }), undefined),
  };
}
