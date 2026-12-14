// Driver for tests/documentation.sh: the shipped `documentation` handler run through the loop's start
// function with the scripted fake. Prints a JSON summary on the last line.
import { execFileSync } from "node:child_process";
import { mkdirSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { createFake, type ScriptedRun } from "./kastellan/fake-sandcastle.mts";
import { startLoop, type Handler } from "../kastellan/src/loop.mts";
import { documentationHandler } from "../kastellan/src/handlers/documentation.mts";

const [mode = "", repo = ""] = process.argv.slice(2);
const git = (...a: string[]) => execFileSync("git", ["-C", repo, ...a], { encoding: "utf8" }).trim();
const put = (f: string, body: string) => { mkdirSync(dirname(join(repo, f)), { recursive: true }); writeFileSync(join(repo, f), body); };
const D = (n: number) => `.scratch/e/issues/0${n}-d.md`;

git("init", "-q", "-b", "main");
// The loop commits in this repo itself, with no global identity to fall back on.
git("config", "user.name", "t"); git("config", "user.email", "t@t");
put(".gitignore", ".sandcastle/status.json\n.sandcastle/logs/\n");
put(".sandcastle/audit.jsonl", "");
for (const n of [1, 2, 3]) put(D(n), `# Doc ${n}\n\nStatus: ready-for-agent\nType: documentation\nLabels: Sandcastle\n\nbody\n`);
if (mode === "with-task") put(".scratch/e/issues/04-t.md", "# T four\n\nStatus: ready-for-agent\nType: task\nLabels: Sandcastle\n\nbody\n");
put(".sandcastle/pipelines.yaml",
  "pipelines:\n  documentation:\n    implement: { model: doc-impl, maxIterations: 7 }\n    review: { model: doc-rev }\n" +
  (mode === "with-task" ? "  task: {}\n" : ""));
git("add", "-A"); git("-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "-m", "init");
process.chdir(repo);

const BR = "sandcastle/documentation";
const plan = (ids: number[]): ScriptedRun => ({
  name: "planner", output: { issues: ids.map((n) => ({ id: D(n), title: `Plan ${n}`, branch: `planner-chose-${n}` })) },
});
const impl = (file?: string, extra: Partial<ScriptedRun> = {}): ScriptedRun =>
  ({ name: "implementer", ...(file ? { commit: { file } } : {}), ...extra });

const handlers: Handler[] = [documentationHandler];
let scripts: ScriptedRun[] = [];
if (mode === "happy") scripts = [plan([1, 2, 3]), impl("docs/a.md"), impl("docs/b.md"), impl("docs/c.md"), { name: "reviewer" }, { name: "merger" }, plan([])];
if (mode === "failures") scripts = [plan([1, 2, 3]), impl(), impl(undefined, { failWith: "boom" }), impl("docs/c.md"), { name: "reviewer" }, { name: "merger" }, plan([])];
if (mode === "nothing") scripts = [plan([1, 2]), impl(), impl(), plan([])];
if (mode === "with-task") {
  handlers.push({
    name: "task",
    run: async (tickets, ctx) => {
      const sb = await ctx.createSandbox({ branch: "sandcastle/t-04", sandbox: ctx.sandbox });
      await sb.run({ name: "task-impl", maxIterations: 1, agent: ctx.agent("m"), sandbox: ctx.sandbox, promptFile: "x.md" } as never);
      await sb.close();
      return { completed: [{ branch: "sandcastle/t-04", tickets: [{ id: tickets[0]!.id, title: "T" }] }] };
    },
  });
  scripts = [
    { name: "planner", output: { issues: [...plan([1]).output!["issues" as never] as never[], { id: ".scratch/e/issues/04-t.md", title: "T", branch: "sandcastle/t-04" }] } },
    impl("docs/shared.md"), { name: "task-impl", commit: { file: "docs/shared.md", content: "other\n" } },
    { name: "reviewer" }, { name: "merger" }, { name: "reconciler" }, plan([]),
  ];
}

const fake = createFake(scripts, { repo });
process.on("exit", () => {
  const byName = (n: string) => fake.calls.filter((c) => c.name === n).map((c) => ({ ...c.options, branch: c.branch }));
  console.log(JSON.stringify({
    log: fake.log, names: fake.calls.map((c) => c.name),
    impl: byName("implementer"), reviewer: byName("reviewer"), merger: byName("merger"),
    left: scripts.map((s) => s.name),
    audit: git("show", "HEAD:.sandcastle/audit.jsonl").split("\n").filter(Boolean).map((l) => JSON.parse(l))
      .map((r) => ({ role: r.role, model: r.model, ticket: r.ticket, branch: r.branch, outcome: r.outcome })),
  }, (k, v) => (k === "agent" || k === "sandbox" || k === "logging" ? undefined : v)));
});
await startLoop({
  handlers, sandbox: undefined as never, plannerModel: "m-plan", mergerModel: "m-merge", reconcilerModel: "m-rec",
  sandcastle: fake, maxCycles: 3, argv: [], worktree: {},
});
