# Spec: Sandcastle tab

Status: ready-for-human

## Problem Statement

While the Sandcastle AFK loop runs, the issue board shows where tickets stand
but not what the loop is doing *right now*. Which agents are running, on which
ticket, with which model, whether the implementer got escalated, whether an
agent is still alive or wedged — none of it is visible anywhere useful. The
only sources today are the orchestrator's terminal stdout (lost when the
terminal scrolls or closes), raw append-only log files that never record the
model, and the process list — which exposes live OAuth and GitHub tokens in
clear-text argv and must not be touched. Watching a run means grepping logs
and guessing.

## Solution

A second tab in the board webapp: "Sandcastle", strictly read-only. The
orchestrator records what it already knows — each agent's role, model, ticket,
branch, cycle, start/end, outcome, escalation — into a structured status file
as it runs, with a per-event heartbeat so liveness is visible. The board
server serves that file through a second JSON endpoint; the tab polls it like
the board polls its own, and shows the current session's agents: the running
ones and the finished ones, each with elapsed time and a last-activity age.
Rows link to the ticket being worked. No controls — observing only; every
intervention still happens in the terminal.

## User Stories

1. As an AFK-loop operator, I want a Sandcastle tab in the board webapp, so
   that watching the loop and watching the tickets happen in one place.
2. As an AFK-loop operator, I want to see every agent running right now, so
   that I know what the loop is chewing on without reading terminal output.
3. As an AFK-loop operator, I want each agent row to show the ticket it works
   on, so that I can tell which piece of the plan is in motion.
4. As an AFK-loop operator, I want each row to show the model actually in use,
   so that I can see the tiering (fable plans, sonnet implements, opus on
   escalation) playing out.
5. As an AFK-loop operator, I want each row to show the agent's role/phase
   (planner, implementer, reviewer, merger), so that I can place it in the
   loop's pipeline at a glance.
6. As an AFK-loop operator, I want each row to show a status — queued,
   running, finished, failed — so that outcomes are readable without parsing
   logs.
7. As an AFK-loop operator, I want an escalated implementer visibly marked as
   the escalation of the same work, so that "sonnet produced nothing, opus took
   over" reads as one story, not two unrelated rows.
8. As an AFK-loop operator, I want each row to show its start time and elapsed
   time, so that I can spot a run taking far longer than its siblings.
9. As an AFK-loop operator, I want each row to show a last-activity age fed by
   a real heartbeat, so that "updated 3s ago" means alive and a growing age
   means wedged — without the tab guessing "dead" for me.
10. As an AFK-loop operator, I want finished and failed runs of the current
    session to stay on the tab, so that an agent that crashed or completed
    doesn't just vanish.
11. As an AFK-loop operator, I want the tab to refresh itself every few
    seconds, so that the picture stays current while I watch.
12. As an AFK-loop operator, I want to see the orchestrator's cycle number and
    when the session started, so that I know how deep into its iterations the
    loop is.
13. As the maintainer, I want a row to link to the ticket it is working, so
    that reading the ticket is one click, not a path copy-paste.
14. As the maintainer, I want the tab to be strictly read-only with no
    start/stop/kill affordance, so that the browser can never mutate a run.
15. As the maintainer, I want the tab to say clearly when no Sandcastle
    session has ever recorded status, so that an empty view reads as "nothing
    recorded" rather than looking broken.
16. As the maintainer, I want the tab to show the most recent session when the
    loop isn't running, so that I can review how the last run went after the
    fact.
17. As the maintainer, I want status recording to never read or display
    process argv or environment contents, so that the tokens visible in `ps`
    can never leak into a browser.
18. As the maintainer, I want status recording to be best-effort and never
    crash or block the agents' actual work, so that observability can't take
    down the run it observes.
19. As the maintainer, I want the board tab to remain the default view, so
    that the primary tracker use is unchanged.
20. As a future user of other repos, I want the status file location tied to
    the same root parameterization the board already has, so that the tool
    stays portable in principle.

## Implementation Decisions

- The orchestrator entrypoint records status; nothing scrapes logs, worktrees,
  or the process list. Runs predating this feature are invisible, accepted.
- One structured status file per orchestrator invocation, in the Sandcastle
  working directory (gitignored, like its logs). Starting a new session
  replaces the previous file — that *is* the "current or most recent session"
  boundary; no multi-session history is kept.
- The file records: session start time and cycle number, and per agent — name,
  role, model (the actual model string passed to the agent, never inferred
  from a role mapping), ticket id (the repo-relative path, recorded directly
  from the plan rather than derived from the branch name, which is ambiguous
  to reverse), branch, start time, end time, outcome (finished/failed),
  escalation linkage, and a last-activity timestamp.
- The last-activity timestamp is updated from the sandcastle library's
  per-agent stream-event hook — a true heartbeat. Writes may be throttled, but
  the timestamp must move while the agent produces events.
- Status writing is factored into a small recorder module that the entrypoint
  feeds with lifecycle and stream events; the entrypoint stays a thin wiring
  layer. Recorder failures are swallowed (logged at most): recording must
  never fail the run.
- File writes are atomic (write-then-rename), so the server never serves a
  torn read.
- The board server gains one new GET endpoint returning the session's status
  as JSON — raw timestamps, no server-computed ages; the frontend computes
  elapsed and last-activity ages at render time. Missing status file returns a
  valid "no session recorded" payload, not an error. The server stays
  GET/HEAD-only.
- The page gains tab chrome — the first tabs in the app — with the board as
  default and Sandcastle second. The Sandcastle tab polls its endpoint on the
  same cadence and re-render-on-change pattern the board already uses.
- Rows link to their ticket using whatever ticket view the board has (the
  detail panel where present, the file path otherwise).
- Statuses shown: queued, running, finished, failed. An escalated run is a
  new agent entry linked to the one it replaces.

## Testing Decisions

- Good tests assert external behavior at the highest seam and never test
  parser internals, module structure, or the DOM.
- One end-to-end seam spanning both halves of the contract: a test drives the
  recorder module with synthetic lifecycle/stream events (no real agents, no
  real orchestrator loop), starts the real board server pointed at the
  resulting state, curls the Sandcastle endpoint, and asserts on the JSON.
  Writer and reader are exercised against each other, so format drift between
  them fails in CI rather than in a live run.
- Tests live in the existing bash harness (`tests/run` conventions: `test_*`
  functions, fresh scratch dir per test, server on an ephemeral port, torn
  down with the test) — same style as the board's own endpoint tests.
- Behaviors to cover at that seam: an agent appearing on start; running →
  finished with outcome; a failed run; the escalation chain (failed fast
  attempt linked to its escalated successor, correct models on each);
  heartbeat moving the last-activity timestamp; a new session replacing the
  old file; the no-status-file empty payload; ticket id passed through
  verbatim; the endpoint remaining read-only.
- The orchestrator entrypoint itself gets no automated test; it stays thin
  enough that the recorder seam covers the logic.

## Out of Scope

- Any control affordance: starting, stopping, killing, or re-running agents.
- Log peeking, log tailing, or links into raw log files.
- Multi-session history or an audit log; only the current/most recent session
  is kept.
- Scraping existing Sandcastle logs, git worktrees, or the process list;
  backfilling runs that predate the status file.
- Reading process argv or environment anywhere in the feature (token
  exposure).
- SSE, websockets, or file watching; polling is the freshness mechanism.
- Changes to the sandcastle library itself; only the repo's own entrypoint
  wiring and the board.
- "Possibly dead" detection heuristics; the tab shows ages, the human judges.
- Capturing orchestrator terminal output beyond what the recorder records.

## Further Notes

- Grilling decisions behind this spec: `.scratch/sandcastle-tab/decisions.md`
  (includes the exploration facts: where runtime state lives today, the
  token-exposure warning, branch-name ambiguity).
- This effort builds on the issue-board webapp and assumes its walking
  skeleton is merged. The issue-board effort (tickets 02–06) is in flight and
  touches the same page; tickets here should be sequenced after that batch
  completes, or expect merge friction on the frontend file.
- The issue-board spec's "one seam only" constraint applies to that effort;
  this effort adds its own single end-to-end seam as decided above.
- Published at `ready-for-human` per this repo's tracker conventions:
  `ready-for-agent` is reserved for `/to-sandcastle`.
