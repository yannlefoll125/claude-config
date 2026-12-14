// The release gate: `tracker release` / `unrelease` add and remove the gate label on a ticket's `Labels:` line.
import { existsSync, readdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { join, relative, resolve } from "node:path";
import { loadConfig } from "./config.mts";
import { pipelineNames } from "./pipelines.mts";
import { isClosed, parseTicket, stripBold } from "./tickets.mts";

export interface ReleaseEntry { outcome: string; id: string; status: string | null; note: string }
export interface EffortCount { effort: string; releasable: number }

const LABELS_RE = /^(\**Labels:\**[ \t]*)(.+?)[ \t]*$/m;
const STATUS_LINE_RE = /^(\**)Status:\**[ \t]*.+$/m;

const labelList = (body: string): string[] =>
  (body.match(LABELS_RE)?.[2] ?? "").split(",").map((s) => stripBold(s)).filter(Boolean);

const hasLabel = (body: string, label: string) =>
  labelList(body).some((l) => l.toLowerCase() === label.toLowerCase());

export function addLabel(body: string, label: string): string {
  if (LABELS_RE.test(body)) return body.replace(LABELS_RE, (_m, pre, list) => `${pre}${list}, ${label}`);
  const st = body.match(STATUS_LINE_RE);
  if (st) {
    const line = st[1] ? `**Labels:** ${label}` : `Labels: ${label}`;
    return body.replace(STATUS_LINE_RE, (m) => `${m}\n${line}`);
  }
  if (/^#\s.*$/m.test(body)) return body.replace(/^(#\s.*)$/m, `$1\n\nLabels: ${label}`);
  return `Labels: ${label}\n\n${body}`;
}

export function removeLabel(body: string, label: string): string {
  const m = body.match(LABELS_RE);
  if (!m) return body;
  const keep = m[2].split(",").map((s) => s.trim()).filter((l) => l && stripBold(l).toLowerCase() !== label.toLowerCase());
  if (keep.length) return body.replace(LABELS_RE, (_m, pre) => `${pre}${keep.join(", ")}`);
  return body.replace(/^\**Labels:\**[^\n]*\n?/m, "");
}

function ungatedCheck(label: string, verb: string) {
  if (!label)
    throw new Error(`kastellan tracker ${verb}: the tracker is ungated (tracker.label is empty); every open ticket of a pipeline type is already plannable`);
}

const isDir = (p: string) => existsSync(p) && statSync(p).isDirectory();
const issueFiles = (dir: string) =>
  existsSync(join(dir, "issues"))
    ? readdirSync(join(dir, "issues")).filter((n) => n.endsWith(".md")).sort().map((n) => join(dir, "issues", n))
    : [];

function efforts(dir: string): string[] {
  const out: string[] = [];
  if (!isDir(dir)) return out;
  if (isDir(join(dir, "issues"))) out.push(dir);
  for (const e of readdirSync(dir, { withFileTypes: true }).sort((a, b) => (a.name < b.name ? -1 : 1)))
    if (e.isDirectory() && e.name !== "issues") out.push(...efforts(join(dir, e.name)));
  return out;
}

function resolveTargets(targets: string[], root: string): string[] {
  const files: string[] = [];
  for (const t of targets) {
    const abs = resolve(t);
    const slug = resolve(root, t);
    let found: string[] | null = null;
    if (isDir(slug) && isDir(join(slug, "issues"))) found = issueFiles(slug);
    else if (existsSync(abs) && statSync(abs).isFile()) found = [abs];
    else if (isDir(abs)) found = isDir(join(abs, "issues")) ? issueFiles(abs) : abs.endsWith("issues") ? issueFiles(resolve(abs, "..")) : [];
    if (!found) throw new Error(`kastellan tracker: no such effort or ticket: ${t}`);
    for (const f of found) if (!files.includes(f)) files.push(f);
  }
  return files;
}

function blockNote(file: string, body: string, blockers: string[], label: string): string {
  if (!blockers.length) return "";
  const dir = join(file, "..");
  const names = readdirSync(dir).filter((n) => n.endsWith(".md"));
  const open: string[] = [];
  const unreleased: string[] = [];
  for (const n of blockers) {
    const f = names.find((x) => x.startsWith(`${n}-`) || x.replace(/\.md$/, "") === n);
    const b = f ? readFileSync(join(dir, f), "utf8") : null;
    if (b !== null && isClosed(parseTicket(b, f!).status)) continue;
    open.push(n);
    if (b === null || !hasLabel(b, label)) unreleased.push(n);
  }
  if (!open.length) return "";
  return unreleased.length ? `blocked; unreleased blockers: ${unreleased.join(", ")}` : "blocked";
}

export function release(targets: string[], opts: { env?: NodeJS.ProcessEnv } = {}): ReleaseEntry[] {
  const cfg = loadConfig({ env: opts.env }).tracker;
  ungatedCheck(cfg.label, "release");
  const files = resolveTargets(targets, resolve(cfg.root));
  const types = pipelineNames();
  return files.map((file) => {
    const body = readFileSync(file, "utf8");
    const t = parseTicket(body, file, cfg.untyped);
    const id = relative(process.cwd(), file);
    const note = blockNote(file, body, t.blockedBy, cfg.label);
    const entry = (outcome: string, n = note): ReleaseEntry => ({ outcome, id, status: t.status, note: n });
    if (isClosed(t.status)) return entry("closed");
    if (!t.type) return entry("skipped", "no type");
    if (!types.includes(t.type)) return entry("skipped", `type ${t.type} not handled by any pipeline`);
    if (hasLabel(body, cfg.label)) return entry("already-released");
    writeFileSync(file, addLabel(body, cfg.label));
    return entry("released");
  });
}

export function unrelease(targets: string[], opts: { env?: NodeJS.ProcessEnv } = {}): ReleaseEntry[] {
  const cfg = loadConfig({ env: opts.env }).tracker;
  ungatedCheck(cfg.label, "unrelease");
  return resolveTargets(targets, resolve(cfg.root)).map((file) => {
    const body = readFileSync(file, "utf8");
    const t = parseTicket(body, file, cfg.untyped);
    const id = relative(process.cwd(), file);
    if (!hasLabel(body, cfg.label)) return { outcome: "not-released", id, status: t.status, note: "" };
    writeFileSync(file, removeLabel(body, cfg.label));
    return { outcome: "unreleased", id, status: t.status, note: "" };
  });
}

/** Bare `release`: each effort with its count of releasable tickets. Writes nothing. */
export function releasable(opts: { env?: NodeJS.ProcessEnv } = {}): EffortCount[] {
  const cfg = loadConfig({ env: opts.env }).tracker;
  ungatedCheck(cfg.label, "release");
  const root = resolve(cfg.root);
  const types = pipelineNames();
  return efforts(root).map((dir) => ({
    effort: relative(root, dir),
    releasable: issueFiles(dir).filter((f) => {
      const body = readFileSync(f, "utf8");
      const t = parseTicket(body, f, cfg.untyped);
      return !isClosed(t.status) && !!t.type && types.includes(t.type) && !hasLabel(body, cfg.label);
    }).length,
  }));
}

export function formatReport(entries: ReleaseEntry[]): string {
  const lines = entries.map((e) => `${e.outcome}  ${e.id}  ${e.status ?? "-"}  ${e.note}`.trimEnd());
  const counts = new Map<string, number>();
  for (const e of entries) counts.set(e.outcome, (counts.get(e.outcome) ?? 0) + 1);
  lines.push(`${entries.length} ticket(s): ${[...counts].map(([k, v]) => `${v} ${k}`).join(", ") || "nothing to do"}`);
  return lines.join("\n");
}
