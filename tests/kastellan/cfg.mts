// Prints a JS expression over the loaded config `c`: cfg.mts <cwd> <expr>
import { loadConfig } from "@ylefoll/kastellan";
const [cwd, expr] = process.argv.slice(2) as [string, string];
const c = loadConfig({ cwd });
console.log(expr ? new Function("c", `return (${expr})`)(c) : "");
