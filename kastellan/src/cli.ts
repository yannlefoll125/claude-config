#!/usr/bin/env -S npx tsx
// kastellan CLI. Tracker commands: `tracker list | view <id> | close <id>`.
import { close, listOpen, view } from "./tracker.ts";

const [group, cmd, id] = process.argv.slice(2);
try {
  if (group === "tracker" && cmd === "list") {
    console.log(JSON.stringify(listOpen(), null, 2));
  } else if (group === "tracker" && cmd === "view" && id) {
    process.stdout.write(view(id));
  } else if (group === "tracker" && cmd === "close" && id) {
    console.log(close(id) ? `closed ${id}` : `already closed ${id}`);
  } else {
    console.error("usage: kastellan tracker list | view <id> | close <id>");
    process.exit(2);
  }
} catch (e) {
  console.error((e as Error).message);
  process.exit(1);
}
