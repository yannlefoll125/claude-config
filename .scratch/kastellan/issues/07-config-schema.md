# Grilling: config schema

Type: grilling
Status: resolved
Blocked by: 05, 06

## Question

The per-project config file (decision 10): name, location, and format; keys
for tracker selection, recorder/audit/audit-git toggles (decision 11), and
paths (tracker root, status/audit/log files, board page, port); the env-var
override mapping; and what init writes by default. Depends on the tracker
interface (05) and the application story (06). HITL — grilling +
domain-modeling.

## Answer

Grilled 2026-12-08, on tickets 05 and 06:

- **File**: `.sandcastle/kastellan.json`, plain JSON. No `.kastellan/`
  directory — upstream hardwires `.sandcastle/` as its anchor (worktrees,
  .env, logs, patches), so kastellan state colocates there. This settles the
  directory-naming fog.
- **v1 schema** (init writes only non-defaults; defaults live in code):
  `{ tracker: { kind: "local-md", root: ".scratch" }, recorder: true,
  audit: { enabled: true, commit: true }, board: { port: 4173 } }`, plus
  overridable-but-normally-omitted paths (status/audit/logs under
  `.sandcastle/`). `variant` is env-only.
- **Env overrides**: a single `KASTELLAN_*` scheme (nested key → underscore
  path: `KASTELLAN_BOARD_PORT`, `KASTELLAN_TRACKER_ROOT`, …). Today's ad-hoc
  names (`BOARD_ROOT`, `PORT`, `SANDCASTLE_STATUS`, `SANDCASTLE_AUDIT`,
  `BOARD_PAGE`) are dropped; this repo migrates as the only consumer. The
  variant env var becomes `KASTELLAN_VARIANT` for consistency (reconciling the
  schema answer's `SANDCASTLE_VARIANT` mention with the KASTELLAN_*-only
  decision).
- **Launch templates**: all five upstream templates supported at launch — the
  drop-in import swap is uniform and bagless runs instrument honestly
  (decision 18); the parallel-planner family additionally gets pre-placed
  judgment bags.
