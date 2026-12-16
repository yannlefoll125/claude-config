// Driver for tests/run-elsewhere.sh: a fixture entry wrapping a scripted fake loop in the launcher.
// FAKE_LOOP: "commit" adds a commit in the working directory; "report" prints what the loop sees.
import { execFileSync } from "node:child_process";
import { mkdirSync, writeFileSync } from "node:fs";
import { runElsewhere } from "../kastellan/src/index.ts";

const result = await runElsewhere(() => {
  const mode = process.env.FAKE_LOOP;
  console.log(`loop cwd=${process.cwd()}`);
  console.log(`loop argv=${process.argv.slice(2).join(" ")}`);
  console.log(`loop env=${process.env.KASTELLAN_RUN_DIR ?? "unset"}`);
  console.log(`loop foo=${process.env.KASTELLAN_FOO ?? "unset"}`);
  console.log(`loop bar=${process.env.KASTELLAN_BAR ?? "unset"}`);
  console.log(`loop other=${process.env.OTHER ?? "unset"}`);
  if (mode === "hang" || mode === "commit-hang") {
    writeFileSync("loop-made.txt", "x\n");
    execFileSync("git", ["add", "-A"]);
    execFileSync("git", ["-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "-m", "loop commit"]);
    console.log("loop ready");
    return new Promise(() => setInterval(() => {}, 1000));
  }
  if (mode === "commit" || mode === "commit-throw" || mode === "commit-done") {
    if (mode === "commit-done") { mkdirSync(".scratch/e/issues", { recursive: true }); writeFileSync(".scratch/e/issues/01-t.md", "# t\n\n**Status:** done\n"); }
    writeFileSync("loop-made.txt", "from the loop\n");
    execFileSync("git", ["add", "-A"]);
    execFileSync("git", ["-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "-m", "loop commit"]);
  }
  if (mode === "ident") { // commits with no -c identity: only the run copy's own configuration can supply one
    writeFileSync("audit.txt", "audit\n");
    execFileSync("git", ["add", "-A"]);
    execFileSync("git", ["commit", "-q", "-m", "audit commit"]);
  }
  if (process.env.FAKE_AUDIT) { // audit lines the loop could not commit
    mkdirSync(".sandcastle", { recursive: true });
    writeFileSync(".sandcastle/audit.jsonl", "line\n");
  }
  if (mode === "commit-throw") throw new Error("loop broke");
  if (process.env.FAKE_CONFLICT) { // the user commits the same file in the main repo
    const m = process.env.FAKE_CONFLICT;
    writeFileSync(`${m}/loop-made.txt`, "conflicting\n");
    execFileSync("git", ["-C", m, "add", "-A"]);
    execFileSync("git", ["-C", m, "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "-m", "user commit"]);
  }
  if (process.env.FAKE_UNTRACKED) writeFileSync(`${process.env.FAKE_UNTRACKED}/loop-made.txt`, "mine");
  if (process.env.FAKE_SWITCH) execFileSync("git", ["-C", process.env.FAKE_SWITCH, "checkout", "-q", "-b", "other"]);
  if (process.env.FAKE_MAIN) { // the user commits in the main repo while the loop runs
    const m = process.env.FAKE_MAIN;
    writeFileSync(`${m}/user.txt`, "user\n");
    execFileSync("git", ["-C", m, "add", "-A"]);
    execFileSync("git", ["-C", m, "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "-m", "user commit"]);
  }
  return "loop-result";
});
console.log(`result=${result}`);
