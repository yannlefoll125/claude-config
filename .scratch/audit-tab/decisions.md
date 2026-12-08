# Grilling decisions: Audit Records tab

Date: 2026-12-08. Decisions from grilling + one-by-one walk for a board tab
visualizing the Sandcastle audit log. Follow-up to the sandcastle-audit
effort, whose spec left visualization explicitly out of scope.

## Exploration facts

- Board webapp: `board/index.html` (vanilla JS, single file) + `board/server.mts`
  (read-only, GET/HEAD only). Two tabs today: Board (`/api/board`) and
  Sandcastle (`/api/sandcastle`), each polled on a 3s text-compare tick.
- Audit log: `.sandcastle/audit.jsonl`, append-only JSONL, one record per
  agent run, written by `.sandcastle/audit.mts` (schema v1). Fields:
  schemaVersion, sessionId, sessionStart, cycle, role, agent, model,
  ticket (null for planner/merger), branch, baseCommit, startedAt, endedAt,
  durationMs, outcome (finished/failed), tokens {input, output, cacheRead,
  cacheWrite}, tokensByModel, estimatedCost {usd, basis},
  claudeCodeVersion, iterations [{sessionId, transcriptPath}].
- Tickets 03 (escalation link, completion signal, commit SHAs, reviewer
  lines) and 04 (variant label, commit discipline) of sandcastle-audit are
  not merged yet: those fields may be absent from early records, and the
  tab must tolerate missing optional fields regardless (schema versioning).
- No `audit.jsonl` exists on disk yet.

## Decisions

1. **Tab name**: "Audit Records" (third tab beside Board and Sandcastle).
2. **Grain & grouping**: one card per JSONL record (agent run), grouped by
   session. Session header: start time, base commit, cycle count, variant
   label when present. Newest session first and expanded; older sessions
   collapsed by default (same collapse pattern the lanes use). Cards
   chronological within a session.
3. **Card title**: role, ticket (omitted when null — planner/merger),
   model, outcome (finished/failed), duration, estimated cost, tokens.
   Failed and escalated runs visually marked, matching the live Sandcastle
   tab's styling.
4. **Token figure in title**: input/output only, compact ("12.3k in /
   4.1k out"). A single sum would be dominated by near-free cache reads
   and mislead next to the cost figure.
5. **Aggregates**: exactly one computed line — per-session totals in the
   session header (summed cost, summed in/out tokens, wall-clock span).
   No per-ticket, per-model, or cross-session rollups; deeper analysis
   stays an AI-auditor job per the audit spec's intent.
6. **Serving & refresh**: third GET endpoint `/api/audit` on the existing
   read-only server; reads `.sandcastle/audit.jsonl`, parses line-by-line,
   silently skips malformed lines, returns `{records: [...]}` with
   no-store. Tab polls on the same 3s text-compare tick. Missing file →
   empty list, tab shows an empty-state message like the Sandcastle tab's.
7. **Expanded card**: key/value layout for the known remaining fields
   (timestamps, branch, base commit, 4-way token breakdown, per-model
   tokens, cost basis, CLI version, iteration pointers; later escalation
   link, commit SHAs, variant label) plus the raw JSON record in a `<pre>`
   underneath, so unknown/future schema fields stay visible without UI
   changes.

## Next step

Spec and tickets via `/to-spec` and `/to-tickets` (user-invoked), per the
main-flow handback rule.
