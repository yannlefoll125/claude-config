// Scripted stand-in for @ai-hero/sandcastle (seam-2 tests); only the surface the wrapper touches is honest.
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
};

const resultLine = (session: string, i: number) =>
  JSON.stringify({
    type: "result",
    usage: { input_tokens: 1000 + i, output_tokens: 200 + i, cache_read_input_tokens: 50, cache_creation_input_tokens: 25 },
    modelUsage: { "claude-sonnet-5-5": { inputTokens: 1000 + i, outputTokens: 200 + i, cacheReadInputTokens: 50, cacheCreationInputTokens: 25 } },
    total_cost_usd: 0.05,
    version: "2.1.335",
    session_id: session,
  });

export function createFake(scripts: ScriptedRun[]): SandcastleModule & { log: string[] } {
  const log: string[] = [];
  let sessionSeq = 0;

  const take = (name: string | undefined): ScriptedRun => {
    const i = scripts.findIndex((s) => s.name === name);
    if (i === -1) throw new Error(`fake-sandcastle: no script left for run name "${name}"`);
    return scripts.splice(i, 1)[0]!;
  };

  const play = async (options: { name?: string; logging?: LoggingOption }): Promise<RunResult> => {
    const script = take(options.name);
    log.push(`run:${script.name}`);
    const iterations = script.iterations ?? 1;
    const emit = options.logging?.type === "file" ? options.logging.onAgentStreamEvent : undefined;
    const iterationResults = [];
    for (let i = 0; i < iterations; i++) {
      const session = `sess-${++sessionSeq}`;
      emit?.({ type: "text", text: `thinking (${script.name} #${i})` } as never);
      emit?.({ type: "raw", line: resultLine(session, i) } as never);
      iterationResults.push({ sessionId: session, sessionFilePath: `/fake/transcripts/${session}.jsonl` });
    }
    if (script.failWith) throw new Error(script.failWith);
    return {
      iterations: iterationResults as never,
      completionSignal: script.completionSignal,
      stdout: `fake stdout of ${script.name}`,
      commits: (script.commits ?? []).map((sha) => ({ sha })),
      branch: "fake-branch",
      ...(script.output !== undefined ? { output: script.output } : {}),
    } as RunResult;
  };

  const fakeSandbox = (branch: string): Sandbox =>
    ({
      branch,
      worktreePath: `/fake/worktrees/${branch}`,
      sandboxId: undefined,
      run: play,
      exec: async () => ({ exitCode: 0, stdout: "", stderr: "" }),
      interactive: async () => ({ commits: [], exitCode: 0 }),
      close: async () => {
        log.push(`close:${branch}`);
        return {};
      },
      [Symbol.asyncDispose]: async () => {},
    }) as unknown as Sandbox;

  return {
    run: play,
    createSandbox: async (options) => {
      log.push(`createSandbox:${options.branch}`);
      return fakeSandbox(options.branch);
    },
    log,
  };
}
