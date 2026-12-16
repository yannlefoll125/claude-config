// Driver for tests/run-elsewhere.sh: a fixture entry wrapping a scripted fake loop in the launcher.
// FAKE_LOOP: "commit" adds a commit in the working directory; "report" prints what the loop sees.
import { execFileSync } from "node:child_process";
import { writeFileSync } from "node:fs";
import { runElsewhere } from "../kastellan/src/index.ts";

const result = await runElsewhere(() => {
  const mode = process.env.FAKE_LOOP;
  console.log(`loop cwd=${process.cwd()}`);
  console.log(`loop argv=${process.argv.slice(2).join(" ")}`);
  console.log(`loop env=${process.env.KASTELLAN_RUN_DIR ?? "unset"}`);
  console.log(`loop foo=${process.env.KASTELLAN_FOO ?? "unset"}`);
  console.log(`loop bar=${process.env.KASTELLAN_BAR ?? "unset"}`);
  console.log(`loop other=${process.env.OTHER ?? "unset"}`);
  if (mode === "commit") {
    writeFileSync("loop-made.txt", "from the loop\n");
    execFileSync("git", ["add", "-A"]);
    execFileSync("git", ["-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "-m", "loop commit"]);
  }
  if (process.env.FAKE_MAIN) { // the user commits in the main repo while the loop runs
    const m = process.env.FAKE_MAIN;
    writeFileSync(`${m}/user.txt`, "user\n");
    execFileSync("git", ["-C", m, "add", "-A"]);
    execFileSync("git", ["-C", m, "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "-m", "user commit"]);
  }
  return "loop-result";
});
console.log(`result=${result}`);
