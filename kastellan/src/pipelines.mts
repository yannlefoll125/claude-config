// Pipeline names: the keys under `pipelines:` in the pipeline table. Only key names are read.
import { existsSync, readFileSync } from "node:fs";
import { parse } from "yaml";

export const PIPELINES_FILE = ".sandcastle/pipelines.yaml";

/** Missing file -> ["task"]. Unparseable file or no `pipelines` object -> throws, naming the file. */
export function pipelineNames(file: string = PIPELINES_FILE): string[] {
  if (!existsSync(file)) return ["task"];
  let doc: unknown;
  try { doc = parse(readFileSync(file, "utf8")); }
  catch (e) { throw new Error(`kastellan pipelines: cannot parse ${file} (${e instanceof Error ? e.message : String(e)})`); }
  const p = (doc as { pipelines?: unknown } | null)?.pipelines;
  if (typeof p !== "object" || p === null || Array.isArray(p))
    throw new Error(`kastellan pipelines: ${file} has no \`pipelines\` object`);
  return Object.keys(p);
}
