// Scripted stand-in for @ai-hero/sandcastle (seam-2 tests); only the surface the wrapper touches is honest.
import { execFileSync } from "node:child_process";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import type { LoggingOption, RunResult, Sandbox } from "@ai-hero/sandcastle";
import type { SandcastleModule } from "../../kastellan/src/index.ts";

export type ScriptedRun = {
  /** Matched against options.name to pick the script. */
  name: string;
  commits?: string[];
  completionSignal?: string;
  /** Structured output to return (planner). */
  output?: unknown;
  /** Reject instead of resolving (sandbox crash, network error). */
  failWith?: string;
  iterations?: number;
  /** Commit this file on the run's branch (the sandbox's, else the current one) in the fake's repo. */
  commit?: { file: string; content?: string };
  /** Hold the run (after it started) until this promise settles; the test releases it. */
  hold?: Promise<void>;
};

/** One started run: its name, the options it was started with, and the sandbox branch (if any). */
export type RecordedRun = { name: string | undefined; options: Record<string, unknown>; branch?: string };

// Commit one file onto `branch` with plumbing only, so no working tree is touched.
function commitOnBranch(repo: string, branch: string | undefined, file: string, content: string): string {
  const git = (args: string[], env: NodeJS.ProcessEnv = {}, input?: string) =>
    execFileSync("git", ["-C", repo, ...args], { encoding: "utf8", input, env: { ...process.env, ...env } }).trim();
  const ref = branch ? `refs/heads/${branch}` : git(["symbolic-ref", "HEAD"]);
  let parent: string;
  try { parent = git(["rev-parse", "--verify", "-q", ref]); } catch { parent = git(["rev-parse", "HEAD"]); }
  const dir = mkdtempSync(join(tmpdir(), "fake-index-"));
  try {
    const env = { GIT_INDEX_FILE: join(dir, "index") };
    git(["read-tree", parent], env);
    const blob = git(["hash-object", "-w", "--stdin"], {}, content);
    git(["update-index", "--add", "--cacheinfo", `100644,${blob},${file}`], env);
    const tree = git(["write-tree"], env);
    const sha = git(["-c", "user.name=fake", "-c", "user.email=fake@localhost", "commit-tree", tree, "-p", parent, "-m", `fake: ${file}`]);
    git(["update-ref", ref, sha]);
    return sha;
  } finally { rmSync(dir, { recursive: true, force: true }); }
}

const resultLine = (session: string, i: number) =>
  JSON.stringify({
    type: "result",
    usage: { input_tokens: 1000 + i, output_tokens: 200 + i, cache_read_input_tokens: 50, cache_creation_input_tokens: 25 },
    modelUsage: { "claude-sonnet-5-5": { inputTokens: 1000 + i, outputTokens: 200 + i, cacheReadInputTokens: 50, cacheCreationInputTokens: 25 } },
    total_cost_usd: 0.05,
    version: "2.1.335",
    session_id: session,
  });

export function createFake(scripts: ScriptedRun[], fakeOpts: { repo?: string; failCreate?: string[] } = {}): SandcastleModule & { log: string[]; calls: RecordedRun[]; events: string[]; peak: () => number } {
  const log: string[] = [];
  /** "open:<branch>" / "close:<branch>" for sandboxes, "start:<name>" / "end:<name>" for runs. */
  const events: string[] = [];
  let open = 0, peak = 0;
  const calls: RecordedRun[] = [];
  let sessionSeq = 0;

  const take = (name: string | undefined): ScriptedRun => {
    const i = scripts.findIndex((s) => s.name === name);
    if (i === -1) throw new Error(`fake-sandcastle: no script left for run name "${name}"`);
    return scripts.splice(i, 1)[0]!;
  };

  const play = async (options: { name?: string; logging?: LoggingOption }, branch?: string): Promise<RunResult> => {
    const script = take(options.name);
    log.push(`run:${script.name}`);
    calls.push({ name: options.name, options: options as Record<string, unknown>, ...(branch ? { branch } : {}) });
    events.push(`start:${script.name}`);
    if (script.hold) await script.hold;
    const iterations = script.iterations ?? 1;
    const emit = options.logging?.type === "file" ? options.logging.onAgentStreamEvent : undefined;
    const iterationResults = [];
    for (let i = 0; i < iterations; i++) {
      const session = `sess-${++sessionSeq}`;
      emit?.({ type: "text", text: `thinking (${script.name} #${i})` } as never);
      emit?.({ type: "raw", line: resultLine(session, i) } as never);
      iterationResults.push({ sessionId: session, sessionFilePath: `/fake/transcripts/${session}.jsonl` });
    }
    if (script.failWith) { events.push(`end:${script.name}`); throw new Error(script.failWith); }
    const made = script.commit && fakeOpts.repo
      ? [commitOnBranch(fakeOpts.repo, branch, script.commit.file, script.commit.content ?? `${script.commit.file}\n`)]
      : [];
    events.push(`end:${script.name}`);
    return {
      iterations: iterationResults as never,
      completionSignal: script.completionSignal,
      stdout: `fake stdout of ${script.name}`,
      commits: [...(script.commits ?? []), ...made].map((sha) => ({ sha })),
      branch: "fake-branch",
      ...(script.output !== undefined ? { output: script.output } : {}),
    } as RunResult;
  };

  const fakeSandbox = (branch: string): Sandbox =>
    ({
      branch,
      worktreePath: `/fake/worktrees/${branch}`,
      sandboxId: undefined,
      run: (o: never) => play(o, branch),
      exec: async () => ({ exitCode: 0, stdout: "", stderr: "" }),
      interactive: async () => ({ commits: [], exitCode: 0 }),
      close: async () => {
        log.push(`close:${branch}`);
        events.push(`close:${branch}`);
        open--;
        return {};
      },
      [Symbol.asyncDispose]: async () => {},
    }) as unknown as Sandbox;

  return {
    run: (o) => play(o as never),
    createSandbox: async (options) => {
      if (fakeOpts.failCreate?.includes(options.branch!)) throw new Error(`create failed: ${options.branch}`);
      log.push(`createSandbox:${options.branch}`);
      events.push(`open:${options.branch}`);
      peak = Math.max(peak, ++open);
      return fakeSandbox(options.branch);
    },
    log,
    calls,
    events,
    peak: () => peak,
  };
}
