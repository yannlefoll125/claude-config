// Driver for tests/doc-maintenance.sh: runs one scenario, prints JSON on the last line.
import { execFileSync } from "node:child_process";
import { mkdirSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { createFake, type ScriptedRun } from "./kastellan/fake-sandcastle.mts";
import { classifyDocRun, reconcileGate, reconcilerPromptArgs, runReconcilerLeg, runDocumenterLeg, scopeWarnings, withRetry } from "../kastellan/src/doc-maintenance.mts";

const [mode, repo = ""] = process.argv.slice(2);
const git = (...a: string[]) => execFileSync("git", ["-C", repo, ...a], { encoding: "utf8" }).trim();
const commit = (files: string[]) => {
  for (const f of files) {
    mkdirSync(dirname(join(repo, f)), { recursive: true });
    writeFileSync(join(repo, f), `${f} ${Math.random()}\n`);
  }
  git("add", "-A");
  git("-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "-m", "c");
  return { sha: git("rev-parse", "HEAD") };
};
const DONE = "<promise>COMPLETE</promise>";
const out = (v: unknown) => console.log(JSON.stringify(v));

if (mode === "classify") {
  git("init", "-q");
  const scenarios: Record<string, () => Parameters<typeof classifyDocRun>[1]> = {
    none: () => ({ commits: [], completionSignal: DONE }),
    updated: () => ({ commits: [commit(["CONTEXT.md", "docs/a.md"])], completionSignal: DONE }),
    escalated: () => ({ commits: [commit([".scratch/doc-upkeep/issues/01-x.md"])], completionSignal: DONE }),
    both: () => ({ commits: [commit(["docs/b.md"]), commit([".scratch/doc-upkeep/issues/02-y.md"])], completionSignal: DONE }),
    incomplete: () => ({ commits: [commit(["docs/c.md"])] }),
    outside: () => ({ commits: [commit(["docs/d.md", "src/x.ts"])], completionSignal: DONE }),
  };
  out(Object.fromEntries(Object.entries(scenarios).map(([k, f]) => [k, classifyDocRun(repo, f())])));
} else if (mode === "retry") {
  const flaky = (failures: number) => { let n = 0; return async () => { if (n++ < failures) throw new Error("boom"); return "fine"; }; };
  const r = async (failures: number, retries?: number) => {
    const s = await withRetry(flaky(failures), retries);
    return { state: s.state, attempts: s.attempts };
  };
  let calls = 0;
  const resolved = await withRetry(async () => { calls++; return "x"; });
  out({
    oneThrow: await r(1), twoThrows: await r(2), custom: await r(2, 2), none: await r(1, 0),
    successCalls: calls, successState: resolved.state,
  });
} else if (mode === "scope") {
  out(scopeWarnings(["CONTEXT.md", "docs/x/y.md", ".scratch/doc-upkeep/issues/01-a.md", "src/a.ts", "README.md"]));
}

if (mode === "leg") {
  git("init", "-q");
  const leg = async (scripts: ScriptedRun[], retries?: number) => {
    const fake = createFake(scripts);
    const sandbox = await fake.createSandbox({ branch: "b" } as never);
    const warnings: string[] = [];
    const failed: unknown[] = [];
    const r = await runDocumenterLeg({
      ticket: "T", branch: "b", repo, retries, warn: (m) => warnings.push(m),
      run: () => sandbox.run({ name: "documenter" } as never) as never,
      markFailed: (x) => failed.push(x),
    });
    return { ...r, runs: fake.log.filter((l) => l.startsWith("run:")).length, warnings: warnings.length, failed: failed.length };
  };
  const doc = (sha: string): ScriptedRun => ({ name: "documenter", commits: [sha], completionSignal: DONE });
  out({
    retrySucceeds: await leg([{ name: "documenter", failWith: "boom" }, doc(commit(["docs/r.md"]).sha)]),
    exhausts: await leg([{ name: "documenter", failWith: "a" }, { name: "documenter", failWith: "b" }]),
    noCommit: await leg([{ name: "documenter", commits: [], completionSignal: DONE }]),
    incomplete: await leg([{ name: "documenter", commits: [] }]),
    outside: await leg([doc(commit(["src/z.ts"]).sha)]),
  });
}

if (mode === "reconcile") {
  git("init", "-q", "-b", "main");
  commit(["README.md"]);
  const base = git("rev-parse", "HEAD");
  const branch = (name: string, files: string[]) => {
    git("checkout", "-q", "-b", name, base);
    commit(files);
  };
  branch("a", ["docs/shared.md", "docs/only-a.md"]);
  branch("b", ["docs/shared.md", "src/x.ts"]);
  branch("c", ["docs/only-c.md", "CONTEXT.md"]);
  branch("d", ["src/y.ts", "src/shared.ts"]);
  branch("e", ["src/shared.ts"]);
  git("checkout", "-q", "main");
  const flag = { ticket: "T1", branch: "bx", outcome: "incomplete" as const };
  const gates = {
    overlap: reconcileGate(repo, base, ["a", "b"], []),
    disjoint: reconcileGate(repo, base, ["a", "c"], []),
    codeOnlyOverlap: reconcileGate(repo, base, ["d", "e"], []),
    flagOnly: reconcileGate(repo, base, ["a", "c"], [flag]),
  };
  const leg = async (g: typeof gates.overlap, fail: boolean) => {
    const fake = createFake(fail ? [{ name: "reconciler", failWith: "boom" }] : [{ name: "reconciler", commits: [], completionSignal: DONE }]);
    const sandbox = await fake.createSandbox({ branch: "x" } as never);
    const r = await runReconcilerLeg({
      gate: g, repo, warn: () => {},
      run: () => sandbox.run({ name: "reconciler" } as never),
    });
    return { ...r, runs: fake.log.filter((l) => l.startsWith("run:")).length };
  };
  const hot = await leg(gates.flagOnly, false);
  const cold = await leg(gates.disjoint, false);
  const failing = await leg(gates.flagOnly, true);
  const ticket = failing.backstop ? await import("node:fs").then((m) => m.readFileSync(join(repo, failing.backstop!), "utf8")) : "";
  out({
    gates: Object.fromEntries(Object.entries(gates).map(([k, g]) => [k, { run: g.run, overlap: g.overlap }])),
    hot, cold, failing, ticket,
    committed: git("log", "-1", "--format=%s"),
    args: reconcilerPromptArgs(base, gates.flagOnly),
  });
}
