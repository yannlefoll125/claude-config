// Drop-in module: pre-instrumented, same-shaped `run`/`createSandbox`. Reads the config file
// (+ KASTELLAN_* env) and derives session facts at import, so instrumenting a main file is
// one import line: `import { run, createSandbox } from "@ylefoll/kastellan/dropin"`.
// `createDropin(sc, opts)` is the same thing over any sandcastle-shaped module (tests pass a fake).
import { execFileSync } from "node:child_process";
import { randomUUID } from "node:crypto";
import * as sandcastle from "@ai-hero/sandcastle";
import { loadConfig, variantFromEnv, type LoadOptions } from "./config.mts";
import { instrument, type InstrumentConfig, type SandcastleModule } from "./instrument.mts";

export type DropinOptions = LoadOptions & { linesChanged?: InstrumentConfig["linesChanged"] };

const headCommit = (cwd?: string): string => {
  try { return execFileSync("git", ["rev-parse", "HEAD"], { cwd, encoding: "utf8", stdio: ["ignore", "pipe", "ignore"] }).trim(); }
  catch { return "unknown"; }
};

export function createDropin(sc: SandcastleModule, opts: DropinOptions = {}) {
  const env = opts.env ?? process.env;
  const config = loadConfig(opts);
  const inst = instrument(sc, {
    session: { sessionId: randomUUID(), baseCommit: headCommit(opts.cwd), variant: variantFromEnv(env) },
    statusFile: config.paths.status,
    auditFile: config.paths.audit,
    logsDir: config.paths.logs,
    recorder: config.recorder,
    audit: config.audit.enabled,
    linesChanged: opts.linesChanged,
  });
  return { ...inst, config };
}

const dropin = createDropin(sandcastle as unknown as SandcastleModule);
export const run: typeof dropin.run = dropin.run;
export const createSandbox: typeof dropin.createSandbox = dropin.createSandbox;
export const setCycle: typeof dropin.setCycle = dropin.setCycle;
export const markFailed: typeof dropin.markFailed = dropin.markFailed;
export const config = dropin.config;
