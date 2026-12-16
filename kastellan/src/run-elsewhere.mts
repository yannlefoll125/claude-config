// The launcher: wraps the loop's start in the thin entry. With no run directory set it only calls
// the wrapped function. With one, it runs the function in a clone of the main repo (the run copy)
// and brings the commits back: push to `kastellan/run/<source branch>`, then merge into the source
// branch. Content moves between the two by git only.
import { execFileSync, spawn } from "node:child_process";
import { constants as osConstants } from "node:os";
import { closeSync, copyFileSync, existsSync, mkdirSync, openSync, readdirSync, readFileSync, realpathSync, rmSync, writeFileSync } from "node:fs";
import { dirname, isAbsolute, relative, resolve } from "node:path";
import { AUDIT_LOG_PATH, commitAuditLog } from "./audit-git.mts";

const git = (cwd: string, ...args: string[]): string =>
  execFileSync("git", ["-C", cwd, ...args], { encoding: "utf8", stdio: ["ignore", "pipe", "pipe"] }).trim();

const tryGit = (cwd: string, ...args: string[]): string | undefined => {
  try { return git(cwd, ...args); } catch { return undefined; }
};

/** Takes `--run-dir <dir>` / `--run-dir=<dir>` out of `argv` (in place) and returns its value. */
function takeRunDirFlag(argv: string[]): string | undefined {
  let value: string | undefined;
  for (let i = 2; i < argv.length; ) {
    const a = argv[i]!;
    if (a === "--run-dir") { value = argv[i + 1]; argv.splice(i, 2); }
    else if (a.startsWith("--run-dir=")) { value = a.slice("--run-dir=".length); argv.splice(i, 1); }
    else i++;
  }
  return value;
}

/** The ignored settings file, relative to the main repo root. */
export const SETTINGS_FILE = ".sandcastle/.kastellan.env";

/** Reads the `KASTELLAN_*` lines of the settings file (`KEY=value`, `#` comments, optional quotes). Absent file: empty. */
function readSettings(main: string): Record<string, string> {
  const file = resolve(main, SETTINGS_FILE);
  if (!existsSync(file)) return {};
  const out: Record<string, string> = {};
  for (const raw of readFileSync(file, "utf8").split(/\r?\n/)) {
    const m = /^\s*(?:export\s+)?(KASTELLAN_[A-Za-z0-9_]*)\s*=\s*(.*?)\s*$/.exec(raw);
    if (!m) continue;
    out[m[1]!] = m[2]!.replace(/^(["'])(.*)\1$/, "$2");
  }
  return out;
}

/**
 * Resolves the run-directory setting: the flag value, else the process environment, else the settings
 * file in the main repo. Returns the absolute path, or undefined when none is set. Pure: reads the file only.
 */
export function resolveRunDir(main: string, flag?: string, env: NodeJS.ProcessEnv = process.env): string | undefined {
  const setting = flag || env.KASTELLAN_RUN_DIR || readSettings(main).KASTELLAN_RUN_DIR;
  if (!setting) return undefined;
  return isAbsolute(setting) ? resolve(setting) : resolve(main, setting);
}

/** Loads the settings file's other `KASTELLAN_*` lines into the environment, never overriding a set variable. */
function loadSettings(main: string): void {
  for (const [k, v] of Object.entries(readSettings(main))) {
    if (k !== "KASTELLAN_RUN_DIR" && process.env[k] === undefined) process.env[k] = v;
  }
  if (tryGit(main, "ls-files", "--error-unmatch", SETTINGS_FILE) !== undefined) {
    console.warn(`Warning: ${SETTINGS_FILE} is tracked by git; it should be ignored.`);
  }
}

function refuse(reason: string): never {
  throw new Error(`run elsewhere refused: ${reason}`);
}

const real = (p: string): string => realpathSync(p);

const LOCK_FILE = ".kastellan-run.lock";

const alive = (pid: number): boolean => {
  try { process.kill(pid, 0); return true; } catch (e) { return (e as NodeJS.ErrnoException).code === "EPERM"; }
};

/** The pid of a live run holding the lock in `runDir`, or undefined (no lock, or a dead holder). */
function lockHolder(runDir: string): number | undefined {
  const file = resolve(runDir, LOCK_FILE);
  if (!existsSync(file)) return undefined;
  const pid = Number.parseInt(readFileSync(file, "utf8"), 10);
  return Number.isInteger(pid) && pid > 0 && alive(pid) ? pid : undefined;
}

/** Takes the lock in the run directory (created if missing). Refuses on a live holder; takes over a dead one. Returns the release function. */
function takeLock(runDir: string): () => void {
  mkdirSync(runDir, { recursive: true });
  const file = resolve(runDir, LOCK_FILE);
  for (let attempt = 0; attempt < 3; attempt++) {
    try {
      const fd = openSync(file, "wx");
      writeFileSync(fd, `${process.pid}\n`);
      closeSync(fd);
      return () => { try { rmSync(file, { force: true }); } catch { /* already gone */ } };
    } catch (e) {
      if ((e as NodeJS.ErrnoException).code !== "EEXIST") throw e;
      const holder = lockHolder(runDir);
      if (holder !== undefined) refuse(`another run holds the lock in ${runDir} (process ${holder})`);
      rmSync(file, { force: true });
    }
  }
  return refuse(`could not take the lock in ${runDir}`);
}

/** True when `runDir` is a git clone of `main`. */
function isCloneOf(main: string, runDir: string): boolean {
  const origin = tryGit(runDir, "config", "--get", "remote.origin.url");
  const toplevel = tryGit(runDir, "rev-parse", "--show-toplevel");
  const isClone = toplevel !== undefined && real(toplevel) === real(runDir);
  return isClone && !!origin && existsSync(origin) && real(origin) === real(main);
}

/**
 * Pushes commits stranded in the run copy (on its checked-out branch, reachable from neither the source
 * branch nor the result branch) to the result branch. Returns true when it pushed. No stranded commits: no output.
 */
function rescueStranded(main: string, runDir: string, branch: string): boolean {
  if (!existsSync(resolve(runDir, ".git")) || !isCloneOf(main, runDir)) return false;
  const result = resultBranch(branch);
  if (tryGit(runDir, "rev-parse", "--verify", "-q", "HEAD") === undefined) return false;
  git(runDir, "fetch", "-q", "origin");
  if (tryGit(runDir, "rev-parse", "--verify", "-q", `origin/${branch}`) === undefined) return false;
  const not = [`origin/${branch}`];
  if (tryGit(runDir, "rev-parse", "--verify", "-q", `origin/${result}`) !== undefined) not.push(`origin/${result}`);
  if (git(runDir, "rev-list", "--count", "HEAD", "--not", ...not) === "0") return false;
  try { git(runDir, "push", "-q", "origin", `HEAD:refs/heads/${result}`); }
  catch (e) { throw new Error(`run elsewhere stopped: the commits stranded in ${runDir} could not be pushed to ${result}: ${(e as Error).message.trim()}`); }
  console.log(`Rescued commits left in ${runDir} by an earlier run: pushed to ${result}.`);
  return true;
}

/** Writes the main repo's effective git identity into the run copy's local config; nothing when it has none. */
function copyIdentity(main: string, runDir: string): void {
  for (const key of ["user.name", "user.email"]) {
    const value = tryGit(main, "config", "--get", key);
    if (value) git(runDir, "config", "--local", key, value);
  }
}

const auditLogIsDirty = (runDir: string): boolean => !!tryGit(runDir, "status", "--porcelain", "--", AUDIT_LOG_PATH);

/**
 * Commits an audit log an earlier run left uncommitted in the run copy, alone, so the refresh cannot
 * destroy it; the commit is then stranded and rescued like any other. Refuses when the commit cannot be made.
 */
function commitLeftoverAudit(main: string, runDir: string): void {
  if (!existsSync(resolve(runDir, ".git")) || !isCloneOf(main, runDir)) return;
  if (tryGit(runDir, "rev-parse", "--verify", "-q", "HEAD") === undefined) return;
  if (!auditLogIsDirty(runDir)) return;
  copyIdentity(main, runDir);
  try { commitAuditLog(runDir, "sandcastle-audit: commit leftover log from earlier session"); }
  catch (e) { refuse(`could not commit the leftover audit log ${AUDIT_LOG_PATH} in the run copy ${runDir}; the lines are still there: ${(e as Error).message.trim()}`); }
}

/** Creates the run copy, or refreshes it to the source branch's tip. Untracked files survive. */
function prepareRunCopy(main: string, runDir: string, branch: string): void {
  const entries = existsSync(runDir) ? readdirSync(runDir).filter((f) => f !== LOCK_FILE) : [];
  if (entries.length === 0) {
    // not `git clone`: the directory already holds the lock file
    git(runDir, "init", "-q");
    git(runDir, "remote", "add", "origin", main);
    writeFileSync(resolve(runDir, ".git/info/exclude"), `${LOCK_FILE}\n`, { flag: "a" });
  } else if (!isCloneOf(main, runDir)) {
    refuse(`${runDir} is not empty and is not a clone of ${main}`);
  }
  copyIdentity(main, runDir);
  git(runDir, "fetch", "-q", "origin");
  git(runDir, "checkout", "-q", "-f", "-B", branch, `origin/${branch}`);
}

const ENV_FILE = ".sandcastle/.env";

/** Lists uncommitted changes in the main repo; the run will not see them. Prints nothing when clean. */
function warnUncommitted(main: string): void {
  const changes = git(main, "status", "--porcelain");
  if (changes === "") return;
  console.warn(`Warning: the main repo has uncommitted changes the run will not see; it uses the last commit of the source branch:\n${changes}`);
}

/** Lockfile name -> clean install command. */
const INSTALLS: [string, string[]][] = [
  ["package-lock.json", ["npm", "ci"]],
  ["pnpm-lock.yaml", ["pnpm", "install", "--frozen-lockfile"]],
  ["yarn.lock", ["yarn", "install", "--frozen-lockfile"]],
  ["bun.lock", ["bun", "install", "--frozen-lockfile"]],
  ["bun.lockb", ["bun", "install", "--frozen-lockfile"]],
];

/**
 * Runs a clean install in the run copy when it has no node_modules or its lockfile differs from the one
 * recorded at the last install. The record lives in the git dir, so it is untracked and never dirties the tree.
 */
function installDependencies(runDir: string): void {
  const found = INSTALLS.find(([lock]) => existsSync(resolve(runDir, lock)));
  if (!found) return;
  const [lock, cmd] = found;
  const lockText = readFileSync(resolve(runDir, lock), "utf8");
  const record = resolve(runDir, git(runDir, "rev-parse", "--git-path", "kastellan-installed-lockfile"));
  const recorded = existsSync(record) ? readFileSync(record, "utf8") : undefined;
  if (existsSync(resolve(runDir, "node_modules")) && recorded === lockText) return;
  try {
    execFileSync(cmd[0]!, cmd.slice(1), { cwd: runDir, stdio: "inherit", shell: process.platform === "win32" });
  } catch {
    throw new Error(`run elsewhere stopped: the dependency install \`${cmd.join(" ")}\` failed in ${runDir}`);
  }
  mkdirSync(dirname(record), { recursive: true });
  writeFileSync(record, lockText);
}

const resultBranch = (branch: string): string => `kastellan/run/${branch}`;
const LAND_HINT = "kastellan run land";

/** True when the result branch exists in the main repo and holds commits the source branch lacks. */
function isWaiting(main: string, branch: string): boolean {
  const result = resultBranch(branch);
  if (tryGit(main, "rev-parse", "--verify", "-q", `refs/heads/${result}`) === undefined) return false;
  return git(main, "rev-list", "--count", `${branch}..${result}`) !== "0";
}

/**
 * Merges the result branch into the source branch of the main repo: fast-forward, else merge commit.
 * A conflict leaves the merge in progress; a merge git refuses leaves the tree as it was; a main repo on
 * another branch is not touched. Returns an error text on failure.
 */
function land(main: string, branch: string, result: string): string | undefined {
  if (tryGit(main, "symbolic-ref", "--short", "HEAD") !== branch) return `the main repo is no longer on ${branch}`;
  try { git(main, "merge", "-q", "--no-edit", result); return undefined; }
  catch (e) { return (e as Error).message.trim(); }
}

const waitingText = (result: string, problem: string): string =>
  `The result is waiting on branch ${result}: ${problem}\nWhen ready, land it in the main repo with \`${LAND_HINT}\`.`;

/** The main repo, its checked-out branch and that branch's result branch, for the `kastellan run <command>` commands. */
function currentRepo(cwd: string, command: string): { main: string; branch: string; result: string } {
  const top = tryGit(cwd, "rev-parse", "--show-toplevel");
  if (top === undefined) throw new Error(`kastellan run ${command}: not inside a git repository`);
  const main = real(top);
  const branch = tryGit(main, "symbolic-ref", "--short", "HEAD");
  if (!branch) throw new Error(`kastellan run ${command}: the main repo is on a detached HEAD`);
  return { main, branch, result: resultBranch(branch) };
}

function refuseWhileRunning(main: string, command: string): void {
  const runDir = resolveRunDir(main);
  const holder = runDir && lockHolder(runDir);
  if (holder) throw new Error(`kastellan run ${command} refused: a run holds the lock in ${runDir} (process ${holder}). Wait for it to end.`);
}

/** `kastellan run land`: prints the stored report, lands the current branch's result branch. Returns the text to print. */
export function landWaiting(cwd: string = process.cwd()): string {
  const { main, branch, result } = currentRepo(cwd, "land");
  refuseWhileRunning(main, "land");
  if (!isWaiting(main, branch)) return `No waiting result for ${branch}: nothing to land.`;
  const out: string[] = [];
  const runDir = resolveRunDir(main);
  const report = runDir && resolve(runDir, REPORT_FILE);
  if (report && existsSync(report)) out.push(readFileSync(report, "utf8"));
  const problem = land(main, branch, result);
  if (problem) throw new Error(`${out.join("\n")}${waitingText(result, problem)}`);
  out.push(`Landed ${result} into ${branch}.`);
  return out.join("\n");
}

/** `kastellan run discard`: deletes the current branch's result branch. Returns the text to print. */
export function discardWaiting(cwd: string = process.cwd()): string {
  const { main, branch, result } = currentRepo(cwd, "discard");
  refuseWhileRunning(main, "discard");
  if (!isWaiting(main, branch)) return `No waiting result for ${branch}: nothing to discard.`;
  git(main, "branch", "-D", result);
  return `Discarded ${result}.`;
}

/**
 * The start of a run, shared by the loop and `run exec`: prints the run-location line, makes the
 * refusals, takes the lock, rescues stranded commits, refreshes the copy, copies the environment file
 * and installs dependencies. Returns the lock's release function and the source branch; on any failure the lock is released first.
 * The loop also refuses on a waiting result and needs the environment file; exec does neither.
 */
function beginRun(main: string, runDir: string, branch: string | undefined, kind: "loop" | "command"): { release: () => void; branch: string } {
  console.log(kind === "loop"
    ? `\n>>> The loop runs elsewhere: run directory ${runDir}, source branch ${branch ?? "(detached HEAD)"}\n`
    : `>>> The command runs elsewhere: run directory ${runDir}, source branch ${branch ?? "(detached HEAD)"}`);

  if (!branch) refuse("the main repo is on a detached HEAD, so there is no source branch");
  const rel = relative(main, existsSync(runDir) ? real(runDir) : runDir);
  if (rel === "" || (!rel.startsWith("..") && !isAbsolute(rel))) {
    refuse(`the run directory ${runDir} is inside the main repo ${main}`);
  }

  const release = takeLock(runDir);
  try {
    commitLeftoverAudit(main, runDir);
    rescueStranded(main, runDir, branch);
    if (kind === "loop" && isWaiting(main, branch)) {
      refuse(`the result branch ${resultBranch(branch)} holds commits that are not in ${branch}. Land them with \`${LAND_HINT}\` or throw them away with \`kastellan run discard\`, then start again`);
    }
    warnUncommitted(main);
    const envFile = resolve(main, ENV_FILE);
    const hasEnv = existsSync(envFile);
    if (!hasEnv && kind === "loop") throw new Error(`run elsewhere stopped: the main repo has no ${ENV_FILE} (${envFile})`);

    prepareRunCopy(main, runDir, branch);
    if (hasEnv) {
      mkdirSync(resolve(runDir, ".sandcastle"), { recursive: true });
      copyFileSync(envFile, resolve(runDir, ENV_FILE));
    }
    installDependencies(runDir);
    return { release, branch };
  } catch (e) { release(); throw e; }
}

/** The exit status of `run exec` when the command was not run (a refusal, a held lock, a failed refresh or install). */
export const EXEC_NOT_RUN = 125;

/** `kastellan run dir`: the resolved run directory, or undefined when none is set. */
export function runDirOf(cwd: string = process.cwd(), flag?: string): string | undefined {
  const top = tryGit(cwd, "rev-parse", "--show-toplevel");
  return resolveRunDir(top === undefined ? cwd : real(top), flag);
}

/**
 * `kastellan run exec -- <command...>`: runs the command in the run copy, refreshed to the source branch's
 * tip, attached to the terminal, holding the lock throughout. Pushes and lands nothing. Returns the exit
 * status: the command's own, or EXEC_NOT_RUN with the reason on standard error.
 */
export async function execInRunCopy(command: string[], cwd: string = process.cwd(), flag?: string): Promise<number> {
  let release: (() => void) | undefined;
  try {
    const { main, branch } = currentRepo(cwd, "exec");
    const runDir = resolveRunDir(main, flag);
    if (!runDir) throw new Error("kastellan run exec refused: no run directory is set (--run-dir, KASTELLAN_RUN_DIR or the settings file). It never runs the command in place.");
    if (command.length === 0) throw new Error("kastellan run exec refused: no command given. Usage: kastellan run exec [--run-dir <dir>] -- <command...>");
    release = beginRun(main, runDir, branch, "command").release;
    const env = { ...process.env };
    delete env.KASTELLAN_RUN_DIR;
    const child = spawn(command[0]!, command.slice(1), { cwd: runDir, env, stdio: "inherit" });
    const forward = (sig: NodeJS.Signals) => () => { child.kill(sig); };
    const handlers = (["SIGINT", "SIGTERM"] as const).map((sig) => [sig, forward(sig)] as const);
    for (const [sig, h] of handlers) process.on(sig, h);
    try {
      return await new Promise<number>((done, fail) => {
        child.on("error", fail);
        child.on("close", (code, signal) => done(code ?? 128 + (signal ? (osConstants.signals[signal] ?? 0) : 0)));
      });
    } finally { for (const [sig, h] of handlers) process.off(sig, h); }
  } catch (e) {
    console.error((e as Error).message);
    return EXEC_NOT_RUN;
  } finally { release?.(); }
}

export async function runElsewhere<T>(start: () => T | Promise<T>): Promise<T> {
  const flag = takeRunDirFlag(process.argv);
  const top = tryGit(process.cwd(), "rev-parse", "--show-toplevel");
  const main = top === undefined ? undefined : real(top);
  const runDir = resolveRunDir(main ?? process.cwd(), flag);
  if (main !== undefined) loadSettings(main);
  delete process.env.KASTELLAN_RUN_DIR;
  if (!runDir || main === undefined) return start();

  const branch = tryGit(main, "symbolic-ref", "--short", "HEAD");
  const { release, branch: sourceBranch } = beginRun(main, runDir, branch, "loop");
  try {
    const startSha = git(runDir, "rev-parse", "HEAD");
    const result = resultBranch(sourceBranch);

    const home = process.cwd();
    process.chdir(runDir);
    let interrupted = false;
    let onSignal: () => void = () => {};
    const signalled = new Promise<never>((_, reject) => {
      onSignal = () => { interrupted = true; reject(new Error("interrupted")); };
    });
    signalled.catch(() => {});
    const signals: NodeJS.Signals[] = ["SIGINT", "SIGTERM"];
    for (const sig of signals) process.on(sig, onSignal);
    let outcome: { value: T } | { error: unknown };
    try { outcome = { value: await Promise.race([Promise.resolve().then(start), signalled]) }; }
    catch (error) { outcome = { error }; }
    for (const sig of signals) process.off(sig, onSignal);
    process.chdir(home);

    const failures: string[] = [];
    const endSha = git(runDir, "rev-parse", "HEAD");
    if (endSha !== startSha) {
      try { git(runDir, "push", "-q", "--force", "origin", `HEAD:refs/heads/${result}`); }
      catch (e) { failures.push(`push failed: ${(e as Error).message.trim()}`); }
      if (failures.length === 0) {
        const problem = land(main, sourceBranch, result);
        if (problem) {
          failures.push(`landing did not complete: ${problem}`);
          console.error(waitingText(result, problem));
        }
      }
    }
    const kind = interrupted ? "interrupted" : "error" in outcome ? "failed" : "complete";
    const report = outcomeReport(runDir, kind, startSha, endSha, failures);
    writeFileSync(resolve(runDir, REPORT_FILE), report);
    console.log(report);
    if (failures.length > 0) process.exitCode = 1;
    if (interrupted) { process.exitCode = process.exitCode || 130; release(); process.exit(); }
    if ("error" in outcome) throw outcome.error;
    return outcome.value;
  } finally { release(); }
}

/** The outcome report, relative to the run copy; untracked (git-ignored) and replaced at every run. */
export const REPORT_FILE = ".sandcastle/outcome-report.txt";

const statusOf = (text: string | undefined): string | undefined =>
  text === undefined ? undefined : /^\**Status:\**\s*(\S+)/im.exec(text)?.[1]?.toLowerCase();

/** Tickets (tracker files) whose status the run set to `done`. */
function doneTickets(runDir: string, from: string, to: string): string[] {
  if (from === to) return [];
  const files = git(runDir, "diff", "--name-only", from, to, "--", ".scratch").split("\n").filter((f) => f.endsWith(".md"));
  return files.filter((f) =>
    statusOf(tryGit(runDir, "show", `${to}:${f}`)) === "done" && statusOf(tryGit(runDir, "show", `${from}:${f}`)) !== "done");
}

function outcomeReport(runDir: string, kind: string, from: string, to: string, failures: string[]): string {
  const commits = from === to ? [] : git(runDir, "log", "--format=%h %s", `${from}..${to}`).split("\n");
  const done = doneTickets(runDir, from, to);
  const list = (xs: string[]): string => (xs.length ? xs.map((x) => `  ${x}`).join("\n") : "  (none)");
  return [
    `Outcome: ${kind}`,
    `Run directory: ${runDir}`,
    `Commits added (${commits.length}):`, list(commits),
    `Tickets set to done (${done.length}):`, list(done),
    `Logs: ${resolve(runDir, ".sandcastle/logs")}`,
    ...failures.map((f) => `Failed step: ${f}`),
    ...(auditLogIsDirty(runDir)
      ? [`Audit log not committed: ${resolve(runDir, AUDIT_LOG_PATH)} (the lines stay there; the next run commits them first)`]
      : []),
    "",
  ].join("\n");
}
