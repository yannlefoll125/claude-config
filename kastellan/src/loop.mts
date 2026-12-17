// The loop: one self-contained unit with a start function. Given the handlers a project registers and
// the project-dependent options, it runs the whole cycle: start-up guards and housekeeping, one
// work-list snapshot, the planner, the plan guard, dispatch to handlers by ticket type, the merge
// and the reconcile. Nothing else in the package depends on it.
import { execFileSync, spawn } from "node:child_process";
import { once } from "node:events";
import { existsSync, readFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { parseArgs } from "node:util";
import { fileURLToPath } from "node:url";
import * as realSandcastle from "@ai-hero/sandcastle";
import type { AgentProvider, CreateSandboxOptions, SandboxProvider } from "@ai-hero/sandcastle";
import { z } from "zod";
import { commitAuditLog, guardDirtyTree } from "./audit-git.mts";
import { reconcileGate, reconcilerPromptArgs, runReconcilerLeg, type DocFailureFlag } from "./doc-maintenance.mts";
import { createDropin } from "./dropin.mts";
import type { InstrumentedRun, InstrumentedSandbox, Meta, SandcastleModule } from "./instrument.mts";
import { createLimiter, type Limiter } from "./limiter.mts";
import { loadPipelineTable, PIPELINES_FILE } from "./pipelines.mts";
import { listOpen, listReady, type Ticket } from "./tracker.ts";

export const DEFAULT_MAX_CYCLES = 100;

/** The worktree set-up: hooks run in each worktree sandbox, and files copied into it. */
export interface WorktreeSetup {
  hooks?: CreateSandboxOptions["hooks"];
  copyToWorktree?: string[];
}

/** A work-list entry plus the planner's title and branch. */
export interface PlannedTicket extends Ticket {
  plannedTitle: string;
  branch: string;
}

/** What a handler is given to start instrumented runs and sandboxes. */
export interface HandlerContext {
  run: InstrumentedRun;
  createSandbox: (options: CreateSandboxOptions & { kastellan?: Meta }) => Promise<InstrumentedSandbox>;
  sandbox: SandboxProvider;
  worktree: WorktreeSetup;
  /** The agent provider for a model name. */
  agent: (model: string) => AgentProvider;
  /** True when the branch has commits the current branch lacks. */
  isAheadOfHead: (branch: string) => Promise<boolean>;
  /** Mark an already-finished leg failed on the dashboard. */
  markFailed: ReturnType<typeof createDropin>["markFailed"];
}

/** A branch a handler completed and the tickets to close on it. */
export interface CompletedBranch {
  branch: string;
  tickets: { id: string; title: string }[];
}

export interface HandlerResult {
  completed: CompletedBranch[];
  docFlags?: DocFailureFlag[];
}

/** A handler: the pipeline name is the ticket type it handles. It never merges or closes. */
export interface Handler {
  name: string;
  /** Optional settings schema (a Standard Schema validator). */
  settings?: unknown;
  /** Legs by name, each with the absolute path of its default prompt file. */
  legs?: Record<string, string>;
  /** `settings` is the pipeline's table entry: validated by `settings` when the handler has a schema
   *  (the loop-owned `prompt` items are removed first). `prompts` holds one absolute path per declared leg. */
  run: (tickets: PlannedTicket[], ctx: HandlerContext, settings?: unknown, prompts?: Record<string, string>) => Promise<HandlerResult>;
}

export interface LoopOptions {
  handlers: Handler[];
  sandbox: SandboxProvider;
  worktree?: WorktreeSetup;
  plannerModel: string;
  mergerModel: string;
  reconcilerModel: string;
  maxCycles?: number;
  /** The most ticket sandboxes (and handler one-shot runs) open at once. Absent: no cap. A positive integer. */
  maxParallelSandboxes?: number;
  /** The Sandcastle module to drive; default is the real one. Runs are instrumented either way. */
  sandcastle?: SandcastleModule;
  /** Working directory of the project; default ".". */
  cwd?: string;
  /** The pipeline table; default the package's standard location under `cwd`. */
  pipelinesFile?: string;
  /** Process arguments to read `--pipelines` from; default the process's own. */
  argv?: string[];
}

const PROMPTS = join(dirname(fileURLToPath(import.meta.url)), "prompts");
/** Absolute path of a prompt shipped inside the package. */
export const shippedPrompt = (name: string): string => join(PROMPTS, name);

const planSchema = z.object({
  issues: z.array(z.object({ id: z.string(), title: z.string(), branch: z.string() })),
});

export function refuse(message: string): never {
  console.error(message);
  process.exit(1);
}

/** Refuse (naming it) any registered handler without a name and a run function, or a bad settings entry. */
export function checkHandlers(handlers: unknown): Handler[] {
  if (!Array.isArray(handlers)) refuse("kastellan loop: handlers must be an array of { name, settings?, run }");
  const seen = new Set<string>();
  handlers.forEach((h: unknown, i) => {
    const o = h as { name?: unknown; run?: unknown; settings?: unknown } | null;
    const label = typeof o?.name === "string" && o.name ? `"${o.name}"` : `#${i}`;
    if (typeof o !== "object" || o === null || typeof o.name !== "string" || !o.name || typeof o.run !== "function")
      refuse(`kastellan loop: handler ${label} is malformed: a handler needs a name and a run function`);
    const legs = (o as { legs?: unknown }).legs;
    if (legs !== undefined && (typeof legs !== "object" || legs === null || Array.isArray(legs) ||
      Object.values(legs).some((p) => typeof p !== "string" || !p)))
      refuse(`kastellan loop: handler ${label} is malformed: legs must map leg names to prompt file paths`);
    if (o.settings !== undefined && (typeof o.settings !== "object" || o.settings === null))
      refuse(`kastellan loop: handler ${label} is malformed: settings must be a schema`);
    if (seen.has(o.name)) refuse(`kastellan loop: handler "${o.name}" is registered twice`);
    seen.add(o.name);
  });
  return handlers as Handler[];
}

const git = (cwd: string, args: string[]) => execFileSync("git", args, { cwd, encoding: "utf8" });

// createSandbox() reuses an existing branch of the requested name, so a leftover sandcastle/* branch at
// or behind HEAD would check out a stale tree. Delete those (and their worktrees); a branch ahead of HEAD
// carries unmerged work and is kept.
function deleteStaleSandcastleBranches(cwd: string): void {
  git(cwd, ["worktree", "prune"]);
  const stale = git(cwd, ["for-each-ref", "--format=%(refname:short)", "--merged=HEAD", "refs/heads/sandcastle/"])
    .split("\n").filter(Boolean);
  if (stale.length === 0) return;
  const worktreeFor = new Map<string, string>();
  let path = "";
  for (const line of git(cwd, ["worktree", "list", "--porcelain"]).split("\n")) {
    if (line.startsWith("worktree ")) path = line.slice("worktree ".length);
    else if (line.startsWith("branch refs/heads/")) worktreeFor.set(line.slice("branch refs/heads/".length), path);
  }
  for (const branch of stale) {
    const worktree = worktreeFor.get(branch);
    if (worktree) {
      console.log(`Removing leftover worktree ${worktree}`);
      git(cwd, ["worktree", "remove", "--force", worktree]);
    }
    console.log(`Deleting stale branch ${branch} (at or behind HEAD)`);
    git(cwd, ["branch", "-D", branch]);
  }
}

const makeIsAheadOfHead = (cwd: string) => async (branch: string): Promise<boolean> => {
  const child = spawn("git", ["rev-list", "--count", `HEAD..${branch}`], { cwd, stdio: ["ignore", "pipe", "inherit"] });
  const closed = once(child, "close");
  let count = "";
  for await (const chunk of child.stdout) count += String(chunk);
  await closed;
  return child.exitCode === 0 && Number(count.trim()) > 0;
};

const renderTickets = (tickets: Ticket[], empty: string): string =>
  tickets.length === 0
    ? empty
    : tickets.map((t) => `${t.id}\n\n${readFileSync(t.id, "utf8").trimEnd()}`).join("\n\n---\n\n");

class Refusal extends Error {}

type StandardSchema = { "~standard": { validate: (v: unknown) => unknown } };
const isStandardSchema = (s: unknown): s is StandardSchema =>
  typeof (s as StandardSchema | undefined)?.["~standard"]?.validate === "function";

/** Checks the table against the handlers, validates each pipeline's settings, and returns them by name. */
async function validateTable(file: string, handlers: Handler[]): Promise<{ settings: Map<string, unknown>; overrides: Map<string, Record<string, unknown>> }> {
  let table;
  try { table = loadPipelineTable(file); } catch (e) { throw new Refusal(e instanceof Error ? e.message : String(e)); }
  const registered = new Set(handlers.map((h) => h.name));
  for (const name of Object.keys(table))
    if (!registered.has(name)) throw new Refusal(`kastellan loop: ${file} names pipeline "${name}", which has no registered handler`);
  for (const h of handlers)
    if (!(h.name in table)) throw new Refusal(`kastellan loop: handler "${h.name}" has no entry under \`pipelines\` in ${file}`);
  const settings = new Map<string, unknown>();
  const overrides = new Map<string, Record<string, unknown>>();
  for (const h of handlers) {
    // `prompt` inside a leg's item belongs to the loop: take it out before the handler's schema sees it.
    const items: Record<string, unknown> = { ...table[h.name] };
    const found: Record<string, unknown> = {};
    for (const leg of Object.keys(h.legs ?? {})) {
      const item = items[leg];
      if (typeof item === "object" && item !== null && !Array.isArray(item) && "prompt" in item) {
        const { prompt, ...rest } = item as Record<string, unknown>;
        found[leg] = prompt;
        items[leg] = rest;
      }
    }
    overrides.set(h.name, found);
    let value: unknown = items;
    if (h.settings !== undefined) {
      if (!isStandardSchema(h.settings)) throw new Refusal(`kastellan loop: handler "${h.name}" is malformed: settings must be a schema`);
      const result = (await h.settings["~standard"].validate(value)) as
        { issues?: readonly { message: string; path?: readonly (PropertyKey | { key: PropertyKey })[] }[]; value?: unknown };
      if (result.issues) {
        const lines = result.issues.map((i) => {
          const path = (i.path ?? []).map((k) => String(typeof k === "object" ? k.key : k));
          return `  item ${path[0] ? `"${path[0]}"` : "(whole pipeline)"}${path.length > 1 ? ` (${path.join(".")})` : ""}: ${i.message}`;
        });
        throw new Refusal(`kastellan loop: settings of pipeline "${h.name}" in ${file} are invalid:\n${lines.join("\n")}`);
      }
      value = result.value;
    }
    settings.set(h.name, value);
  }
  return { settings, overrides };
}

/** One absolute prompt path per declared leg of each selected handler; refuses when a file is missing. */
function resolvePrompts(
  cwd: string, file: string, handlers: Handler[], overrides: Map<string, Record<string, unknown>>,
): Map<string, Record<string, string>> {
  const out = new Map<string, Record<string, string>>();
  for (const h of handlers) {
    const prompts: Record<string, string> = {};
    for (const [leg, def] of Object.entries(h.legs ?? {})) {
      const where = `kastellan loop: pipeline "${h.name}", leg "${leg}"`;
      const override = overrides.get(h.name)?.[leg];
      if (override !== undefined && (typeof override !== "string" || !override))
        throw new Refusal(`${where}: \`prompt\` in ${file} must be a file path`);
      const source = override === undefined ? def : override as string;
      const path = resolve(cwd, source);
      if (!existsSync(path))
        throw new Refusal(`${where}: ${override === undefined ? "default prompt" : "prompt"} file ${source} does not exist`);
      prompts[leg] = path;
    }
    out.set(h.name, prompts);
  }
  return out;
}

/** The selected pipeline names: `--pipelines a,b`, or every table key when the flag is absent. */
function selectPipelines(argv: string[], all: string[]): string[] {
  const { values } = parseArgs({ args: argv, options: { pipelines: { type: "string" } }, strict: false, allowPositionals: true });
  const raw = values.pipelines;
  if (raw === undefined) return all;
  const names = typeof raw === "string" ? raw.split(",").map((n) => n.trim()).filter(Boolean) : [];
  if (names.length === 0) throw new Refusal(`kastellan loop: --pipelines needs names; valid names: ${all.join(", ")}`);
  const unknown = names.filter((n) => !all.includes(n));
  if (unknown.length > 0)
    throw new Refusal(`kastellan loop: unknown pipeline ${unknown.map((n) => `"${n}"`).join(", ")} in --pipelines; valid names: ${all.join(", ")}`);
  return [...new Set(names)];
}

const CAP_FLAG = "the --max-parallel flag";
const CAP_ENV = "the KASTELLAN_MAX_PARALLEL environment variable";
const CAP_OPTION = "the thin entry's maxParallelSandboxes option";

/** The cap and where it came from: the flag, then the variable, then the thin entry's option. Only the winner is validated. */
function resolveCap(argv: string[], env: NodeJS.ProcessEnv, option: unknown): { cap: number; source: string } | undefined {
  const { values } = parseArgs({ args: argv, options: { "max-parallel": { type: "string" } }, strict: false, allowPositionals: true });
  const flag = values["max-parallel"];

  let value: unknown;
  let source: string;
  if (flag !== undefined) {
    value = flag === true ? "" : flag; // a flag with no value parses as `true`
    source = CAP_FLAG;
  } else if (env.KASTELLAN_MAX_PARALLEL !== undefined) {
    value = env.KASTELLAN_MAX_PARALLEL;
    source = CAP_ENV;
  } else if (option !== undefined) {
    value = option;
    source = CAP_OPTION;
  } else {
    return undefined;
  }

  // Strings must be plain digits ("2.5", "abc", "" and "-1" are not); numbers from the option are checked as given.
  const cap = typeof value === "string" ? (/^\d+$/.test(value) ? Number(value) : NaN) : value;
  if (typeof cap !== "number" || !Number.isInteger(cap) || cap < 1)
    throw new Refusal(`kastellan loop: the parallel cap must be a positive integer; got ${value === "" ? '""' : String(value)} from ${source}`);
  return { cap, source };
}

/** Wraps the handler-facing `createSandbox` and `run` so they hold a slot: a sandbox until it closes, a run for its duration. */
function capContext(ctx: HandlerContext, limiter: Limiter): HandlerContext {
  const createSandbox: HandlerContext["createSandbox"] = async (options) => {
    const release = await limiter.acquire(options.branch ?? "(unnamed sandbox)");
    let sb: InstrumentedSandbox;
    try { sb = await ctx.createSandbox(options); } catch (e) { release(); throw e; }
    return {
      ...sb,
      close: async () => { try { return await sb.close(); } finally { release(); } },
      [Symbol.asyncDispose]: async () => { try { await sb[Symbol.asyncDispose](); } finally { release(); } },
    };
  };
  const run = (async (options: { name?: string }) => {
    const release = await limiter.acquire(options.name ?? "(one-shot run)");
    try { return await (ctx.run as (o: unknown) => Promise<unknown>)(options); } finally { release(); }
  }) as InstrumentedRun;
  return { ...ctx, createSandbox, run };
}

/** Runs the loop. A refusal prints its message and exits non-zero (after the audit log is committed). */
export async function startLoop(opts: LoopOptions): Promise<void> {
  try {
    await cycles(opts);
  } catch (e) {
    if (e instanceof Refusal) refuse(e.message);
    throw e;
  }
}

async function cycles(opts: LoopOptions): Promise<void> {
  const cwd = opts.cwd ?? ".";
  const handlers = checkHandlers(opts.handlers);
  const maxCycles = opts.maxCycles ?? DEFAULT_MAX_CYCLES;
  const worktree = opts.worktree ?? {};

  const tableFile = opts.pipelinesFile ?? resolve(cwd, PIPELINES_FILE);
  const { settings, overrides } = await validateTable(tableFile, handlers);
  const argv = opts.argv ?? process.argv.slice(2);
  const types = selectPipelines(argv, handlers.map((h) => h.name));
  const capped = resolveCap(argv, process.env, opts.maxParallelSandboxes);
  const prompts = resolvePrompts(cwd, tableFile, handlers.filter((h) => types.includes(h.name)), overrides);

  // Only a leftover dirty audit log is auto-committed; any other dirt refuses, before any agent runs.
  const dirty = guardDirtyTree(cwd);
  if (dirty) refuse("Working tree is dirty — commit or stash before running Sandcastle:\n" + dirty);

  const sc = opts.sandcastle ?? (realSandcastle as unknown as SandcastleModule);
  const dropin = createDropin(sc, { cwd });
  const { run, createSandbox, setCycle, markFailed } = dropin;
  const agent = (model: string): AgentProvider => realSandcastle.claudeCode(model);
  const isAheadOfHead = makeIsAheadOfHead(cwd);
  let ctx: HandlerContext = { run, createSandbox, sandbox: opts.sandbox, worktree, agent, isAheadOfHead, markFailed };
  if (capped !== undefined) {
    const { cap, source } = capped;
    console.log(`Parallel ticket sandboxes capped at ${cap} (from ${source}).`);
    ctx = capContext(ctx, createLimiter(cap, {
      onWait: (label, open) => console.log(`  ${label} waits for a sandbox slot (${open} open, cap ${cap}).`),
      onGrant: (label) => console.log(`  ${label} got its sandbox slot.`),
    }));
  }

  try {
    for (let cycle = 1; cycle <= maxCycles; cycle++) {
      console.log(`\n=== Iteration ${cycle}/${maxCycles} ===\n`);
      setCycle(cycle, maxCycles);
      deleteStaleSandcastleBranches(cwd);

      // One snapshot per cycle: the work list for the registered handlers, and the open tickets.
      const workList = listReady(types);
      const open = listOpen();
      if (workList.length === 0) {
        console.log("No tickets on the work list. Exiting.");
        break;
      }
      const inWork = new Set(workList.map((t) => t.id));
      const context = open.filter((t) => !inWork.has(t.id));

      const plan = await run({
        kastellan: { role: "planner", model: opts.plannerModel },
        sandbox: opts.sandbox,
        name: "planner",
        maxIterations: 1,
        agent: agent(opts.plannerModel),
        promptFile: shippedPrompt("plan-prompt.md"),
        promptArgs: {
          WORK_LIST: renderTickets(workList, "(none)"),
          CONTEXT: renderTickets(context, "(none)"),
          PIPELINES: types.join(", "),
        },
        output: realSandcastle.Output.object({ tag: "plan", schema: planSchema }),
      });

      const byId = new Map(workList.map((t) => [t.id, t]));
      const planned: PlannedTicket[] = [];
      for (const p of plan.output.issues) {
        const entry = byId.get(p.id);
        if (!entry) throw new Refusal(`kastellan loop: the plan names "${p.id}", which is not on the work list; stopping`);
        planned.push({ ...entry, plannedTitle: p.title, branch: p.branch });
      }
      if (planned.length === 0) {
        console.log("Nothing planned. Exiting.");
        break;
      }
      console.log(`Planning complete. ${planned.length} ticket(s):`);
      for (const t of planned) console.log(`  ${t.id}: ${t.plannedTitle} → ${t.branch}`);

      // Dispatch by the work-list entry's type; handlers run concurrently, one failing cancels none.
      const handled = handlers.filter((h) => types.includes(h.name) && planned.some((t) => t.type === h.name));
      const settled = await Promise.allSettled(
        handled.map((h) => h.run(planned.filter((t) => t.type === h.name), ctx, settings.get(h.name), prompts.get(h.name) ?? {})),
      );
      const completed: CompletedBranch[] = [];
      const docFlags: DocFailureFlag[] = [];
      settled.forEach((s, i) => {
        if (s.status === "rejected") console.error(`  ✗ handler ${handled[i]!.name} failed: ${s.reason}`);
        else {
          completed.push(...s.value.completed);
          docFlags.push(...(s.value.docFlags ?? []));
        }
      });

      // Only branches still ahead of the current branch go to the merger.
      const ahead = await Promise.all(completed.map((c) => isAheadOfHead(c.branch)));
      const toMerge = completed.filter((_, i) => ahead[i]);
      if (toMerge.length === 0) {
        console.log("No branches ahead of HEAD. Nothing to merge.");
        continue;
      }

      const preMergeHead = git(cwd, ["rev-parse", "HEAD"]).trim();
      await run({
        kastellan: { role: "merger", model: opts.mergerModel },
        sandbox: opts.sandbox,
        name: "merger",
        maxIterations: 1,
        agent: agent(opts.mergerModel),
        promptFile: shippedPrompt("merge-prompt.md"),
        promptArgs: {
          BRANCHES: toMerge.map((c) => `- ${c.branch}`).join("\n"),
          ISSUES: toMerge.flatMap((c) => c.tickets).map((t) => `- ${t.id}: ${t.title}`).join("\n"),
        },
      });
      console.log("\nBranches merged.");

      const gate = reconcileGate(cwd, preMergeHead, toMerge.map((c) => c.branch), docFlags);
      const reconciled = await runReconcilerLeg({
        gate,
        repo: cwd,
        run: () =>
          run({
            kastellan: { role: "reconciler", model: opts.reconcilerModel },
            sandbox: opts.sandbox,
            name: "reconciler",
            maxIterations: 1,
            agent: agent(opts.reconcilerModel),
            promptFile: shippedPrompt("reconcile-prompt.md"),
            promptArgs: reconcilerPromptArgs(preMergeHead, gate),
          }),
      });
      if (reconciled.backstop) console.log(`  backstop ticket: ${reconciled.backstop}`);
    }
  } finally {
    try { commitAuditLog(cwd); } catch (e) { console.error("audit: commit failed", e instanceof Error ? e.message : e); }
  }
  console.log("\nAll done.");
}
