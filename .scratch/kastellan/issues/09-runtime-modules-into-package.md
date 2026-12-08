# 09: Recorder, audit, and audit-git move into the package

Type: task
Status: done

Spec: `../spec.md`.

**What to build:** The loop records exactly as it does today, but the
recorder (live status), audit (durable JSONL), and audit-git (guard/commit
helpers) modules are exports of `@ylefoll/kastellan`, and this repo's
orchestration imports them from the package instead of from local files. The
existing audit-writer tests (synthetic lifecycle events → JSONL assertions)
run against the package export. No behavior change — this is the module move
that the wrapper (ticket 10) builds on.

**Blocked by:** 08 (workspace + package skeleton).

- [ ] Recorder, audit, and audit-git are package exports with the same
      observable behavior as today
- [ ] This repo's orchestration imports them from the package; the superseded
      local copies are gone
- [ ] The audit-writer tests in the bash suite exercise the package export
      and are green
- [ ] A full `npm run sandcastle` smoke (or the suite's existing sandcastle
      test) shows status and audit files written as before

## Comments

Completed by Sandcastle.
