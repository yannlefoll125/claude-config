// local-md tracker: reads and mutates the markdown tickets under a tracker root.
// Ticket id = repo-relative (cwd-relative) path of the ticket file.
import { readdirSync, readFileSync, writeFileSync, existsSync } from "node:fs";
import { join, relative, resolve } from "node:path";

export interface Ticket {
  id: string;
  title: string;
  status: string | null;
  blockedBy: string[];
}

const CLOSED = new Set(["done", "resolved"]);
const STATUS_RE = /^(\**Status:\**\s*)(.+?)\s*$/m;

export function trackerRoot(env: NodeJS.ProcessEnv = process.env): string {
  return resolve(env.KASTELLAN_TRACKER_ROOT || ".scratch");
}

const strip = (s: string) => s.replace(/\*+/g, "").trim();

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

// "Blocked by: 02, 03 (note)" -> ["02","03"]; parenthetical notes are ignored.
function blockers(body: string): string[] {
  const line = body.match(/^\**Blocked by:\**\s*(.+?)\s*$/im)?.[1] ?? "";
  return line.replace(/\([^)]*\)/g, "").match(/\b\d+\b/g) ?? [];
}

function parse(file: string): Ticket & { body: string } {
  const body = readFileSync(file, "utf8");
  const status = body.match(STATUS_RE)?.[2];
  return {
    id: relative(process.cwd(), file),
    title: body.match(/^#\s+(.+)$/m)?.[1].trim() ?? file,
    status: status ? strip(status) : null,
    blockedBy: blockers(body),
    body,
  };
}

export function listOpen(root = trackerRoot()): Ticket[] {
  return ticketFiles(root)
    .map(parse)
    .filter((t) => !t.status || !CLOSED.has(t.status.toLowerCase()))
    .map(({ body: _b, ...t }) => t);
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
  if (cur && strip(cur).toLowerCase() === "done") return false;
  if (cur) body = body.replace(STATUS_RE, (_m, pre) => `${pre}done`);
  else body = /^#\s.*$/m.test(body)
    ? body.replace(/^(#\s.*)$/m, "$1\n\nStatus: done")
    : `Status: done\n\n${body}`;
  if (!/^## Comments\s*$/m.test(body)) body = `${body.replace(/\s*$/, "")}\n\n## Comments\n`;
  body = `${body.replace(/\s*$/, "")}\n\nClosed: Status set to done.\n`;
  writeFileSync(file, body);
  return true;
}
