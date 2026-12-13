#!/usr/bin/env node
// Packs dist/ylefoll-kastellan-<next>-SNAPSHOT.tgz, where <next> is the current version bumped
// by the given level (minor by default). The version in package.json is restored afterwards,
// so a snapshot never changes the committed version.
import { execFileSync } from "node:child_process";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const pkgDir = join(dirname(fileURLToPath(import.meta.url)), "..");
const pkgPath = join(pkgDir, "package.json");
const dist = join(pkgDir, "..", "dist");

const bump = process.argv[2] ?? "minor";
const original = readFileSync(pkgPath, "utf8");
const current = JSON.parse(original).version;
const m = /^(\d+)\.(\d+)\.(\d+)$/.exec(current);
if (!m) {
  console.error(`pack-snapshot: version "${current}" is not a plain x.y.z release`);
  process.exit(1);
}
const [maj, min, pat] = m.slice(1).map(Number);
const next = { major: `${maj + 1}.0.0`, minor: `${maj}.${min + 1}.0`, patch: `${maj}.${min}.${pat + 1}` }[bump];
if (!next) {
  console.error(`pack-snapshot: unknown bump "${bump}" (use major, minor or patch)`);
  process.exit(2);
}

mkdirSync(dist, { recursive: true });
try {
  writeFileSync(pkgPath, original.replace(/("version":\s*")[^"]+/, `$1${next}-SNAPSHOT`));
  execFileSync("npm", ["pack", "--pack-destination", dist], { cwd: pkgDir, stdio: "inherit" });
} finally {
  writeFileSync(pkgPath, original);
}
