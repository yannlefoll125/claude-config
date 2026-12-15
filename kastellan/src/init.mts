// `kastellan init`: mechanical scaffold on top of upstream `sandcastle init --issue-tracker custom`.
// Runs upstream in a staging dir, validates + rewrites the result there, and only then copies
// `.sandcastle/` into the project — so an unsupported upstream version or template shape writes nothing.
import { spawnSync } from "node:child_process";
import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { CONFIG_FILE, defaultConfig } from "./config.mts";

export const SUPPORTED_UPSTREAM = ">=0.19.0 <0.20.0";
export const LOOP_TEMPLATE = "kastellan/loop";
export const TEMPLATES = [LOOP_TEMPLATE, "blank", "simple-loop", "sequential-reviewer", "parallel-planner", "parallel-planner-with-review"] as const;
const PLANNER_FAMILY = ["parallel-planner", "parallel-planner-with-review"];
const DROPIN = "@ylefoll/kastellan/dropin";

export type InitOptions = {
  template?: string;
  agent?: string;
  model?: string;
  sandbox?: string;
  imageName?: string;
  dashboardPort?: number;
  recorder?: boolean;
  audit?: boolean;
  auditCommit?: boolean;
  cwd?: string;
};

const TRACKER = {
  list: "npx kastellan tracker list",
  view: "npx kastellan tracker view <ID>",
  close: "npx kastellan tracker close <ID>",
};

// Upstream custom-tracker sentinel/markers (v0.19.x): the list sentinel sits in a !`...` shell expression.
const LIST_SENTINEL = /echo 'No issue tracker configured[^\n`]*?' >&2; exit 1/g;
const VIEW_MARKER = /<view command [^>\n]*>/g;
const CLOSE_MARKER = /<close command [^>\n]*>/g;

export const isSupported = (v: string): boolean => /^0\.19\.\d+/.test(v);

function findUpstream(from: string): string | null {
  for (let dir = resolve(from); ; dir = dirname(dir)) {
    const p = join(dir, "node_modules", "@ai-hero", "sandcastle");
    if (existsSync(join(p, "package.json"))) return p;
    if (dirname(dir) === dir) return null;
  }
}

// The loop template: files come from templates shipped in the package; upstream is not involved.
const LOOP_FILES: Record<string, string> = {
  "main.mts": "main.mts.tmpl", "pipelines.yaml": "pipelines.yaml", "CODING_STANDARDS.md": "CODING_STANDARDS.md",
  ".env.example": "env.example", ".gitignore": "gitignore",
};

// The install command of the project's package manager, from the lockfiles at its root; null = not a Node project.
function installCommand(cwd: string): string | null {
  const has = (f: string) => existsSync(join(cwd, f));
  if (has("package-lock.json")) return "npm install";
  if (has("pnpm-lock.yaml")) return "pnpm install";
  if (has("yarn.lock")) return "yarn install";
  if (has("bun.lock") || has("bun.lockb")) return "bun install";
  return has("package.json") ? "npm install" : null;
}

function worktreeBlock(cmd: string | null): string {
  if (cmd === null) return "";
  return `  worktree: {
    hooks: { sandbox: { onSandboxReady: [{ command: ${JSON.stringify(cmd)} }] } },
    copyToWorktree: ["node_modules"],
  },
`;
}

function initLoop(opts: InitOptions, target: string, cwd: string) {
  if (opts.sandbox !== undefined && opts.sandbox !== "bwrap")
    throw new Error(`kastellan init: --sandbox "${opts.sandbox}" is not supported for ${LOOP_TEMPLATE}; bwrap is the only supported value; nothing written`);
  for (const [flag, v] of [["--agent", opts.agent], ["--model", opts.model], ["--image-name", opts.imageName]] as const)
    if (v !== undefined) throw new Error(`kastellan init: ${flag} is not supported for ${LOOP_TEMPLATE}; nothing written`);
  const src = join(dirname(fileURLToPath(import.meta.url)), "templates", "loop");
  mkdirSync(target);
  for (const [out, tmpl] of Object.entries(LOOP_FILES)) cpSync(join(src, tmpl), join(target, out));
  const mainPath = join(target, "main.mts");
  writeFileSync(mainPath, readFileSync(mainPath, "utf8").replace("{{WORKTREE}}", worktreeBlock(installCommand(cwd))));
  writeFileSync(join(target, "kastellan.json"), JSON.stringify(nonDefaults(opts), null, 2) + "\n");
  return { dir: target, mainFile: "main.mts", files: readdirSync(target).sort(), steps: [
    "Next steps:",
    "  1. npm install --save-dev tsx",
    "  2. cp .sandcastle/.env.example .sandcastle/.env",
    "  3. npx tsx .sandcastle/main.mts",
  ] };
}

export function init(opts: InitOptions): { dir: string; mainFile: string; files: string[]; steps?: string[] } {
  const cwd = resolve(opts.cwd ?? process.cwd());
  const template = opts.template ?? LOOP_TEMPLATE;
  if (!(TEMPLATES as readonly string[]).includes(template))
    throw new Error(`kastellan init: unknown template "${template}" (known: ${TEMPLATES.join(", ")})`);
  const target = join(cwd, ".sandcastle");
  if (existsSync(target)) throw new Error("kastellan init: .sandcastle/ already exists; nothing written");
  if (template === LOOP_TEMPLATE) return initLoop(opts, target, cwd);

  const upstream = findUpstream(cwd) ?? findUpstream(dirname(fileURLToPath(import.meta.url)));
  if (!upstream) throw new Error("kastellan init: @ai-hero/sandcastle not found; install it first");
  const pkg = JSON.parse(readFileSync(join(upstream, "package.json"), "utf8")) as { version: string; bin?: string | Record<string, string> };
  if (!isSupported(pkg.version))
    throw new Error(`kastellan init: unsupported @ai-hero/sandcastle ${pkg.version} (supported: ${SUPPORTED_UPSTREAM}); nothing written`);
  const binRel = typeof pkg.bin === "string" ? pkg.bin : pkg.bin?.sandcastle;
  if (!binRel) throw new Error("kastellan init: upstream package has no sandcastle bin");

  const stage = mkdtempSync(join(tmpdir(), "kastellan-init-"));
  try {
    for (const f of ["package.json", "package-lock.json", "pnpm-lock.yaml", "yarn.lock", "bun.lockb", "bun.lock"])
      if (existsSync(join(cwd, f))) cpSync(join(cwd, f), join(stage, f));
    spawnSync("git", ["init", "-q"], { cwd: stage });
    const args = [
      join(upstream, binRel), "init",
      "--agent", opts.agent ?? "claude-code",
      "--sandbox", opts.sandbox ?? "docker",
      "--issue-tracker", "custom",
      "--template", template,
      "--create-label", "false", "--build-image", "false", "--install-template-deps", "false",
    ];
    if (opts.model) args.push("--model", opts.model);
    if (opts.imageName) args.push("--image-name", opts.imageName);
    const r = spawnSync(process.execPath, args, { cwd: stage, stdio: ["ignore", "pipe", "pipe"], encoding: "utf8" });
    if (r.status !== 0) throw new Error(`kastellan init: upstream sandcastle init failed (exit ${r.status})\n${r.stderr || r.stdout}`);

    const dir = join(stage, ".sandcastle");
    const mainFile = ["main.ts", "main.mts"].find((f) => existsSync(join(dir, f)));
    if (!mainFile) throw new Error("kastellan init: scaffold has no main file; unknown template shape; nothing written");

    // Tracker seam: fill every prompt, then drop the agent-facing setup doc.
    let seen = 0;
    for (const f of readdirSync(dir).filter((n) => n.endsWith(".md") && n !== "SETUP_ISSUE_TRACKER.md")) {
      const p = join(dir, f);
      const src = readFileSync(p, "utf8");
      const out = src.replace(LIST_SENTINEL, () => (seen++, TRACKER.list)).replace(VIEW_MARKER, () => (seen++, TRACKER.view)).replace(CLOSE_MARKER, () => (seen++, TRACKER.close));
      if (/SETUP_ISSUE_TRACKER/.test(out)) throw new Error(`kastellan init: unrecognised tracker placeholder in ${f}; unknown upstream shape; nothing written`);
      if (out !== src) writeFileSync(p, out);
    }
    if (seen === 0) throw new Error("kastellan init: no tracker placeholders found in prompts; unknown upstream shape; nothing written");
    rmSync(join(dir, "SETUP_ISSUE_TRACKER.md"), { force: true });

    const mainPath = join(dir, mainFile);
    writeFileSync(mainPath, swapMain(readFileSync(mainPath, "utf8"), template));

    writeFileSync(join(dir, "kastellan.json"), JSON.stringify(nonDefaults(opts), null, 2) + "\n");

    cpSync(dir, target, { recursive: true, errorOnExist: true });
    return { dir: target, mainFile, files: readdirSync(target).sort() };
  } finally {
    rmSync(stage, { recursive: true, force: true });
  }
}

function nonDefaults(o: InitOptions): Record<string, unknown> {
  const d = defaultConfig();
  const out: Record<string, unknown> = {};
  if (o.recorder !== undefined && o.recorder !== d.recorder) out.recorder = o.recorder;
  const audit: Record<string, unknown> = {};
  if (o.audit !== undefined && o.audit !== d.audit.enabled) audit.enabled = o.audit;
  if (o.auditCommit !== undefined && o.auditCommit !== d.audit.commit) audit.commit = o.auditCommit;
  if (Object.keys(audit).length) out.audit = audit;
  if (o.dashboardPort !== undefined && o.dashboardPort !== d.dashboard.port) out.dashboard = { port: o.dashboardPort };
  return out;
}

export function swapMain(src: string, template: string): string {
  let out = src;
  const ns = /^import \* as (\w+) from "@ai-hero\/sandcastle";$/m.exec(out);
  const named = /^import \{([^}]*)\} from "@ai-hero\/sandcastle";$/m.exec(out);
  if (ns) {
    const id = ns[1];
    out = out.replace(ns[0], `${ns[0]}\nimport * as kastellan from "${DROPIN}";`)
      .replace(new RegExp(`\\b${id}\\.(run|createSandbox)\\(`, "g"), "kastellan.$1(");
  } else if (named) {
    const names = named[1].split(",").map((s) => s.trim()).filter(Boolean);
    const moved: string[] = names.filter((n) => n === "run" || n === "createSandbox");
    const kept = names.filter((n) => !moved.includes(n));
    if (moved.length === 0) throw new Error("kastellan init: main file imports nothing to swap; unknown template shape; nothing written");
    out = out.replace(named[0], [
      kept.length ? `import { ${kept.join(", ")} } from "@ai-hero/sandcastle";` : "",
      `import { ${moved.join(", ")} } from "${DROPIN}";`,
    ].filter(Boolean).join("\n"));
  } else {
    throw new Error("kastellan init: main file has no sandcastle import; unknown template shape; nothing written");
  }
  if (PLANNER_FAMILY.includes(template)) out = placeBags(out);
  return out;
}

function placeBags(src: string): string {
  const hasIssue = /\bissue\.id\b/.test(src);
  let n = 0;
  const out = src.replace(/^(\s*)name: "(planner|implementer|reviewer|merger)",$/gm, (_m, indent: string, role: string) => {
    n++;
    const ticket = hasIssue && (role === "implementer" || role === "reviewer") ? ", ticket: issue.id" : "";
    return `${indent}name: "${role}",\n${indent}kastellan: { role: "${role}"${ticket} },`;
  });
  if (n === 0) throw new Error("kastellan init: planner-family main has no known runs; unknown template shape; nothing written");
  return out;
}
