// Driver for tests/loop.sh: builds a temp git repo with a fixture tracker tree, drives the package's
// start function with stub handlers and the scripted fake, and prints a JSON summary on the last line
// (also when the loop exits early, e.g. on a refusal).
import { execFileSync } from "node:child_process";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { z } from "zod";
import { createFake, type ScriptedRun } from "./kastellan/fake-sandcastle.mts";
import { startLoop, type Handler } from "../kastellan/src/loop.mts";
import { taskHandler } from "../kastellan/src/task-handler.mts";

const [mode = "", repo = "", ...extraArgs] = process.argv.slice(2);
const git = (...a: string[]) => execFileSync("git", ["-C", repo, ...a], { encoding: "utf8" }).trim();
const put = (f: string, body: string) => { mkdirSync(dirname(join(repo, f)), { recursive: true }); writeFileSync(join(repo, f), body); };
const ticket = (n: string, title: string, extra: string, status = "ready-for-agent") =>
  put(`.scratch/e/issues/${n}.md`, `# ${title}\n\nStatus: ${status}\n${extra}\n\nbody of ${n}\n`);
const commitAll = (msg = "c") => { git("add", "-A"); git("-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "-m", msg); };

git("init", "-q", "-b", "main");
// The loop commits in this repo itself, with no global identity to fall back on.
git("config", "user.name", "t"); git("config", "user.email", "t@t");
put(".gitignore", ".sandcastle/status.json\n.sandcastle/logs/\n");
put(".sandcastle/audit.jsonl", "");
const taskMode = mode.startsWith("task-") ? mode.slice(5) : "";
if (taskMode) {
  ticket("01-a", "A one", "Labels: Sandcastle");
  ticket("02-b", "B two", "Labels: Sandcastle");
} else if (mode !== "empty" && mode !== "leftover-log") {
  ticket("01-a", "A one", "Type: alpha\nLabels: Sandcastle");
  ticket("02-b", "B two", "Type: beta\nLabels: Sandcastle");
  ticket("03-ctx", "Context three", "Type: alpha", "ready-for-human");
  ticket("04-blocked", "Blocked four", "Type: alpha\nLabels: Sandcastle\nBlocked by: 03");
}
const TABLES: Record<string, string> = {
  missing: "", unparseable: "pipelines: [unclosed\n", "no-envelope": "other: 1\n", "bad-shape": "pipelines:\n  alpha: 3\n  beta: {}\n",
  "no-handler": "pipelines:\n  alpha: {}\n  beta: {}\n  gamma: {}\n", "no-key": "pipelines:\n  alpha: {}\n",
  anchors: "shared: &m { model: opus }\npipelines:\n  alpha:\n    implement: *m\n  beta:\n    review:\n      <<: *m\n      extra: 1\n",
  "bad-settings": "pipelines:\n  alpha:\n    implement: { model: 5 }\n  beta: {}\n",
};
const LEG_TABLES: Record<string, string> = {
  default: "pipelines:\n  alpha: {}\n  beta: {}\n",
  override: "pipelines:\n  alpha:\n    implement: { model: x, prompt: custom/impl.md }\n  beta: {}\n",
  "missing-override": "pipelines:\n  alpha:\n    implement: { model: x, prompt: custom/nope.md }\n  beta: {}\n",
  "missing-default": "pipelines:\n  alpha: {}\n  beta: {}\n",
};
const legMode = mode.startsWith("legs-") ? mode.slice(5) : "";
if (legMode) {
  put("defaults/implement.md", "d"); put("defaults/review.md", "d"); put("custom/impl.md", "c");
  put(".sandcastle/pipelines.yaml", LEG_TABLES[legMode]!);
}
const TASK_TABLE = "pipelines:\n  task:\n    implement: { model: m-fast, escalationModel: m-esc, maxIterations: 7 }\n    review: { model: m-rev }\n    document: { model: m-doc }\n";
if (taskMode) put(".sandcastle/pipelines.yaml", TASK_TABLE);
const tableMode = mode.replace(/^table-/, "");
if (mode.startsWith("table-") && tableMode === "missing") { /* no file */ }
else if (!legMode && !taskMode) put(".sandcastle/pipelines.yaml", mode.startsWith("table-") ? TABLES[tableMode]! : "pipelines:\n  alpha: {}\n  beta: {}\n");
commitAll("init");
if (taskMode === "ahead") { git("branch", "sandcastle/e-01"); git("worktree", "prune"); put("pre.txt", "x"); git("add", "pre.txt"); const base = git("rev-parse", "HEAD"); git("-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "-m", "pre"); git("branch", "-f", "sandcastle/e-01", "HEAD"); git("reset", "-q", "--hard", base); }
process.chdir(repo);

const A = ".scratch/e/issues/01-a.md", B = ".scratch/e/issues/02-b.md";
const seen: Record<string, unknown[]> = {};
const stub = (name: string, opts: { fail?: boolean; commit?: string } = {}): Handler => ({
  name,
  run: async (tickets, ctx, settings, prompts) => {
    (seen[`${name}:settings`] ??= []).push(settings);
    (seen[`${name}:prompts`] ??= []).push(prompts);
    (seen[name] ??= []).push(tickets.map((t) => ({ id: t.id, type: t.type, title: t.plannedTitle, branch: t.branch })));
    if (opts.fail) throw new Error(`${name} exploded`);
    const completed = [];
    for (const t of tickets) {
      const sb = await ctx.createSandbox({ branch: t.branch, sandbox: ctx.sandbox, hooks: ctx.worktree.hooks, copyToWorktree: ctx.worktree.copyToWorktree });
      await sb.run({ name: `impl-${name}`, maxIterations: 1, agent: ctx.agent("m"), sandbox: ctx.sandbox, promptFile: "x.md" } as never);
      await sb.close();
      completed.push({ branch: t.branch, tickets: [{ id: t.id, title: t.plannedTitle }] });
    }
    return { completed, docFlags: opts.fail ? [] : [{ ticket: tickets[0]!.id, branch: tickets[0]!.branch, outcome: "incomplete" as const }] };
  },
});
const plan = (...issues: { id: string; title: string; branch: string }[]): ScriptedRun => ({ name: "planner", output: { issues } });
const planA = { id: A, title: "Plan A", branch: "sandcastle/e-01" };
const planB = { id: B, title: "Plan B", branch: "sandcastle/e-02" };

let scripts: ScriptedRun[] = [];
let handlers: unknown[] = [stub("alpha"), stub("beta")];
let maxCycles: number | undefined;
const capEnv = process.env.TEST_CAP;
const maxParallelSandboxes = capEnv === undefined ? undefined : capEnv === "abc" ? ("abc" as never) : Number(capEnv);
// A hold that the test releases: the runs below wait for it, and it opens after 150 ms.
const released = new Promise<void>((r) => setTimeout(r, 150));
let extraLeft = false;
if (mode.startsWith("table-")) {
  if (tableMode === "bad-settings") handlers = [{ ...stub("alpha"), settings: z.object({ implement: z.object({ model: z.string() }) }) }, stub("beta")];
  if (tableMode === "anchors") scripts = [plan(planA, planB), { name: "impl-alpha" }, { name: "impl-beta" }, plan()];
  if (tableMode === "no-handler" || tableMode === "no-key") handlers = [stub("alpha"), stub("beta")];
} else if (legMode) {
  const legs = { implement: join(repo, "defaults/implement.md"), review: join(repo, legMode === "missing-default" ? "defaults/gone.md" : "defaults/review.md") };
  handlers = [{ ...stub("alpha"), legs, settings: z.object({ implement: z.object({ model: z.string() }).strict().optional() }).strict() }, stub("beta")];
  scripts = [plan(planA), { name: "impl-alpha" }, plan()];
} else if (taskMode) {
  handlers = [taskHandler];
  const c = (file: string) => ({ commit: { file } });
  const tail = [{ name: "reviewer" }, { name: "documenter" }];
  const cases: Record<string, ScriptedRun[]> = {
    plain: [plan(planA), { name: "implementer", ...c("a.txt") }, ...tail, { name: "merger" }, { name: "reconciler" }, plan()],
    "no-commit": [plan(planA), { name: "implementer" }, { name: "implementer-escalated", ...c("a.txt") }, ...tail, { name: "merger" }, plan()],
    throws: [plan(planA), { name: "implementer", failWith: "boom" }, { name: "implementer-escalated", ...c("a.txt") }, ...tail, { name: "merger" }, plan()],
    ahead: [plan(planA), { name: "implementer" }, ...tail, { name: "merger" }, plan()],
    "nothing": [plan(planA), { name: "implementer" }, { name: "implementer-escalated" }, plan()],
    "doc-fails": [plan(planA), { name: "implementer", ...c("a.txt") }, { name: "reviewer" }, { name: "documenter", failWith: "doc boom" }, { name: "documenter", failWith: "doc boom" }, { name: "merger" }, { name: "reconciler" }, plan()],
    "two-held": [plan(planA, planB), { name: "implementer", hold: released, ...c("a.txt") }, { name: "implementer", hold: released, ...c("b.txt") }, { name: "reviewer" }, { name: "reviewer" }, { name: "documenter" }, { name: "documenter" }, { name: "merger" }, plan()],
    two: [plan(planA, planB), { name: "implementer", ...c("a.txt") }, { name: "implementer", ...c("b.txt") }, { name: "reviewer" }, { name: "reviewer" }, { name: "documenter" }, { name: "documenter" }, { name: "merger" }, plan()],
  };
  scripts = cases[taskMode]!;
} else if (mode === "select") scripts = [plan(planA), { name: "impl-alpha" }, plan()];
else if (mode === "dirty") put("stray.txt", "x");
else if (mode === "leftover-log") put(".sandcastle/audit.jsonl", '{"leftover":true}\n');
else if (mode === "bad-handler") handlers = [stub("alpha"), { name: "broken" }];
else if (mode === "planner-args") scripts = [plan()];
else if (mode === "guard") scripts = [plan(planA, { id: ".scratch/e/issues/03-ctx.md", title: "x", branch: "sandcastle/e-03" })];
else if (mode === "dispatch") {
  scripts = [plan(planA, planB), { name: "impl-alpha", commit: { file: "a.txt" } }, { name: "impl-beta", commit: { file: "b.txt" } }, { name: "merger" }, { name: "reconciler" }, plan()];
} else if (mode === "one-fails") {
  handlers = [stub("alpha"), stub("beta", { fail: true })];
  scripts = [plan(planA, planB), { name: "impl-alpha", commit: { file: "docs/shared.md" } }, { name: "merger" }, { name: "reconciler" }, plan()];
} else if (mode === "no-merge") {
  scripts = [plan(planA), { name: "impl-alpha" }, plan()];
} else if (mode === "cap-two") {
  // Two stub handlers, one ticket each, both held until released: they race for the slots.
  scripts = [plan(planA, planB), { name: "impl-alpha", hold: released, commit: { file: "a.txt" } }, { name: "impl-beta", hold: released, commit: { file: "b.txt" } }, { name: "merger" }, { name: "reconciler" }, plan()];
} else if (mode === "cap-create-fails") {
  scripts = [plan(planA, planB), { name: "impl-beta", commit: { file: "b.txt" } }, { name: "merger" }, { name: "reconciler" }, plan()];
} else if (mode === "cap-oneshot") {
  const oneshot: Handler = { name: "alpha", run: async (tickets, ctx) => {
    await ctx.run({ name: "oneshot", maxIterations: 1, agent: ctx.agent("m"), sandbox: ctx.sandbox, promptFile: "x.md" } as never);
    return { completed: [] };
  } };
  handlers = [oneshot, stub("beta")];
  scripts = [plan(planA, planB), { name: "oneshot", hold: released }, { name: "impl-beta" }, plan()];
} else if (mode === "cap") {
  maxCycles = 2;
  scripts = [plan(planA), { name: "impl-alpha" }, plan(planA), { name: "impl-alpha" }, plan(planA)];
  extraLeft = true;
}

const fake = createFake(scripts, { repo, failCreate: mode === "cap-create-fails" ? ["sandcastle/e-01"] : [] });
process.on("exit", () => {
  const names = fake.calls.map((c) => c.name);
  const call = (n: string) => fake.calls.find((c) => c.name === n)?.options as Record<string, unknown> | undefined;
  console.log(JSON.stringify({
    names, seen, extraLeft, log: git("log", "--format=%s").split("\n"),
    planner: call("planner"), merger: call("merger"), reconciler: call("reconciler"),
    calls: fake.calls.map((c) => ({ name: c.name, branch: c.branch, model: ((c.options.agent as { model?: string } | undefined)?.model), maxIterations: c.options.maxIterations, promptFile: c.options.promptFile })),
    audit: (() => { try { return readFileSync(join(repo, ".sandcastle/audit.jsonl"), "utf8").split("\n").filter(Boolean).map((l) => JSON.parse(l)); } catch { return []; } })(),
    events: fake.events, peak: fake.peak(),
    closes: fake.log.filter((l) => l.startsWith("close:")),
    branches: fake.calls.filter((c) => c.branch).map((c) => c.branch),
  }));
});
await startLoop({
  handlers: handlers as Handler[], sandbox: undefined as never, plannerModel: "m-plan", mergerModel: "m-merge",
  reconcilerModel: "m-rec", sandcastle: fake, maxCycles, maxParallelSandboxes, argv: extraArgs, worktree: { hooks: { sandbox: { onSandboxReady: [{ command: "true" }] } }, copyToWorktree: ["node_modules"] },
});
