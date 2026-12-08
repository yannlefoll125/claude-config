# Prototype: API-preserving instrumentation wrapper

Type: prototype
Status: resolved

## Question

Can `instrument(sandcastle, config)` — returning same-shaped `run` and
`createSandbox` — express everything the hand-woven instrumentation in
`.sandcastle/main.mts` does today, leaving only judgment metadata to the
caller? Today's weave, which the wrapper must cover or consciously drop:

- `tracked()` lifecycle around every run: recorder queue/start/finish/fail +
  audit start/finish/fail.
- `beat()` logging: per-agent log file, heartbeat on stream events, raw lines
  into the audit record.
- Escalation bookkeeping: fast leg marked failed, `escalatesFrom` /
  `escalatesFromAudit` links to the escalated run.
- Per-run assessed facts: `linesChanged` from git, outcome overrides (fast leg
  that produced nothing).

Build a throwaway wrapper and port main.mts onto it: what survives the import
swap alone, what needs an options bag per call (role, ticket, branch), and
what genuinely needs the instrumentation skill. HITL — react to the prototype
with the user before resolving. Resolution feeds ticket 06.

## Comments

Prototype built 2026-12-08 at `.sandcastle/prototype-instrument/` (throwaway,
self-contained): `instrument.mts` wrapper, `main.ported.mts` (410 → 187 lines),
mock-driven `demo.mts` (all invariants PASS), strict typecheck clean including
the `Output.object` overload. Findings and the mechanical/judgment/skill seam
table: `.sandcastle/prototype-instrument/FINDINGS.md`. Awaiting user reaction
(HITL) before resolving; findings 5–7 there carry open sub-decisions into
ticket 06.

## Answer

Resolved 2026-12-08 after user reaction to the prototype (branch
`prototype/instrument-wrapper`, working copy `.sandcastle/prototype-instrument/`,
findings in its `FINDINGS.md`):

- **Accepted.** The spec builds on the prototype's shape:
  `instrument(sandcastle, config)` returning same-shaped `run`/`createSandbox`,
  an optional per-run `kastellan` judgment bag (role, model, ticket, branch,
  escalatesFrom, assess), and a `kastellan` tag on results for escalation
  links. Strict typecheck clean (structured-output overload preserved);
  mock-driven full-cycle demo reproduces today's recorder/audit output;
  template shrinks 410 → 187 lines.
- **Roles widen to any string**: recorder/audit/board accept arbitrary roles;
  the canonical four keep their special board affordances, unknown roles
  render generically.
- **Bagless calls are instrumented**, role defaulting to the run's `name`
  (fallback "agent") — the import swap alone yields honest full coverage; the
  skill upgrades metadata quality (tickets, escalation links) only.
- **Completion-story quirk fixed in kastellan**: an `assess` override to
  outcome "failed" suppresses the completion/innerIterations fields instead of
  reporting a finished-looking story (today's behavior is documented, not kept).
