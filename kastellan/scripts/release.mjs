#!/usr/bin/env node
// Cuts and pins a kastellan release from the project in the current directory, or stops and
// leaves the tree as it found it. Never commits, tags or pushes.
//   node kastellan/scripts/release.mjs [patch|minor|major]      (default minor)
// Sequence: parse level, refuse a dirty tree, run the gate (`npm ci` then `npm test`, or reuse a
// green report), bump the version, name the release in the notes, pack into releases/, install the
// tarball at the root, verify.
// A failure or interrupt after the first change restores tracked files and removes the tarball.
import { execFileSync, spawnSync } from "node:child_process";
import { existsSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from "node:fs";
import { join } from "node:path";

const PKG_DIR = "kastellan";
const RELEASES = "releases";
const LEVELS = ["patch", "minor", "major"];
const root = process.cwd();
const npm = process.platform === "win32" ? "npm.cmd" : "npm";
const me = "release";

const die = (msg, code = 1) => {
  console.error(`${me}: ${msg}`);
  process.exit(code);
};
const git = (...args) => execFileSync("git", args, { cwd: root, encoding: "utf8" });
const readJson = (p) => JSON.parse(readFileSync(p, "utf8"));
const run = (cmd, args, opts = {}) => {
  const r = spawnSync(cmd, args, { cwd: root, stdio: "inherit", ...opts });
  if (r.status !== 0) throw new Error(`${cmd} ${args.join(" ")} exited ${r.status ?? r.signal}`);
};

const level = process.argv[2] ?? "minor";
if (process.argv.length > 3 || !LEVELS.includes(level)) {
  console.error(`usage: release [${LEVELS.join("|")}]   (default minor)`);
  process.exit(2);
}

const status = git("status", "--porcelain").split("\n").filter(Boolean);
if (status.length) {
  die(`the working tree is dirty. Commit or discard these first:\n${status.map((l) => `  ${l}`).join("\n")}`);
}

const pkgPath = join(root, PKG_DIR, "package.json");
const notesPath = join(root, PKG_DIR, "RELEASE-NOTES.md");
const rootPkgPath = join(root, "package.json");
const pkg = readJson(pkgPath);
const m = /^(\d+)\.(\d+)\.(\d+)$/.exec(pkg.version);
if (!m) die(`version "${pkg.version}" is not a plain x.y.z release`);
const [maj, min, pat] = m.slice(1).map(Number);
const version = { major: `${maj + 1}.0.0`, minor: `${maj}.${min + 1}.0`, patch: `${maj}.${min}.${pat + 1}` }[level];
const tarName = `${pkg.name.replace(/^@/, "").replace("/", "-")}-${version}.tgz`;
const tarRel = `${RELEASES}/${tarName}`;
const tarPath = join(root, RELEASES, tarName);

// Pre-gate refusals: nothing has changed yet, so each only explains and exits.
const worktrees = git("worktree", "list", "--porcelain").split("\n").filter((l) => l.startsWith("worktree ")).length;
if (worktrees > 1) {
  die(`the loop has work in flight: this repository has ${worktrees - 1} linked git worktree(s). Finish or merge that work, then clear leftovers from a crashed run with \`git worktree list\`, \`git worktree remove --force <path>\` and \`git worktree prune\`.`);
}
const pinned = /(\d+\.\d+\.\d+)\.tgz$/.exec(readJson(rootPkgPath).dependencies?.[pkg.name] ?? "")?.[1];
if (pinned !== pkg.version) {
  die(`the source version (${pkg.version}) differs from the pinned version (${pinned ?? "none"}). Revert the source version bump, or pin a release of ${pkg.version}, so they agree.`);
}
if (existsSync(tarPath)) {
  die(`${tarRel} already exists and is never overwritten. Delete it yourself if it is a stray, or pick another level.`);
}

// The gate: the project's standard test command, output passed through, no way to skip it.
// A full, unfiltered, green record of exactly this commit (clean tree at start and end) in the
// suite runner's history stands in for a fresh run. Unreadable lines are skipped.
const startCommit = git("rev-parse", "HEAD").trim();
function reusableReport() {
  let lines;
  try {
    lines = readFileSync(join(root, ".test-reports", "history.jsonl"), "utf8").split("\n");
  } catch {
    return null;
  }
  let best = null;
  for (const line of lines) {
    let r;
    try {
      r = JSON.parse(line);
    } catch {
      continue;
    }
    if (!r || typeof r !== "object") continue;
    const ok =
      r.filter === "" && r.failed === 0 && r.passed > 0 &&
      r.startCommit === startCommit && r.endCommit === startCommit &&
      r.startClean === true && r.endClean === true && typeof r.endedAt === "string";
    if (ok && (!best || Date.parse(r.endedAt) >= Date.parse(best.endedAt))) best = r;
  }
  return best;
}
// Where this repo's own scripts live (the standalone command and the kastellan source), not the project.
const selfDir = join(import.meta.dirname, "..", "..");
function configuredRunDir() {
  const r = spawnSync(join(selfDir, "node_modules", ".bin", process.platform === "win32" ? "tsx.cmd" : "tsx"), [join(selfDir, "kastellan", "src", "cli.ts"), "run", "dir"], { cwd: root, encoding: "utf8" });
  return r.status === 0 ? r.stdout.trim() : "";
}
let reused = reusableReport();
const elsewhereDir = reused ? "" : configuredRunDir();
if (reused) {
  const where = reused.runDir ? ` in ${reused.runDir}` : "";
  console.log(`release: gate: reused, not run again: a full green test run${where} of ${startCommit.slice(0, 7)} finished at ${reused.endedAt}`);
} else if (elsewhereDir) {
  console.log(`release: gate: no full green report of this commit; running the suite elsewhere, in ${elsewhereDir} (no \`npm ci\` here)`);
  const el = spawnSync(join(selfDir, "scripts", "test-elsewhere"), [], { cwd: root, stdio: "inherit" });
  if (el.status === 125 || el.status === null) {
    die(`the run copy could not be used (${el.status === null ? `signal ${el.signal}` : "see the reason above"}); the suite did not run and nothing was changed. Take away the run-directory setting (--run-dir, KASTELLAN_RUN_DIR or .sandcastle/.kastellan.env) to run the gate in place.`);
  }
  if (el.status !== 0) die(`the suite failed in the run copy (exited ${el.status}); nothing was changed`);
  reused = reusableReport();
  if (!reused) die("the suite passed in the run copy but left no full green report of this commit in this repo's history; nothing was changed");
} else {
  console.log("release: gate: no full green report of this commit; running `npm ci` first, then `npm test`");
  const ci = spawnSync(npm, ["ci"], { cwd: root, stdio: "inherit" });
  if (ci.status !== 0) die(`\`npm ci\` failed (exited ${ci.status ?? ci.signal}); nothing was changed and the suite did not run`);
  const gate = spawnSync(npm, ["test"], { cwd: root, stdio: "inherit" });
  if (gate.status !== 0) die(`the gate failed (npm test exited ${gate.status ?? gate.signal}); nothing was changed`);
}

const afterTree = git("status", "--porcelain").split("\n").filter(Boolean);
if (git("rev-parse", "HEAD").trim() !== startCommit || afterTree.length) {
  die(`the source moved while the gate ran (HEAD was ${startCommit.slice(0, 7)}, tree ${afterTree.length ? "is dirty" : "is clean"}). The gate result no longer describes this source; commit or discard, then run again.`);
}

let step = "start";
let installStarted = false;
let changed = false;
const touched = [`${PKG_DIR}/package.json`, `${PKG_DIR}/RELEASE-NOTES.md`, "package.json", "package-lock.json"];

function rollback() {
  console.error(`${me}: failed at step "${step}"; restoring the tree`);
  try {
    const tracked = touched.filter((f) => git("ls-files", f).trim());
    execFileSync("git", ["checkout", "HEAD", "--", ...tracked], { cwd: root, stdio: "inherit" });
    rmSync(tarPath, { force: true });
    if (installStarted) run(npm, ["ci"]);
  } catch (e) {
    console.error(`${me}: restore failed too: ${e.message}. Run \`git status\` and \`git checkout HEAD -- .\` by hand.`);
  }
}
for (const sig of ["SIGINT", "SIGTERM"]) {
  process.on(sig, () => {
    if (changed) rollback();
    process.exit(130);
  });
}

try {
  step = "bump";
  changed = true;
  run(npm, ["version", version, "--no-git-tag-version", "--prefix", PKG_DIR]);
  if (readJson(pkgPath).version !== version) throw new Error(`package version is not ${version} after the bump`);

  step = "release notes";
  const notes = readFileSync(notesPath, "utf8");
  if (/^## Unreleased\s*$/m.test(notes)) {
    writeFileSync(notesPath, notes.replace(/^## Unreleased\s*$/m, `## ${version}`));
  } else {
    console.warn(`${me}: warning: the release notes have no "Unreleased" section; adding an empty one for ${version}`);
    const entry = `## ${version}\n\nNothing was recorded for this release.\n\n`;
    const firstSection = notes.search(/^## /m);
    if (firstSection < 0) {
      writeFileSync(notesPath, `${notes.trimEnd()}\n\n${entry.trimEnd()}\n`);
    } else {
      writeFileSync(notesPath, notes.slice(0, firstSection) + entry + notes.slice(firstSection));
    }
  }

  step = "pack";
  run(npm, ["pack", `./${PKG_DIR}`, "--pack-destination", RELEASES]);
  if (!existsSync(tarPath)) throw new Error(`${tarRel} was not written`);

  step = "install";
  installStarted = true;
  run(npm, ["install", `./${tarRel}`]);

  step = "verify";
  const pin = readJson(rootPkgPath).dependencies?.[pkg.name];
  if (pin !== `file:${tarRel}`) throw new Error(`the root pin is "${pin}", expected file:${tarRel}`);
  const installed = join(root, "node_modules", ...pkg.name.split("/"));
  const iv = readJson(join(installed, "package.json")).version;
  if (iv !== version) throw new Error(`the installed package reports ${iv}, expected ${version}`);
  for (const f of readJson(pkgPath).files ?? []) {
    const r = spawnSync("diff", ["-r", join(root, PKG_DIR, f), join(installed, f)], { encoding: "utf8" });
    if (r.status !== 0) throw new Error(`installed ${f} differs from the source:\n${r.stdout}${r.stderr}`);
  }
  const listing = execFileSync("tar", ["-tzf", tarPath], { encoding: "utf8" }).split("\n");
  const walk = (d) => readdirSync(d).flatMap((n) => (statSync(join(d, n)).isDirectory() ? walk(join(d, n)) : [join(d, n)]));
  const prompts = existsSync(join(root, PKG_DIR, "src", "prompts")) ? walk(join(root, PKG_DIR, "src", "prompts")) : [];
  const wanted = ["RELEASE-NOTES.md", ...prompts.map((p) => p.slice(join(root, PKG_DIR).length + 1).replaceAll("\\", "/"))];
  for (const w of wanted) if (!listing.includes(`package/${w}`)) throw new Error(`${tarRel} does not contain ${w}`);
  const bin = Object.keys(readJson(pkgPath).bin ?? {})[0];
  if (!bin) throw new Error("the package declares no command line to smoke-check");
  const binPath = join(root, "node_modules", ".bin", process.platform === "win32" ? `${bin}.cmd` : bin);
  const smoke = spawnSync(binPath, ["pipelines", ".sandcastle/pipelines.yaml"], { cwd: root, encoding: "utf8" });
  if (smoke.status !== 0) throw new Error(`\`${bin} pipelines\` exited ${smoke.status}: ${smoke.stderr}`);
} catch (e) {
  console.error(`${me}: ${e.message}`);
  rollback();
  process.exit(1);
}

const files = git("status", "--porcelain").split("\n").filter(Boolean);
console.log(`
release: ${pkg.name} ${version} is cut and pinned. Nothing is committed.
Tarball: ${tarRel}
Changed files:
${files.map((l) => `  ${l}`).join("\n")}

Suggested commit message:
  kastellan: release ${version}

After the commit: publish it with \`npm run kastellan:publish\`.

Way back: revert that commit, then run \`npm ci\`. Earlier tarballs stay in ${RELEASES}/.
Before the commit: discard instead with \`git checkout HEAD -- .\`, \`git clean -f ${RELEASES}\`, \`npm ci\`.`);
