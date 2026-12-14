// Prints: ready ids; ready entries as JSON; open ids (cwd = project).
import { listOpen, listReady } from "../../kastellan/src/index.ts";
const base = (t: { id: string }) => t.id.replace(/.*\//, "");
const ready = listReady(process.argv[2].split(","));
console.log(ready.map(base).join(","));
console.log(JSON.stringify(ready));
console.log(listOpen().map(base).join(","));
