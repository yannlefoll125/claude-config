# Spec: Audit Records tab

Status: ready-for-human

## Problem Statement

The Sandcastle audit log now records every agent run durably — tokens, cost,
duration, outcome, escalation, pointers — but reading it means opening a
JSONL file and parsing records by eye. The board webapp already answers
"where do tickets stand" (Board tab) and "what is the loop doing right now"
(Sandcastle tab), but "what did past sessions actually do and cost" has no
surface at all. The evidence is written down now; nobody can see it without
file tools.

## Solution

A third tab in the board webapp: "Audit Records", strictly read-only. The
board server gains one more JSON endpoint that parses the audit log
line-by-line and serves its records; the tab polls it like the other two.
Records render as expandable cards grouped by session: a session header
(start, base commit, cycles, variant label, session totals) over that
session's agent runs in chronological order, newest session first and
expanded, older sessions collapsed. Each card's title carries the glanceable
facts — role, ticket, model, outcome, duration, cost, in/out tokens — and
expanding it reveals every remaining field plus the raw record. No controls,
no analysis beyond per-session totals; deep aggregation stays an AI-auditor
job on the log itself.

## User Stories

1. As an AFK-loop operator, I want an "Audit Records" tab in the board
   webapp, so that reading past runs happens in the same place as watching
   tickets and the live loop.
2. As an AFK-loop operator, I want one card per audit record (one agent
   run), so that the tab shows exactly what the log recorded, nothing
   invented.
3. As an AFK-loop operator, I want each card's title to show the agent's
   role, so that I can place the run in the loop's pipeline at a glance.
4. As an AFK-loop operator, I want each card's title to show the ticket the
   run worked on, so that I can tell which piece of the plan it was.
5. As an AFK-loop operator, I want planner and merger cards to simply omit
   the ticket, so that cycle-level runs read naturally rather than showing
   a null.
6. As an AFK-loop operator, I want each card's title to show the model
   actually used, so that the tiering is visible run by run.
7. As an AFK-loop operator, I want each card's title to show the outcome
   (finished/failed), so that failures are scannable without expanding
   anything.
8. As an AFK-loop operator, I want failed runs visually marked, so that a
   bad session stands out in a column of cards.
9. As an AFK-loop operator, I want an escalated run marked and linked to
   the record it replaces, in the same visual language as the live
   Sandcastle tab, so that "fast model failed, big model took over" reads
   as one story.
10. As an AFK-loop operator, I want each card's title to show the run's
    duration, so that elapsed time per agent is glanceable.
11. As an AFK-loop operator, I want each card's title to show the estimated
    cost, so that I get a dollar figure per run without opening the record.
12. As an AFK-loop operator, I want each card's title to show input and
    output tokens compactly (e.g. "12.3k in / 4.1k out"), so that real work
    is visible without cache reads drowning the number.
13. As an AFK-loop operator, I want cards grouped by session under a
    session header, so that the log reads as sessions rather than a flat
    stream of runs.
14. As an AFK-loop operator, I want the session header to show when the
    session started, its base commit, its variant label when present, and
    how many cycles it ran, so that I know which orchestration variant I am
    looking at.
15. As an AFK-loop operator, I want the session header to show session
    totals — summed cost, summed in/out tokens, wall-clock span — so that
    "what did that session cost" is one glance, not mental arithmetic.
16. As an AFK-loop operator, I want the newest session first and expanded
    and older sessions collapsed by default, so that the most recent run is
    immediately readable and history stays out of the way.
17. As an AFK-loop operator, I want to expand and collapse sessions myself,
    with my toggles surviving the polling refresh, so that the tab doesn't
    fight me while I read.
18. As an AFK-loop operator, I want to expand a card to see every remaining
    field — timestamps, branch, base commit, the four-way token breakdown,
    per-model tokens, cost basis, completion signal vs iterations
    exhausted, inner iterations, commit SHAs, reviewer lines changed, CLI
    version, and per-iteration session ids and transcript paths — so that
    the full record is readable without file tools.
19. As an AFK-loop operator, I want the expanded card to also show the raw
    JSON record, so that fields from newer schema versions are visible
    before the tab learns to render them.
20. As an AFK-loop operator, I want the tab to refresh itself on the same
    cadence as the other tabs, so that a session currently running appends
    its finished runs while I watch.
21. As an AFK-loop operator, I want an empty-state message when no audit
    log exists yet, so that a fresh checkout explains itself instead of
    showing a blank page.
22. As an AFK-loop operator, I want a card's ticket to link to the ticket's
    card panel like the live tab's rows do, so that I can jump from a run
    to the work it produced.
23. As an AI auditor, I want the endpoint to serve records verbatim as
    parsed from the log, so that the tab and I read the same facts.
24. As the maintainer, I want the new endpoint on the existing read-only
    board server with no mutating routes, so that the server's safety story
    is unchanged.
25. As the maintainer, I want the server to skip malformed log lines
    silently, so that one corrupt append cannot blank the whole tab.
26. As the maintainer, I want a missing audit log served as an empty record
    list, so that the endpoint never errors on a fresh checkout.
27. As the maintainer, I want the audit log path overridable by environment
    variable like the status file already is, so that tests can point the
    real server at a scratch log.
28. As the maintainer, I want the existing Board and Sandcastle tabs
    untouched, so that live observability and durable audit stay separate
    concerns.

## Implementation Decisions

- **Tab name**: "Audit Records", third tab beside "Board" and "Sandcastle".
- **Read path**: one new GET endpoint on the existing read-only board
  server. It reads the audit log (the orchestrator's append-only JSONL),
  parses line-by-line, silently skips lines that fail to parse, and returns
  `{records: [...]}` with no-store caching, mirroring the two existing
  endpoints. A missing file yields `{records: []}`. The log path defaults
  to the audit writer's location and is overridable via environment
  variable, same pattern as the Sandcastle status file.
- **Records verbatim**: the endpoint performs no aggregation, filtering, or
  reshaping; every computed figure lives client-side.
- **Grain**: one card per record (one agent run). Cards are grouped by
  `sessionId` into sessions, newest session first (by `sessionStart`),
  records chronological within a session.
- **Session header**: session start, base commit (short), variant label
  when present, cycle count, and the only computed figures on the tab —
  summed estimated cost, summed input/output tokens, and wall-clock span
  (first `startedAt` to last `endedAt`). No per-ticket, per-model, or
  cross-session rollups.
- **Collapse behavior**: newest session expanded, older sessions collapsed
  by default; user toggles persist across polls, following the Board tab's
  existing lane-collapse pattern.
- **Card title**: role, ticket filename (omitted when `ticket` is null —
  planner/merger), model, outcome, duration, estimated cost, and tokens as
  "in / out" with compact k/M formatting. Failed runs and escalated runs
  are visually marked, reusing the live Sandcastle tab's styling language;
  an escalated card names the record it replaces via `escalatesFrom`.
- **Card expansion**: clicking a card toggles an inline detail area with a
  key/value layout of the remaining known fields (timestamps, branch, base
  commit, four-way token breakdown, per-model tokens, cost with basis,
  completion, inner iterations, commits, lines changed, CLI version,
  iteration pointers), followed by the raw JSON record in a preformatted
  block so unknown or future schema fields stay visible without UI changes.
- **Ticket links**: a card's ticket opens the existing card side panel, as
  the live tab's rows already do.
- **Polling**: same 3-second text-compare tick as the other two endpoints;
  unchanged payload means no re-render.
- **Tabs untouched**: the Board and Sandcastle tabs, their endpoints, the
  status recorder, and the audit writer are all unchanged; this feature
  only reads what the writer produces.
- **Schema tolerance**: every optional field renders only when present; a
  record with a different schema version still renders its known fields
  plus raw JSON.

## Testing Decisions

- Good tests assert external behavior at the highest seam and never test
  parser internals, module structure, or the DOM.
- **One end-to-end seam spanning both halves of the contract**, mirroring
  the Sandcastle tab's tests: a test drives the real audit writer with
  synthetic lifecycle events and fabricated stream lines to produce a real
  audit log (appending hand-written malformed lines where the test needs
  them), starts the real board server pointed at that file via the
  environment override, curls the new endpoint, and asserts on the JSON.
  Writer and reader are exercised against each other, so format drift
  between them fails in CI rather than in a live run.
- Tests live in the existing bash harness (`tests/run` conventions:
  `test_*` functions, fresh scratch dir per test, server on an ephemeral
  port, torn down with the test) — same style as the board's and
  Sandcastle endpoint's tests.
- Behaviors to cover at that seam: records served verbatim and in file
  order (identity, tokens, cost with basis, escalation link, variant,
  pointers all pass through); multiple sessions distinguishable by
  `sessionId`; a malformed line skipped while surrounding records survive;
  missing file yields an empty record list; the endpoint remains read-only
  (non-GET rejected).
- The tab's rendering (grouping, titles, collapse, expansion) gets no
  automated test, per the board's existing convention of not testing the
  DOM.

## Out of Scope

- Any control affordance; the tab observes, every intervention stays in
  the terminal.
- Aggregation beyond the per-session header totals: no per-ticket,
  per-model, per-effort, or cross-session rollups, no charts, no trends.
  Deeper analysis stays an AI-auditor job on the log itself.
- Any change to the audit writer, its schema, the status recorder, or the
  orchestrator entrypoint.
- Any change to the Board or Sandcastle tabs beyond adding the third tab
  button.
- Filtering, searching, or pagination of records; revisit when the log is
  large enough to hurt.
- Linking into transcript files or log files; transcript paths render as
  text, not links.
- Serving the audit log of anything but this repo's Sandcastle working
  directory.

## Further Notes

- Grilling decisions behind this spec: `.scratch/audit-tab/decisions.md`
  (includes the exploration facts: board structure, endpoints, polling
  pattern, and the audit schema). Since that grilling, audit tickets 03
  and 04 landed, so escalation linkage (`escalatesFrom`, `recordId`),
  completion signal, inner iterations, commits, lines changed, and the
  variant label are present schema-v1 fields, not future ones; this spec
  treats them as renderable now.
- The audit spec's visualization out-of-scope item is superseded by this
  spec; its "facts, not analysis" rule governs the log and the endpoint,
  while the session-total figures are computed client-side at read time.
- Published at `ready-for-human` per this repo's tracker conventions:
  `ready-for-agent` is reserved for `/to-sandcastle`.
