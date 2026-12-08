# 11: Config file + `KASTELLAN_*` env scheme + drop-in module

Type: task
Status: done

Spec: `../spec.md` (Implementation Decisions: config, env overrides, drop-in
module).

**What to build:** One config file per consuming project drives everything,
and instrumenting a main file becomes a single import line. The package gains
a config loader for `.sandcastle/kastellan.json` (plain JSON; defaults live
in code; the v1 schema from the spec — tracker kind/root, recorder,
audit.enabled/commit, board.port, optional path overrides) and a single
`KASTELLAN_*` env-override scheme (nested key → underscore path;
`KASTELLAN_VARIANT` is env-only). On top of both, a drop-in package export
provides pre-instrumented same-shaped `run`/`createSandbox` that reads the
config and derives session facts (sessionId, baseCommit, variant) at import;
the `instrument()` factory stays exported for advanced use.

**Blocked by:** 10 (`instrument()` wrapper).

- [ ] Config loader: defaults apply when the file is absent or partial; a
      written file needs only non-defaults; env overrides win over file
      values for every key in the v1 schema
- [ ] The seam-2 fake-cycle test also runs through the drop-in module: the
      only caller-side difference from an uninstrumented main file is the
      import line (plus optional judgment bags)
- [ ] Session facts in the written records come from the drop-in's derivation
      (variant from `KASTELLAN_VARIANT`)
- [ ] Recorder/audit toggles from config reach the drop-in (off-modes write
      nothing, no caller change)
- [ ] `tsc --strict` stays clean through the drop-in's surface

## Comments

Completed by Sandcastle.
