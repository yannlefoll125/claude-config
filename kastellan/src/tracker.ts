// local-md tracker: reads and mutates the markdown tickets under a tracker root.
// Ticket id = repo-relative (cwd-relative) path of the ticket file.
import { readdirSync, readFileSync, writeFileSync, existsSync } from "node:fs";
import { dirname, join, relative, resolve } from "node:path";
import { loadConfig } from "./config.mts";
import { pipelineNames } from "./pipelines.mts";
import { hasLabel, isClosed, isHeld, parseTicket, stripBold } from "./tickets.mts";

export interface Ticket {
  id: string;
  title: string;
  status: string | null;
  type: string | null;
  blockedBy: string[];
  labels: string[];
}

const STATUS_RE = /^(\**Status:\**\s*)(.+?)\s*$/m;

export function trackerRoot(env: NodeJS.ProcessEnv = process.env): string {
  return resolve(loadConfig({ env }).tracker.root);
}

function ticketFiles(dir: string, inIssues = false): string[] {
  if (!existsSync(dir)) return [];
  const out: string[] = [];
  for (const e of readdirSync(dir, { withFileTypes: true }).sort((a, b) => (a.name < b.name ? -1 : 1))) {
    const p = join(dir, e.name);
    if (e.isDirectory()) out.push(...ticketFiles(p, e.name === "issues"));
    else if (inIssues && e.isFile() && e.name.endsWith(".md")) out.push(p);
  }
  return out;
}

function parse(file: string, untyped: string): Ticket & { body: string } {
  const body = readFileSync(file, "utf8");
  const { title, status, type, blockedBy, labels } = parseTicket(body, file, untyped);
  return { id: relative(process.cwd(), file), title, status, type, blockedBy, labels, body };
}

export function listOpen(root = trackerRoot()): Ticket[] {
  const { untyped } = loadConfig().tracker;
  return ticketFiles(root)
    .map((f) => parse(f, untyped))
    .filter((t) => !isClosed(t.status))
    .map(({ body: _b, ...t }) => t);
}

/** The work list: open, released (any open ticket when ungated), unblocked, effective type in `types`. */
export function listReady(types: string[], root = trackerRoot()): Ticket[] {
  const { untyped, label, hold } = loadConfig().tracker;
  const all = ticketFiles(root).map((f) => ({ f, t: parse(f, untyped) }));
  const closedBlocker = (dir: string, n: string) => {
    const hit = all.find(({ f }) => {
      if (dirname(f) !== dir) return false;
      const base = f.slice(dir.length + 1);
      return base.startsWith(`${n}-`) || base.replace(/\.md$/, "") === n;
    });
    return !!hit && isClosed(hit.t.status);
  };
  return all
    .filter(({ f, t }) =>
      !isClosed(t.status) && !isHeld(t.status, hold) && !!t.type && types.includes(t.type) &&
      (!label || hasLabel(t.body, label)) &&
      t.blockedBy.every((n) => closedBlocker(dirname(f), n)))
    .map(({ t: { body: _b, ...t } }) => t);
}

/** Names the pipeline table allows; `--types` must stay inside this set. */
export function resolveTypes(requested: string[] | undefined): string[] {
  const valid = pipelineNames();
  if (!requested) return valid;
  const bad = requested.find((r) => !valid.includes(r));
  if (bad !== undefined) throw new Error(`kastellan tracker list: unknown type "${bad}"; valid types: ${valid.join(", ")}`);
  return requested;
}

function fileOf(id: string): string {
  const file = resolve(id);
  if (!existsSync(file)) throw new Error(`no such ticket: ${id}`);
  return file;
}

export function view(id: string): string {
  return readFileSync(fileOf(id), "utf8");
}

export function close(id: string): boolean {
  const file = fileOf(id);
  let body = readFileSync(file, "utf8");
  const cur = body.match(STATUS_RE)?.[2];
  if (cur && stripBold(cur).toLowerCase() === "done") return false;
  if (cur) body = body.replace(STATUS_RE, (_m, pre) => `${pre}done`);
  else body = /^#\s.*$/m.test(body)
    ? body.replace(/^(#\s.*)$/m, "$1\n\nStatus: done")
    : `Status: done\n\n${body}`;
  if (!/^## Comments\s*$/m.test(body)) body = `${body.replace(/\s*$/, "")}\n\n## Comments\n`;
  body = `${body.replace(/\s*$/, "")}\n\nClosed: Status set to done.\n`;
  writeFileSync(file, body);
  return true;
}
