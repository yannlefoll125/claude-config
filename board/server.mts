// Read-only issue board: scans a tracker root and serves the board as JSON
// plus one static page. No mutating endpoint exists (non-GET/HEAD → 405).
// Usage: tsx board/server.mts [trackerRoot]   env: BOARD_ROOT, PORT, SANDCASTLE_STATUS, SANDCASTLE_AUDIT, BOARD_PAGE (0 = ephemeral)
import { createServer } from "node:http";
import { readdirSync, readFileSync, existsSync, statSync } from "node:fs";
import { join, relative, resolve, dirname, basename } from "node:path";
import { createHash } from "node:crypto";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const repoRoot = resolve(here, "..");
const root = resolve(process.argv[2] ?? process.env.BOARD_ROOT ?? join(repoRoot, ".scratch"));
// Card ids and spec paths are relative to the tracker root's parent.
const idBase = dirname(root);
// Sandcastle status file written by kastellan/src/recorder.mts.
const statusFile = resolve(process.env.SANDCASTLE_STATUS ?? join(repoRoot, ".sandcastle", "status.json"));
// Audit log written by kastellan/src/audit.mts (JSONL, one record per agent run).
const auditFile = resolve(process.env.SANDCASTLE_AUDIT ?? join(repoRoot, ".sandcastle", "audit.jsonl"));
// Page file served at "/"; its content hash rides the board poll so open tabs can self-reload.
const pageFile = resolve(process.env.BOARD_PAGE ?? join(here, "index.html"));
const pageHash = () => createHash("sha256").update(readFileSync(pageFile)).digest("hex").slice(0, 16);
const port = Number(process.env.PORT ?? 4173);

const dirs = (p: string) =>
  readdirSync(p, { withFileTypes: true }).filter((e) => e.isDirectory()).map((e) => e.name).sort();

const COLUMNS: Record<string, string> = {
  "ready-for-human": "ready-for-human", "ready-for-agent": "ready-for-agent", claimed: "ready-for-agent",
  done: "done", resolved: "done", wontfix: "wontfix",
};
// needs-triage, needs-info, missing and unknown statuses all land in inbox.
const COLUMN_ORDER = ["inbox", "ready-for-human", "ready-for-agent", "done", "wontfix"];
const columnOf = (status: string | null) => (status && COLUMNS[status]) || "inbox";

function readCard(file: string) {
  const body = readFileSync(file, "utf8");
  const title = body.match(/^#\s+(.+)$/m)?.[1].trim() ?? basename(file);
  const status = body.match(/^\**Status:\**\s*(.+?)\s*$/m)?.[1].replace(/\*+/g, "").trim() ?? null;
  const type = body.match(/^\**Type:\**\s*(.+?)\s*$/m)?.[1].replace(/\*+/g, "").trim() ?? null;
  return { id: relative(idBase, file), title, status, type, column: columnOf(status), body };
}

// "Blocked by: 02, 03 (note)" -> ["02","03"]; parenthetical notes are ignored.
function blockerNums(body: string): string[] {
  const line = body.match(/^\**Blocked by:\**\s*(.+?)\s*$/mi)?.[1] ?? "";
  return line.replace(/\([^)]*\)/g, "").match(/\b\d+\b/g) ?? [];
}

const hasIssues = (d: string) => existsSync(join(d, "issues")) && statSync(join(d, "issues")).isDirectory();

function readLane(dir: string, name: string, parent: string | null) {
  const issues = join(dir, "issues");
  const cards = readdirSync(issues, { withFileTypes: true })
    .filter((e) => e.isFile() && e.name.endsWith(".md"))
    .map((e) => e.name).sort()
    .map((f) => ({ file: f, card: readCard(join(issues, f)) }));
  // Blockers resolve by number within this issues/ dir only; a missing or
  // unfinished one blocks (dangling references fail visible).
  const stripZeros = (n: string) => n.replace(/^0+(?=\d)/, "");
  const columnByNum = new Map(
    cards.map(({ file, card }) => [stripZeros(file.match(/^\d+/)?.[0] ?? ""), card.column]),
  );
  const isDone = (n: string) => columnByNum.get(stripZeros(n)) === "done";
  const out = cards.map(({ card }) => ({ ...card, blocked: blockerNums(card.body).some((n) => !isDone(n)) }));
  const ref = ["spec.md", "map.md"].find((f) => existsSync(join(dir, f)));
  const label = parent ? `${parent} / ${basename(dir)}` : name;
  const counts: Record<string, number> = {};
  for (const col of COLUMN_ORDER) counts[col] = 0;
  for (const c of out) counts[c.column]++;
  const allDone = out.length > 0 && out.every((c) => c.column === "done" || c.column === "wontfix");
  const spec = ref ? relative(idBase, join(dir, ref)) : null;
  const specBody = ref ? readFileSync(join(dir, ref), "utf8") : null;
  // Activity = newest mtime over ticket files and spec/map (no git calls).
  const files = [...cards.map(({ file }) => join(issues, file)), ...(ref ? [join(dir, ref)] : [])];
  const activity = Math.max(0, ...files.map((f) => statSync(f).mtimeMs));
  return { name, label, parent, spec, specBody, allDone, counts, activity, cards: out };
}

function scan() {
  const lanes = [];
  if (!existsSync(root)) return { root, lanes };
  for (const d of dirs(root)) {
    const dir = join(root, d);
    if (hasIssues(dir))
      lanes.push(readLane(dir, d, null));
    for (const s of dirs(dir)) {
      if (s === "issues") continue;
      const sub = join(dir, s);
      if (hasIssues(sub)) lanes.push(readLane(sub, `${d}/${s}`, d));
    }
  }
  // Active efforts first, then all-done; newest activity first within each
  // group, name order as tie-break.
  lanes.sort((a, b) => Number(a.allDone) - Number(b.allDone) || b.activity - a.activity || (a.name < b.name ? -1 : a.name > b.name ? 1 : 0));
  return { root, lanes };
}

function readStatus() {
  try {
    return JSON.parse(readFileSync(statusFile, "utf8"));
  } catch {
    return { session: null, agents: [] }; // no session recorded (or unreadable)
  }
}

// Records verbatim in file order; unparseable lines are skipped silently.
function readAudit() {
  let text = "";
  try { text = readFileSync(auditFile, "utf8"); } catch { return { records: [] }; }
  const records = [];
  for (const line of text.split("\n")) {
    if (!line.trim()) continue;
    try { records.push(JSON.parse(line)); } catch { /* skip malformed line */ }
  }
  return { records };
}

const server = createServer((req, res) => {
  if (req.method !== "GET" && req.method !== "HEAD") {
    res.writeHead(405, { Allow: "GET, HEAD" }).end();
    return;
  }
  const path = new URL(req.url ?? "/", "http://x").pathname;
  if (path === "/api/board") {
    res.writeHead(200, { "Content-Type": "application/json", "Cache-Control": "no-store" });
    res.end(JSON.stringify({ ...scan(), pageHash: pageHash() }));
  } else if (path === "/api/sandcastle") {
    res.writeHead(200, { "Content-Type": "application/json", "Cache-Control": "no-store" });
    res.end(JSON.stringify(readStatus()));
  } else if (path === "/api/audit") {
    res.writeHead(200, { "Content-Type": "application/json", "Cache-Control": "no-store" });
    res.end(JSON.stringify(readAudit()));
  } else if (path === "/") {
    res.writeHead(200, { "Content-Type": "text/html; charset=utf-8" });
    res.end(readFileSync(pageFile));
  } else {
    res.writeHead(404).end();
  }
});

server.listen(port, "127.0.0.1", () => {
  const addr = server.address();
  console.log(`Board listening on http://localhost:${typeof addr === "object" && addr ? addr.port : port}`);
});
