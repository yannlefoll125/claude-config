// The launcher: wraps the loop's start in the thin entry. With no run directory set it only calls
// the wrapped function. With one, it runs the function in a clone of the main repo (the run copy)
// and brings the commits back: push to `kastellan/run/<source branch>`, then merge into the source
// branch. Content moves between the two by git only.
import { execFileSync } from "node:child_process";
import { existsSync, readdirSync, realpathSync } from "node:fs";
import { isAbsolute, relative, resolve } from "node:path";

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

function refuse(reason: string): never {
  throw new Error(`run elsewhere refused: ${reason}`);
}

const real = (p: string): string => realpathSync(p);

/** Creates the run copy, or refreshes it to the source branch's tip. Untracked files survive. */
function prepareRunCopy(main: string, runDir: string, branch: string): void {
  if (!existsSync(runDir) || readdirSync(runDir).length === 0) {
    execFileSync("git", ["clone", "-q", main, runDir], { stdio: ["ignore", "pipe", "pipe"] });
  } else {
    const origin = tryGit(runDir, "config", "--get", "remote.origin.url");
    const isClone = tryGit(runDir, "rev-parse", "--show-toplevel") !== undefined
      && real(tryGit(runDir, "rev-parse", "--show-toplevel")!) === real(runDir);
    if (!isClone || !origin || !existsSync(origin) || real(origin) !== real(main)) {
      refuse(`${runDir} is not empty and is not a clone of ${main}`);
    }
    git(runDir, "fetch", "-q", "origin");
  }
  git(runDir, "checkout", "-q", "-f", "-B", branch, `origin/${branch}`);
}

/** Merges the result branch into the source branch of the main repo. Returns an error text on failure. */
function land(main: string, branch: string, result: string): string | undefined {
  if (tryGit(main, "symbolic-ref", "--short", "HEAD") !== branch) {
    return `the main repo is no longer on ${branch}`;
  }
  try { git(main, "merge", "-q", "--no-edit", result); return undefined; }
  catch (e) { return (e as Error).message; }
}

export async function runElsewhere<T>(start: () => T | Promise<T>): Promise<T> {
  const flag = takeRunDirFlag(process.argv);
  const envDir = process.env.KASTELLAN_RUN_DIR;
  delete process.env.KASTELLAN_RUN_DIR;
  const setting = flag ?? envDir;
  if (!setting) return start();

  const main = real(git(process.cwd(), "rev-parse", "--show-toplevel"));
  const runDir = isAbsolute(setting) ? resolve(setting) : resolve(main, setting);
  const branch = tryGit(main, "symbolic-ref", "--short", "HEAD");

  console.log(`\n>>> The loop runs elsewhere: run directory ${runDir}, source branch ${branch ?? "(detached HEAD)"}\n`);

  if (!branch) refuse("the main repo is on a detached HEAD, so there is no source branch");
  const rel = relative(main, existsSync(runDir) ? real(runDir) : runDir);
  if (rel === "" || (!rel.startsWith("..") && !isAbsolute(rel))) {
    refuse(`the run directory ${runDir} is inside the main repo ${main}`);
  }

  prepareRunCopy(main, runDir, branch);
  const startSha = git(runDir, "rev-parse", "HEAD");
  const result = `kastellan/run/${branch}`;

  const home = process.cwd();
  process.chdir(runDir);
  let outcome: { value: T } | { error: unknown };
  try { outcome = { value: await start() }; } catch (error) { outcome = { error }; }
  process.chdir(home);

  if (git(runDir, "rev-parse", "HEAD") !== startSha) {
    git(runDir, "push", "-q", "--force", "origin", `HEAD:refs/heads/${result}`);
    const problem = land(main, branch, result);
    if (problem) {
      console.error(`The result is waiting on branch ${result}: ${problem}`);
      process.exitCode = 1;
    }
  }
  if ("error" in outcome) throw outcome.error;
  return outcome.value;
}
