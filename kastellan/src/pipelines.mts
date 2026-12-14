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

export type PipelineTable = Record<string, Record<string, unknown>>;

const isRecord = (v: unknown): v is Record<string, unknown> => typeof v === "object" && v !== null && !Array.isArray(v);

/** Reads the table: anchors and merge keys resolved. Throws (naming the file and the problem) when it
 *  is missing, unparseable or fails the envelope: a `pipelines` object of name -> object of item -> any value. */
export function loadPipelineTable(file: string = PIPELINES_FILE): PipelineTable {
  if (!existsSync(file)) throw new Error(`kastellan pipelines: the pipeline table ${file} is missing`);
  let doc: unknown;
  try { doc = parse(readFileSync(file, "utf8"), { merge: true }); }
  catch (e) { throw new Error(`kastellan pipelines: cannot parse ${file} (${e instanceof Error ? e.message : String(e)})`); }
  const p = isRecord(doc) ? doc.pipelines : undefined;
  if (!isRecord(p)) throw new Error(`kastellan pipelines: ${file} has no \`pipelines\` object`);
  for (const [name, items] of Object.entries(p))
    if (!isRecord(items)) throw new Error(`kastellan pipelines: ${file}: pipeline "${name}" must be an object of settings items`);
  return p as PipelineTable;
}
