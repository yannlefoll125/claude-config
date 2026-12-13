#!/usr/bin/env -S npx tsx
// kastellan CLI. `board [trackerRoot] [--port <n>]` serves the board for the cwd project. Tracker commands: `tracker list | view <id> | close <id>`.
import { parseArgs } from "node:util";
import { startBoard } from "./board/server.mts";
import { init } from "./init.mts";
import { close, listOpen, view } from "./tracker.ts";

const [group, cmd, id] = process.argv.slice(2);
try {
  if (group === "board") {
    const { values, positionals } = parseArgs({
      args: process.argv.slice(3), allowPositionals: true, options: { port: { type: "string" } },
    });
    let port: number | undefined;
    if (values.port !== undefined) {
      port = Number(values.port);
      if (values.port.trim() === "" || !Number.isInteger(port) || port < 0 || port > 65535)
        throw new Error(`kastellan board: --port must be an integer 0-65535, got "${values.port}"`);
    }
    const { url } = await startBoard({ root: positionals[0], port });
    console.log(`Board listening on ${url}`);
  } else if (group === "tracker" && cmd === "list") {
    console.log(JSON.stringify(listOpen(), null, 2));
  } else if (group === "tracker" && cmd === "view" && id) {
    process.stdout.write(view(id));
  } else if (group === "tracker" && cmd === "close" && id) {
    console.log(close(id) ? `closed ${id}` : `already closed ${id}`);
  } else if (group === "init") {
    const { values } = parseArgs({
      args: process.argv.slice(3),
      options: {
        template: { type: "string" }, agent: { type: "string" }, model: { type: "string" }, sandbox: { type: "string" },
        "image-name": { type: "string" }, "board-port": { type: "string" },
        recorder: { type: "string" }, audit: { type: "string" }, "audit-commit": { type: "string" },
      },
    });
    if (!values.template) throw new Error("kastellan init: --template is required");
    const bool = (v?: string) => (v === undefined ? undefined : !/^(0|false|off|no)$/i.test(v));
    const r = init({
      template: values.template, agent: values.agent, model: values.model, sandbox: values.sandbox,
      imageName: values["image-name"], boardPort: values["board-port"] ? Number(values["board-port"]) : undefined,
      recorder: bool(values.recorder), audit: bool(values.audit), auditCommit: bool(values["audit-commit"]),
    });
    console.log(`Scaffolded ${r.dir} (${r.files.join(", ")})`);
  } else {
    console.error("usage: kastellan init --template <t> [flags] | board [trackerRoot] [--port <n>] | tracker list | view <id> | close <id>");
    process.exit(2);
  }
} catch (e) {
  console.error((e as Error).message);
  process.exit(1);
}
