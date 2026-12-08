# 13: Board served from the package

Type: task
Status: done

Spec: `../spec.md` (Implementation Decisions: tracker interface, board-facing
half; config).

**What to build:** The board webapp (server and page — ticket lanes, live
loop status, audit records) becomes part of `@ylefoll/kastellan`, so any
consuming project gets the same cockpit. The server reads the shared config:
board port, tracker root, status/audit paths; tabs render only for enabled
sources (recorder/audit toggles). Today's lane/card/column data model — the
status/type/blocked-by parsing, counts, activity, spec/map reference — is
frozen as the v1 adapter contract, and the board test becomes its contract
test. Roles render per decision 17: canonical four keep their affordances,
unknown roles render generically.

**Blocked by:** 11 (config loader + env scheme).

- [ ] The package exposes a way to start the board (importable server and/or
      CLI entry) against any project directory honoring the shared config and
      `KASTELLAN_*` overrides
- [ ] The existing board fixture test carries over to the package's board and
      passes — it documents the frozen v1 data model
- [ ] Audit and loop-status tabs render only when their sources are enabled
      in config
- [ ] Unknown role strings in records render generically without error
- [ ] This repo can run its board from the package (final switchover of the
      npm script may land here or in ticket 16, but must work here)

## Comments

Completed by Sandcastle.
