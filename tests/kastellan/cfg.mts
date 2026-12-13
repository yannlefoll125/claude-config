// Prints a JS expression over the loaded config `c`: cfg.mts <cwd> <expr>
import { loadConfig } from "../../kastellan/src/index.ts";
const [cwd, expr] = process.argv.slice(2) as [string, string];
const c = loadConfig({ cwd });
console.log(expr ? new Function("c", `return (${expr})`)(c) : "");
