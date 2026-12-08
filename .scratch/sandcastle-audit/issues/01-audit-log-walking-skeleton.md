# 01: Audit log walking skeleton: one record per agent run

**What to build:** During a Sandcastle session, a git-tracked append-only
JSONL audit log gains one line per agent run (planner, implementer,
implementer-escalated, reviewer, merger). A small audit writer module lives
alongside the status recorder and follows its rules: fed facts by the
entrypoint, never reads argv or environment, best-effort (a write failure
prints a stderr warning and never fails the run), line-atomic appends. Each
record carries: schema version, session id, session start, cycle number,
role, agent name, model string, ticket path (repo-relative; `null` for
planner and merger — cycle-level agents are never apportioned to tickets),
branch, base commit hash, startedAt/endedAt (ISO-8601 UTC), durationMs, and
outcome (finished/failed). New sessions append — never truncate or overwrite.

Spec: `.scratch/sandcastle-audit/spec.md`; decisions:
`.scratch/sandcastle-audit/decisions.md`.

**Blocked by:** None (can start immediately).

**Status:** done

- [ ] A real `npm run sandcastle` session appends one JSONL line per agent
      run to a git-tracked audit log in the Sandcastle working directory
      (logs and status stay gitignored).
- [ ] Records carry all identity fields above; planner and merger records
      have `ticket: null`.
- [ ] Seam test in the bash harness drives the audit writer with synthetic
      lifecycle events (no real agents, no real git — git facts passed as
      values) and asserts on the JSONL lines: complete record for a finished
      agent, failed outcome, `ticket: null` rule, append-only across two
      sessions, a write failure is swallowed.
- [ ] The entrypoint stays thin wiring; the status recorder and board are
      untouched.

## Comments

Completed by Sandcastle.
