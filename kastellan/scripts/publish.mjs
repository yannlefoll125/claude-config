#!/usr/bin/env node
// Publishes the pinned kastellan release to the npm registry: the committed, gated tarball of the
// version the root manifest pins, by path, and nothing else. Never commits, tags or pushes.
//   node kastellan/scripts/publish.mjs
// Refuses (exit 1, nothing sent, tree untouched) unless the tree is clean, the package source
// version equals the pinned version, and the pinned tarball is committed and unmodified.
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

if (process.argv.length > 2) {
  console.error("usage: publish   (takes no arguments; publishes the pinned release)");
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

// The publish call inherits the terminal, so npm can ask for a one-time password.
const r = spawnSync(npm, ["publish", `./${tarRel}`], { cwd: root, stdio: "inherit" });
if (r.status !== 0) die(`the publish failed (npm publish exited ${r.status ?? r.signal})`);

console.log(`publish: published ${pkg.name} ${pinned} from ${tarRel}`);
