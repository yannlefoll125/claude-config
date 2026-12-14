// Driver for tests/thin-entry.sh: the two shipped handlers and the table fixture, empty work list.
import { execFileSync } from "node:child_process";
import { copyFileSync, mkdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { createFake } from "./kastellan/fake-sandcastle.mts";
import { startLoop, taskHandler, documentationHandler } from "../kastellan/src/index.ts";

const [repo = "", table = ""] = process.argv.slice(2);
mkdirSync(join(repo, ".sandcastle"), { recursive: true });
copyFileSync(table, join(repo, ".sandcastle/pipelines.yaml"));
writeFileSync(join(repo, ".gitignore"), ".sandcastle/status.json\n.sandcastle/logs/\n");
writeFileSync(join(repo, ".sandcastle/audit.jsonl"), "");
const git = (...a: string[]) => execFileSync("git", ["-C", repo, ...a], { encoding: "utf8" });
git("init", "-q", "-b", "main"); git("add", "-A"); git("-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "-m", "init");
process.chdir(repo);

const fake = createFake([], { repo });
await startLoop({
  handlers: [taskHandler, documentationHandler], sandbox: undefined as never,
  plannerModel: "p", mergerModel: "m", reconcilerModel: "r", sandcastle: fake, maxCycles: 3, argv: [], worktree: {},
});
console.log("ran:" + fake.calls.length);
