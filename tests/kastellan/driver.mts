// Seam-2 driver: runs scenarios through instrument() against the scripted fake and
// prints the recorder status file / audit JSONL as JSON. Assertions live in tests/kastellan.sh.
import { existsSync, readFileSync, rmSync } from "node:fs";
import { join } from "node:path";
import type { OutputObjectDefinition } from "@ai-hero/sandcastle";
import { createDropin, instrument } from "../../kastellan/src/index.ts";
import { createFake } from "./fake-sandcastle.mts";

const [mode, dir] = process.argv.slice(2) as [string, string];
const statusFile = join(dir, "status.json");
const auditFile = join(dir, "audit.jsonl");
const logsDir = join(dir, "logs");
const none = undefined as never;
const base = { agent: none, sandbox: none, promptFile: "./x.md" };
const read = () => ({
  status: existsSync(statusFile) ? JSON.parse(readFileSync(statusFile, "utf8")) : null,
  audit: existsSync(auditFile) ? readFileSync(auditFile, "utf8").trim().split("\n").map((l) => JSON.parse(l)) : null,
  logs: existsSync(logsDir),
});
const session = { sessionId: "s1", baseCommit: "deadbeef", variant: "v" };

const cycleScript = () => createFake([
  { name: "planner", output: { issues: [{ id: "B", branch: "b" }] } },
  { name: "implementer", commits: [] },
  { name: "implementer-escalated", commits: ["b1"], completionSignal: "<promise>COMPLETE</promise>" },
  { name: "reviewer", commits: ["a2"] },
  { name: "merger", commits: [] },
]);
const runCycle = async (inst: ReturnType<typeof instrument>) => {
  inst.setCycle(1, 10);
  const plan = await inst.run({
    ...base, name: "planner",
    output: { tag: "plan", parse: () => ({}) } as never as OutputObjectDefinition<{ issues: { id: string; branch: string }[] }>,
    kastellan: { role: "planner", model: "m-plan" },
  });
  const issues: { id: string; branch: string }[] = plan.output.issues;
  const sb = await inst.createSandbox({ branch: issues[0]!.branch, sandbox: none, kastellan: { ticket: "B", branch: "b" } });
  const fast = await sb.run({ ...base, name: "implementer", kastellan: {
    role: "implementer", model: "m-fast", assess: (r) => (r.commits.length === 0 ? { outcome: "failed" } : {}) } });
  inst.markFailed(fast.kastellan);
  await sb.run({ ...base, name: "implementer-escalated", kastellan: { role: "implementer", model: "m-big", escalatesFrom: fast.kastellan } });
  await sb.run({ ...base, name: "reviewer", kastellan: { role: "reviewer", model: "m-fast" } });
  await sb.close();
  await inst.run({ ...base, name: "merger", kastellan: { role: "merger" } });
};
if (mode === "cycle") {
  await runCycle(instrument(cycleScript(), { session, statusFile, auditFile, logsDir, linesChanged: () => 42 }));
} else if (mode === "bagless") {
  const fake = createFake([{ name: "scout", commits: [] }, { name: undefined as never, commits: [] }]);
  const inst = instrument(fake, { session, statusFile, auditFile, logsDir });
  await inst.run({ ...base, name: "scout" });
  await inst.run({ ...base });
} else if (mode === "off") {
  const fake = createFake([{ name: "solo", commits: [] }]);
  const inst = instrument(fake, { session, statusFile, auditFile, logsDir, audit: false, recorder: false });
  await inst.run({ ...base, name: "solo", kastellan: { role: "implementer" } });
} else if (mode === "stdout") {
  const fake = createFake([{ name: "solo", commits: [] }]);
  const inst = instrument(fake, { session, statusFile, auditFile, logsDir });
  await inst.run({ ...base, name: "solo", logging: { type: "stdout" } });
} else if (mode === "dropin") {
  // Same cycle, caller-side difference is only where run/createSandbox come from; env drives config.
  const env = { KASTELLAN_VARIANT: "dv", KASTELLAN_PATHS_STATUS: statusFile, KASTELLAN_PATHS_AUDIT: auditFile, KASTELLAN_PATHS_LOGS: logsDir };
  await runCycle(createDropin(cycleScript(), { env, linesChanged: () => 42 }));
} else if (mode === "dropin-off") {
  const env = { KASTELLAN_RECORDER: "false", KASTELLAN_AUDIT_ENABLED: "0", KASTELLAN_PATHS_STATUS: statusFile, KASTELLAN_PATHS_AUDIT: auditFile, KASTELLAN_PATHS_LOGS: logsDir };
  const d = createDropin(createFake([{ name: "solo", commits: [] }]), { env });
  await d.run({ ...base, name: "solo", kastellan: { role: "implementer" } });
}
console.log(JSON.stringify(read()));
rmSync(logsDir, { recursive: true, force: true });
