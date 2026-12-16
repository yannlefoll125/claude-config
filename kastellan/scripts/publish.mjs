#!/usr/bin/env node
// Publishes the pinned kastellan release to the npm registry: the committed, gated tarball of the
// version the root manifest pins, by path, and nothing else. Never commits, tags or pushes.
//   node kastellan/scripts/publish.mjs [--dry-run]
// Refuses (exit 1, nothing sent, tree untouched) unless the tree is clean, the package source
// version equals the pinned version, and the pinned tarball is committed and unmodified; then
// asks the registry whether the user is logged in and whether that version is already published
// (any answer but "not found" for the version is a refusal). --dry-run runs all checks, then a
// dry-run publish.
import { execFileSync, spawnSync } from "node:child_process";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";

const PKG_DIR = "kastellan";
const RELEASES = "releases";
const root = process.cwd();
const npm = process.platform === "win32" ? "npm.cmd" : "npm";
const me = "publish";

const die = (msg, code = 1) => {
  console.error(`${me}: ${msg}`);
  process.exit(code);
};
const git = (...args) => execFileSync("git", args, { cwd: root, encoding: "utf8" });
const readJson = (p) => JSON.parse(readFileSync(p, "utf8"));

const args = process.argv.slice(2);
const dryRun = args.length === 1 && args[0] === "--dry-run";
if (args.length > 1 || (args.length === 1 && !dryRun)) {
  console.error("usage: publish [--dry-run]   (publishes the pinned release; --dry-run rehearses it)");
  process.exit(2);
}

// 1. A clean tree.
const dirty = git("status", "--porcelain").split("\n").filter(Boolean);
if (dirty.length) {
  die(`the working tree is dirty. Commit or discard these first:\n${dirty.map((l) => `  ${l}`).join("\n")}`);
}

// 2. The source version is the pinned version.
const pkg = readJson(join(root, PKG_DIR, "package.json"));
const pinned = /(\d+\.\d+\.\d+)\.tgz$/.exec(readJson(join(root, "package.json")).dependencies?.[pkg.name] ?? "")?.[1];
if (pinned !== pkg.version) {
  die(`the source version (${pkg.version}) differs from the pinned version (${pinned ?? "none"}). Finish the release, or revert the source version bump, so they agree.`);
}

// 3. The pinned tarball exists, is committed on this commit and is unmodified.
const tarRel = `${RELEASES}/${pkg.name.replace(/^@/, "").replace("/", "-")}-${pinned}.tgz`;
const tarPath = join(root, tarRel);
if (!existsSync(tarPath)) die(`the pinned tarball ${tarRel} does not exist`);
if (!git("ls-files", "--", tarRel).trim()) die(`the pinned tarball ${tarRel} is not committed`);
const committed = execFileSync("git", ["show", `HEAD:${tarRel}`], { cwd: root, maxBuffer: 1 << 30 });
if (!committed.equals(readFileSync(tarPath))) die(`the pinned tarball ${tarRel} differs from the committed file`);

// 4. Logged in to the registry.
const whoami = spawnSync(npm, ["whoami"], { cwd: root, encoding: "utf8" });
if (whoami.status !== 0) die("not logged in to the npm registry. Run `npm login`, then try again.");

// 5. This version is not already on the registry. Only "not found" is a go-ahead.
const view = spawnSync(npm, ["view", `${pkg.name}@${pinned}`, "version"], { cwd: root, encoding: "utf8" });
if (view.status === 0 && (view.stdout ?? "").trim()) die(`${pkg.name} ${pinned} is already published. Nothing was sent.`);
if (view.status !== 0 && !/E404/.test(`${view.stdout}${view.stderr}`)) {
  die(`the registry could not be asked whether ${pkg.name} ${pinned} exists (npm view exited ${view.status ?? view.signal}). Nothing was sent.`);
}

// The publish call inherits the terminal, so npm can ask for a one-time password.
const r = spawnSync(npm, ["publish", `./${tarRel}`, ...(dryRun ? ["--dry-run"] : [])], { cwd: root, stdio: "inherit" });
if (r.status !== 0) die(`the publish failed (npm publish exited ${r.status ?? r.signal})`);

if (dryRun) {
  console.log(`publish: dry run only, nothing was published (${pkg.name} ${pinned} from ${tarRel})`);
  process.exit(0);
}
console.log(`publish: published ${pkg.name} ${pinned} from ${tarRel}`);
