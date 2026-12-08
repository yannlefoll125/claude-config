#!/usr/bin/env -S npx tsx
// kastellan CLI. `board [trackerRoot]` serves the board for the cwd project. Tracker commands: `tracker list | view <id> | close <id>`.
import { startBoard } from "./board/server.mts";
import { close, listOpen, view } from "./tracker.ts";

const [group, cmd, id] = process.argv.slice(2);
try {
  if (group === "board") {
    const { url } = await startBoard({ root: cmd });
    console.log(`Board listening on ${url}`);
  } else if (group === "tracker" && cmd === "list") {
    console.log(JSON.stringify(listOpen(), null, 2));
  } else if (group === "tracker" && cmd === "view" && id) {
    process.stdout.write(view(id));
  } else if (group === "tracker" && cmd === "close" && id) {
    console.log(close(id) ? `closed ${id}` : `already closed ${id}`);
  } else {
    console.error("usage: kastellan board [trackerRoot] | tracker list | view <id> | close <id>");
    process.exit(2);
  }
} catch (e) {
  console.error((e as Error).message);
  process.exit(1);
}
