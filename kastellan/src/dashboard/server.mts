// Read-only dashboard: scans a tracker root and serves the tracker board as JSON
// plus one static page. No mutating endpoint exists (non-GET/HEAD → 405).
// Config (shared loader): tracker.root, paths.status, paths.audit, dashboard.port, recorder, audit.enabled;
// KASTELLAN_* env overrides apply. Disabled sources have no tab and their endpoint 404s.
import { createServer, type Server } from "node:http";
import { readdirSync, readFileSync, existsSync, statSync } from "node:fs";
import { join, relative, resolve, dirname, basename } from "node:path";
import { createHash } from "node:crypto";
import { fileURLToPath } from "node:url";
import { loadConfig, type KastellanConfig } from "../config.mts";

const here = dirname(fileURLToPath(import.meta.url));

export type DashboardOptions = {
  /** Project directory; config file and relative paths resolve against it. Default: process.cwd(). */
  cwd?: string;
  env?: NodeJS.ProcessEnv;
  /** Tracker root override (else config tracker.root). */
  root?: string;
  /** Page file override (else the packaged index.html). */
  page?: string;
  config?: KastellanConfig;
  /** Port override (else config dashboard.port, which already honours KASTELLAN_DASHBOARD_PORT). */
  port?: number;
};

export function startDashboard(opts: DashboardOptions = {}): Promise<{ server: Server; port: number; url: string }> {
  const cwd = resolve(opts.cwd ?? process.cwd());
  const cfg = opts.config ?? loadConfig({ cwd, env: opts.env });
  const root = resolve(cwd, opts.root ?? cfg.tracker.root);
  // Card ids and spec paths are relative to the tracker root's parent.
  const idBase = dirname(root);
  const statusFile = resolve(cwd, cfg.paths.status);
  const auditFile = resolve(cwd, cfg.paths.audit);
  const tabs = { sandcastle: cfg.recorder, audit: cfg.audit.enabled };
  // Page file served at "/"; its content hash rides the dashboard poll so open tabs can self-reload.
  const pageFile = resolve(opts.page ?? (opts.env ?? process.env).KASTELLAN_DASHBOARD_PAGE ?? join(here, "index.html"));
  const pageHash = () => createHash("sha256").update(readFileSync(pageFile)).digest("hex").slice(0, 16);
  const port = opts.port ?? cfg.dashboard.port;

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
    const lanes: ReturnType<typeof readLane>[] = [];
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
    if (path === "/api/dashboard") {
      res.writeHead(200, { "Content-Type": "application/json", "Cache-Control": "no-store" });
      res.end(JSON.stringify({ ...scan(), tabs, pageHash: pageHash() }));
    } else if (path === "/api/sandcastle" && tabs.sandcastle) {
      res.writeHead(200, { "Content-Type": "application/json", "Cache-Control": "no-store" });
      res.end(JSON.stringify(readStatus()));
    } else if (path === "/api/audit" && tabs.audit) {
      res.writeHead(200, { "Content-Type": "application/json", "Cache-Control": "no-store" });
      res.end(JSON.stringify(readAudit()));
    } else if (path === "/") {
      res.writeHead(200, { "Content-Type": "text/html; charset=utf-8" });
      res.end(readFileSync(pageFile));
    } else {
      res.writeHead(404).end();
    }
  });

  return new Promise((ok) => server.listen(port, "127.0.0.1", () => {
    const addr = server.address();
    const p = typeof addr === "object" && addr ? addr.port : port;
    ok({ server, port: p, url: `http://localhost:${p}` });
  }));
}
