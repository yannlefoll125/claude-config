// Prints pipelineNames() for each given file, comma-joined, space-separated.
import { pipelineNames } from "../../kastellan/src/index.ts";
console.log(process.argv.slice(2).map((f) => pipelineNames(f).join(",")).join(" "));
