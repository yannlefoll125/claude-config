#!/usr/bin/env -S npx tsx
// kastellan CLI. `dashboard [trackerRoot] [--port <n>]` serves the dashboard for the cwd project. Tracker commands: `tracker list [--types a,b] | view <id> | close <id>`.
import { parseArgs } from "node:util";
import { startDashboard } from "./dashboard/server.mts";
import { discardWaiting, EXEC_NOT_RUN, execInRunCopy, landWaiting, runDirOf } from "./run-elsewhere.mts";
import { init } from "./init.mts";
import { pipelineNames } from "./pipelines.mts";
import { formatReport, release, releasable, unrelease } from "./release.mts";
import { close, listReady, resolveTypes, view } from "./tracker.ts";

/** The `--run-dir` value among `args`, or undefined. */
function runDirFlag(args: string[]): string | undefined {
  return parseArgs({ args, options: { "run-dir": { type: "string" } } }).values["run-dir"];
}

const [group, cmd, id] = process.argv.slice(2);
try {
  if (group === "dashboard") {
    const { values, positionals } = parseArgs({
      args: process.argv.slice(3), allowPositionals: true, options: { port: { type: "string" } },
    });
    let port: number | undefined;
    if (values.port !== undefined) {
      port = Number(values.port);
      if (values.port.trim() === "" || !Number.isInteger(port) || port < 0 || port > 65535)
        throw new Error(`kastellan dashboard: --port must be an integer 0-65535, got "${values.port}"`);
    }
    const { url } = await startDashboard({ root: positionals[0], port });
    console.log(`Dashboard listening on ${url}`);
  } else if (group === "tracker" && cmd === "list") {
    const { values } = parseArgs({ args: process.argv.slice(4), options: { types: { type: "string" } } });
    const types = resolveTypes(values.types?.split(",").map((s) => s.trim()).filter(Boolean));
    console.log(JSON.stringify(listReady(types), null, 2));
  } else if (group === "tracker" && cmd === "view" && id) {
    process.stdout.write(view(id));
  } else if (group === "tracker" && cmd === "close" && id) {
    console.log(close(id) ? `closed ${id}` : `already closed ${id}`);
  } else if (group === "tracker" && (cmd === "release" || cmd === "unrelease")) {
    const { values, positionals } = parseArgs({
      args: process.argv.slice(4), allowPositionals: true, options: { json: { type: "boolean" } },
    });
    if (cmd === "release" && !positionals.length) {
      const list = releasable();
      console.log(values.json ? JSON.stringify(list, null, 2) : list.map((e) => `${e.effort}  ${e.releasable} releasable`).join("\n"));
    } else {
      if (!positionals.length) throw new Error("kastellan tracker unrelease: name at least one effort or ticket");
      const entries = (cmd === "release" ? release : unrelease)(positionals);
      console.log(values.json ? JSON.stringify(entries, null, 2) : formatReport(entries));
    }
  } else if (group === "run" && cmd === "land") {
    console.log(landWaiting());
  } else if (group === "run" && cmd === "discard") {
    console.log(discardWaiting());
  } else if (group === "run" && cmd === "dir") {
    const dir = runDirOf(process.cwd(), runDirFlag(process.argv.slice(4)));
    if (dir) console.log(dir); else process.exitCode = 1;
  } else if (group === "run" && cmd === "exec") {
    const rest = process.argv.slice(4);
    const sep = rest.indexOf("--");
    process.exit(await execInRunCopy(sep < 0 ? [] : rest.slice(sep + 1), process.cwd(), runDirFlag(sep < 0 ? rest : rest.slice(0, sep))));
  } else if (group === "pipelines") {
    console.log(pipelineNames(cmd).join("\n"));
  } else if (group === "init") {
    const { values } = parseArgs({
      args: process.argv.slice(3),
      options: {
        template: { type: "string" }, agent: { type: "string" }, model: { type: "string" }, sandbox: { type: "string" },
        "image-name": { type: "string" }, "dashboard-port": { type: "string" },
        recorder: { type: "string" }, audit: { type: "string" }, "audit-commit": { type: "string" },
      },
    });
    const bool = (v?: string) => (v === undefined ? undefined : !/^(0|false|off|no)$/i.test(v));
    const r = init({
      template: values.template, agent: values.agent, model: values.model, sandbox: values.sandbox,
      imageName: values["image-name"], dashboardPort: values["dashboard-port"] ? Number(values["dashboard-port"]) : undefined,
      recorder: bool(values.recorder), audit: bool(values.audit), auditCommit: bool(values["audit-commit"]),
    });
    console.log(`Scaffolded ${r.dir} (${r.files.join(", ")})`);
    if (r.steps) console.log(r.steps.join("\n"));
  } else {
    console.error(`usage: kastellan init [--template <t>] [flags] | dashboard [trackerRoot] [--port <n>] | run land | run discard | run dir [--run-dir <dir>] | run exec [--run-dir <dir>] -- <command...> (exit status ${EXEC_NOT_RUN}: the command was not run) | pipelines [file] | tracker list [--types a,b] | view <id> | close <id> | release [targets...] [--json] | unrelease <targets...> [--json]`);
    process.exit(2);
  }
} catch (e) {
  console.error((e as Error).message);
  process.exit(1);
}
