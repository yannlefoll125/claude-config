# 01: Walking skeleton — record and show agents

**What to build:** While the Sandcastle loop runs, opening the board webapp and
switching to a new "Sandcastle" tab shows the current session's agents, each
with its role (planner/implementer/reviewer/merger) and status
(queued/running/finished/failed), updating every few seconds. When no session
has ever recorded status, the tab says so instead of erroring.

Behind that: a small recorder module records session start and each agent's
lifecycle (started, finished, failed) to a structured per-session status file
in the Sandcastle working directory (gitignored); a new orchestrator
invocation replaces the file. The orchestrator entrypoint feeds the recorder
as thin wiring; recorder failures are swallowed and never fail the run; file
writes are atomic (write-then-rename). The board server gains one new GET
endpoint serving the status as JSON with raw timestamps (a missing file yields
a valid "no session recorded" payload). The page gains tab chrome — the app's
first tabs — with the board as the default tab and Sandcastle second, polling
its endpoint on the board's existing cadence and re-rendering on change.

The end-to-end test seam stands up with this ticket: a test drives the
recorder with synthetic lifecycle events (no real agents), starts the real
server on the resulting state, curls the Sandcastle endpoint, and asserts on
the JSON — in the existing bash harness, same style as the board's own tests.

See `.scratch/sandcastle-tab/spec.md` and `decisions.md`. Never read process
argv or environment anywhere in this feature (live tokens are visible in
`ps`); the status file is the only source.

**Blocked by:** None within this effort — but sequence after the in-flight
issue-board tickets land, since this touches the same server and page.

**Status:** done

- [ ] Recorder records session start and agent lifecycle to the status file; a new session replaces the old file; writes are atomic
- [ ] Orchestrator entrypoint feeds the recorder; a recorder failure cannot fail or block the run
- [ ] New GET endpoint serves the session JSON; missing file yields a valid empty payload; server remains GET/HEAD-only
- [ ] Tab chrome with board as default; Sandcastle tab lists agents with role and status, polling and re-rendering on change
- [ ] "No session recorded" state renders clearly
- [ ] End-to-end seam test: synthetic events → recorder → real server → JSON assertions, covering agent-appears, running → finished, failed, session replacement, and the empty payload

## Comments

Completed by Sandcastle.
