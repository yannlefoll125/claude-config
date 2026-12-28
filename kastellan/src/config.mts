// Config loader: `.sandcastle/kastellan.json` (plain JSON, partial) over in-code defaults,
// with `KASTELLAN_*` env overrides on top (nested key -> underscore path, upper-cased).
// `KASTELLAN_VARIANT` is env-only and is not part of the config shape.
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";

export type KastellanConfig = {
  tracker: { kind: string; root: string; untyped: string; label: string; hold: string[] };
  recorder: boolean;
  audit: { enabled: boolean; commit: boolean };
  dashboard: { port: number };
  paths: { status: string; audit: string; logs: string };
};

export const defaultConfig = (): KastellanConfig => ({
  tracker: { kind: "local-md", root: ".scratch", untyped: "task", label: "Sandcastle", hold: ["ready-for-human", "needs-triage", "needs-info"] },
  recorder: true,
  audit: { enabled: true, commit: true },
  dashboard: { port: 4173 },
  paths: { status: ".sandcastle/status.json", audit: ".sandcastle/audit.jsonl", logs: ".sandcastle/logs" },
});

export const CONFIG_FILE = ".sandcastle/kastellan.json";

type Json = Record<string, unknown>;
const isObj = (v: unknown): v is Json => typeof v === "object" && v !== null && !Array.isArray(v);

// Deep-merge `over` into a copy of `base`, keeping only keys `base` knows (typo-safe, type-checked).
function merge<T extends Json>(base: T, over: unknown, where: string): T {
  const out: Json = { ...base };
  if (over === undefined) return out as T;
  if (!isObj(over)) throw new Error(`kastellan config: ${where || "root"} must be an object`);
  for (const [k, v] of Object.entries(over)) {
    const cur = base[k];
    if (cur === undefined) continue;
    if (isObj(cur)) out[k] = merge(cur, v, `${where}${k}.`);
    else if (Array.isArray(cur)) {
      if (!Array.isArray(v) || v.some((x) => typeof x !== "string"))
        throw new Error(`kastellan config: ${where}${k} must be an array of strings`);
      out[k] = [...v];
    }
    else if (typeof v !== typeof cur) throw new Error(`kastellan config: ${where}${k} must be a ${typeof cur}`);
    else out[k] = v;
  }
  return out as T;
}

const envName = (path: string[]) => "KASTELLAN_" + path.join("_").toUpperCase();

function parseEnv(raw: string, like: unknown, name: string): unknown {
  if (Array.isArray(like)) return raw.split(",").map((s) => s.trim()).filter(Boolean);
  if (typeof like === "boolean") {
    if (/^(1|true|on|yes)$/i.test(raw)) return true;
    if (/^(0|false|off|no)$/i.test(raw)) return false;
    throw new Error(`${name} must be a boolean (true/false), got "${raw}"`);
  }
  if (typeof like === "number") {
    const n = Number(raw);
    if (raw.trim() === "" || !Number.isFinite(n)) throw new Error(`${name} must be a number, got "${raw}"`);
    return n;
  }
  return raw;
}

function overlayEnv<T extends Json>(cfg: T, env: NodeJS.ProcessEnv, path: string[] = []): T {
  const out: Json = {};
  for (const [k, v] of Object.entries(cfg)) {
    const p = [...path, k];
    if (isObj(v)) { out[k] = overlayEnv(v, env, p); continue; }
    const name = envName(p);
    const raw = env[name];
    out[k] = raw === undefined || raw === "" ? v : parseEnv(raw, v, name);
  }
  return out as T;
}

export type LoadOptions = { cwd?: string; env?: NodeJS.ProcessEnv; file?: string };

/** Defaults < config file < KASTELLAN_* env. Absent or partial file is fine. */
export function loadConfig(opts: LoadOptions = {}): KastellanConfig {
  const env = opts.env ?? process.env;
  const file = opts.file ?? join(opts.cwd ?? process.cwd(), CONFIG_FILE);
  let fromFile: unknown;
  if (existsSync(file)) {
    try { fromFile = JSON.parse(readFileSync(file, "utf8")); }
    catch (e) { throw new Error(`kastellan config: cannot parse ${file} (${e instanceof Error ? e.message : String(e)})`); }
  }
  return overlayEnv(merge(defaultConfig(), fromFile, ""), env);
}

/** The env-only A/B label. */
export const variantFromEnv = (env: NodeJS.ProcessEnv = process.env): string | undefined =>
  env.KASTELLAN_VARIANT || undefined;
