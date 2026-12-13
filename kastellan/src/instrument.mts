// The instrumentation wrapper: `instrument(sandcastle, config)` returns same-shaped
// `run`/`createSandbox`; callers add an optional `kastellan` judgment bag per run.
import { execFileSync } from "node:child_process";
import { join } from "node:path";
import type {
  AgentProvider,
  AgentStreamEvent,
  CreateSandboxOptions,
  LoggingOption,
  OutputObjectDefinition,
  OutputStringDefinition,
  RunOptions,
  RunResult,
  Sandbox,
  SandboxRunOptions,
  SandboxRunResult,
} from "@ai-hero/sandcastle";
import { createAudit, type AuditFacts, type AuditSession } from "./audit.mts";
import { createRecorder, type AgentInfo, type Role } from "./recorder.mts";

// ---------------------------------------------------------------------------
// The judgment bag and the result tag
// ---------------------------------------------------------------------------

/** Ids of an instrumented run, returned on its result; feed to `escalatesFrom`. */
export type RunTag = { readonly runId: string; readonly auditId: string };

/** What a run's instrumented result looks like beyond sandcastle's own shape. */
export type Tagged = { readonly kastellan: RunTag };

/** The minimal result shape assess callbacks see (RunResult and SandboxRunResult both satisfy it). */
export type AssessableResult = {
  readonly commits: { sha: string }[];
  readonly completionSignal?: string;
};

/**
 * Judgment facts the wrapper cannot derive. Everything is optional; `role`
 * defaults to the run's name, then "agent".
 * FINDING: `model` must live here — AgentProvider exposes only `name`, never
 * the model, so "facts passed, never inferred" holds for the wrapper too.
 */
export type Meta = {
  readonly role?: Role;
  readonly model?: string;
  readonly ticket?: string;
  readonly branch?: string;
  /** Tag of the run this one replaces (escalation). Mark the old leg failed via `markFailed`. */
  readonly escalatesFrom?: RunTag;
  /** Outcome-time overrides (e.g. fast leg that produced nothing → outcome: "failed"). */
  readonly assess?: (result: AssessableResult) => AuditFacts | Promise<AuditFacts>;
};

type WithMeta = { readonly kastellan?: Meta };

// ---------------------------------------------------------------------------
// Same-shaped surface: run's three overloads mirrored, sandbox delegated
// ---------------------------------------------------------------------------

/**
 * FINDING: upstream `run()` is three overloads (Output.object / Output.string /
 * none). TypeScript can't transform an overload set generically, so the wrapper
 * mirrors them by hand — a small, compile-checked maintenance point.
 */
export interface InstrumentedRun {
  <T, A extends AgentProvider>(
    options: RunOptions<A> & { output: OutputObjectDefinition<T> } & WithMeta,
  ): Promise<RunResult & { output: T } & Tagged>;
  <A extends AgentProvider>(
    options: RunOptions<A> & { output: OutputStringDefinition } & WithMeta,
  ): Promise<RunResult & { output: string } & Tagged>;
  <A extends AgentProvider>(options: RunOptions<A> & WithMeta): Promise<RunResult & Tagged>;
}

export type InstrumentedSandbox = Omit<Sandbox, "run"> & {
  run(options: SandboxRunOptions & WithMeta): Promise<SandboxRunResult & Tagged>;
};

/** The slice of the sandcastle module the wrapper consumes (the demo passes a fake). */
export type SandcastleModule = {
  run: (options: RunOptions & { output?: unknown }) => Promise<RunResult>;
  createSandbox: (options: CreateSandboxOptions) => Promise<Sandbox>;
};

// ---------------------------------------------------------------------------
// Config — decision 10/11: toggles are independent, off = null-object
// ---------------------------------------------------------------------------

export type InstrumentConfig = {
  readonly session: AuditSession;
  readonly statusFile?: string; // default .sandcastle/status.json
  readonly auditFile?: string; // default .sandcastle/audit.jsonl
  readonly logsDir?: string; // default .sandcastle/logs
  readonly recorder?: boolean; // default true
  readonly audit?: boolean; // default true
  /** Injectable for tests; default shells out to git (diff --numstat first^..last). */
  readonly linesChanged?: (shas: string[]) => number;
};

// Null objects: same surface, no writes — main.mts code is identical either way.
type Recorder = ReturnType<typeof createRecorder>;
type Audit = ReturnType<typeof createAudit>;
const noopRecorder = (): Recorder => {
  let seq = 0;
  return {
    startSession: () => {}, setCycle: () => {}, start: () => {}, heartbeat: () => {},
    finish: () => {}, fail: () => {}, queue: (name: string) => `${name}#${++seq}`,
  };
};
const noopAudit = (): Audit => {
  let seq = 0;
  return {
    startSession: () => {}, setCycle: () => {}, raw: () => {}, finish: () => {}, fail: () => {},
    start: (name: string) => `${name}#${++seq}`,
  };
};

// Lines added+deleted across a run's commits — today's linesChangedBy, verbatim.
const gitLinesChanged = (shas: string[]): number => {
  const first = shas[0], last = shas[shas.length - 1];
  if (!first || !last) return 0;
  let total = 0;
  for (const l of execFileSync("git", ["diff", "--numstat", `${first}^`, last], { encoding: "utf8" }).split("\n")) {
    const [a, d] = l.split("\t");
    total += (Number(a) || 0) + (Number(d) || 0);
  }
  return total;
};

// ---------------------------------------------------------------------------
// instrument()
// ---------------------------------------------------------------------------

export function instrument(sc: SandcastleModule, cfg: InstrumentConfig) {
  const recorder = cfg.recorder === false ? noopRecorder() : createRecorder(cfg.statusFile ?? ".sandcastle/status.json");
  const audit = cfg.audit === false ? noopAudit() : createAudit(cfg.auditFile ?? ".sandcastle/audit.jsonl");
  const logsDir = cfg.logsDir ?? ".sandcastle/logs";
  const linesChanged = cfg.linesChanged ?? gitLinesChanged;
  recorder.startSession();
  audit.startSession(cfg.session);

  // Our file logging, merged with whatever the caller asked for.
  // FINDING: stream callbacks are file-mode only upstream, so a caller who
  // insists on `{ type: "stdout" }` loses heartbeat and token capture — the
  // wrapper honors their choice and degrades (recorded, not solved, here).
  const mergeLogging = (
    caller: LoggingOption | undefined,
    path: string,
    hook: (e: AgentStreamEvent) => void,
  ): LoggingOption => {
    if (caller?.type === "stdout") return caller;
    return {
      type: "file",
      path: caller?.type === "file" ? caller.path : path,
      verbose: caller?.type === "file" ? caller.verbose : undefined,
      onAgentStreamEvent: (e) => {
        hook(e);
        if (caller?.type === "file") caller.onAgentStreamEvent?.(e);
      },
    };
  };

  // The whole of main.mts's tracked() + beat(), as one mechanical wrapper.
  const exec = async <R extends AssessableResult & { iterations: unknown }>(
    options: { name?: string; logging?: LoggingOption },
    meta: Meta,
    go: (logging: LoggingOption) => Promise<R>,
  ): Promise<R & Tagged> => {
    const role: Role = meta.role ?? options.name ?? "agent";
    const name = options.name ?? role;
    const info: AgentInfo = { model: meta.model, ticket: meta.ticket, branch: meta.branch, escalatesFrom: meta.escalatesFrom?.runId };
    const runId = recorder.queue(name, role, info);
    recorder.start(runId);
    const auditId = audit.start(name, role, { ...info, escalatesFrom: meta.escalatesFrom?.auditId });
    const logging = mergeLogging(options.logging, join(logsDir, `${runId.replace(/\W+/g, "-")}.log`), (e) => {
      recorder.heartbeat(runId);
      if (e.type === "raw" && e.line) audit.raw(auditId, e.line);
    });
    try {
      const result = await go(logging);
      recorder.finish(runId);
      let facts: AuditFacts = {};
      try { facts = (await meta.assess?.(result)) ?? {}; } catch { /* best-effort */ }
      if (role === "reviewer" && facts.linesChanged === undefined) {
        try { facts = { ...facts, linesChanged: linesChanged(result.commits.map((c) => c.sha)) }; } catch { /* best-effort */ }
      }
      audit.finish(auditId, result.iterations as never, {
        completionSignal: result.completionSignal,
        commits: result.commits.map((c) => c.sha),
        ...facts,
      });
      return Object.assign(result, { kastellan: { runId, auditId } });
    } catch (e) {
      recorder.fail(runId);
      audit.fail(auditId);
      throw e;
    }
  };

  const run = (async (options: RunOptions & { output?: unknown } & WithMeta) => {
    const { kastellan: meta = {}, ...rest } = options;
    return exec(rest, meta, (logging) => sc.run({ ...rest, logging }));
  }) as InstrumentedRun;

  // FINDING: Sandbox must be delegated member-by-member (its methods may live on a
  // prototype, so spread is unsafe). Typed delegation means an upstream addition to
  // the interface fails compile here — a feature, not a bug, for a thin layer.
  const wrapSandbox = (sb: Sandbox, defaults: Meta): InstrumentedSandbox => ({
    branch: sb.branch,
    worktreePath: sb.worktreePath,
    sandboxId: sb.sandboxId,
    interactive: (o) => sb.interactive(o),
    exec: (c, o) => sb.exec(c, o),
    close: () => sb.close(),
    [Symbol.asyncDispose]: () => sb[Symbol.asyncDispose](),
    run: async (options) => {
      const { kastellan: meta = {}, ...rest } = options;
      return exec(rest, { ...defaults, ...meta }, (logging) => sb.run({ ...rest, logging }));
    },
  });

  const createSandbox = async (options: CreateSandboxOptions & WithMeta): Promise<InstrumentedSandbox> => {
    const { kastellan: defaults = {}, ...rest } = options;
    const sb = await sc.createSandbox(rest);
    return wrapSandbox(sb, { branch: rest.branch, ...defaults });
  };

  return {
    run,
    createSandbox,
    /** Advance the plan cycle on both streams. */
    setCycle: (cycle: number, max?: number) => { recorder.setCycle(cycle, max); audit.setCycle(cycle); },
    /** Mark an already-finished leg failed on the live dashboard (today's `recorder.fail(fastId)` at escalation). */
    markFailed: (tag: RunTag) => recorder.fail(tag.runId),
  };
}
