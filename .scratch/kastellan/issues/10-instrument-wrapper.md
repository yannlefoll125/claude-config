# 10: The `instrument()` wrapper with judgment bags (seam-2 test)

Type: task
Status: done

Spec: `../spec.md` (Implementation Decisions: instrumentation wrapper).
Reference implementation: branch `prototype/instrument-wrapper` (throwaway —
reimplement in the package guided by it and by its `FINDINGS.md`; the working
copy is gitignored, so read the branch).

**What to build:** The package exports `instrument(sandcastle, config)`
returning same-shaped `run`/`createSandbox`. Everything mechanical lives in
the wrapper: lifecycle on recorder and audit streams, per-run log file and
heartbeat, token/cost/pointer capture from raw stream lines,
completion/commits/iterations in the audit record, git-derived reviewer
lines-changed (injectable). Judgment rides an optional per-run `kastellan`
bag (role, model, ticket, branch, escalatesFrom, assess) with sandbox-level
defaults; results carry a `kastellan` tag; `markFailed(tag)` and `setCycle()`
are exported. Roles are any string (canonical four keep board affordances);
bagless calls instrument with role defaulting to the run's name, then
"agent"; an assess override to "failed" suppresses the completion story
(the quirk fix, decision 19). Upstream's three `run()` overloads are mirrored
by hand; `Sandbox` is delegated member-by-member.

**Blocked by:** 09 (recorder/audit/audit-git as package exports).

- [ ] A scripted fake sandcastle driven through `instrument()` runs a full
      plan→execute→escalate→review→merge cycle; assertions read only the
      recorder status file and audit JSONL: lifecycle states, heartbeats,
      token/cost capture, transcript pointers, escalation links on both
      streams, assess override with suppressed completion/inner-iterations,
      derived reviewer lines-changed, cycle/variant stamping
- [ ] Bagless runs are instrumented with the documented role default
- [ ] Null-object off-modes (recorder off / audit off) change no caller code
      and write nothing
- [ ] `tsc --strict` over a representative main file ported onto the wrapper
      is clean, including the structured-output (`Output.object`) overload
      typing and preserved `resume`/`fork` closures
- [ ] Stream-callback degradation is honored: a caller choosing stdout
      logging loses heartbeat/token capture without error

## Comments

Completed by Sandcastle.
