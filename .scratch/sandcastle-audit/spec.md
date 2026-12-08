# Spec: Sandcastle audit log

Status: ready-for-human

## Problem Statement

A Sandcastle session leaves no durable record of what it cost or how well it
went. Token usage is discarded (the library returns per-run usage and session
pointers that the orchestrator ignores), the status file is overwritten by
every new session, the logs mix sessions and never record the model, and
nothing ties a run to the orchestration that produced it. When the operator
changes a model tier or tweaks a prompt, there is no way to answer "did that
make things better, cheaper, faster?" — the evidence evaporates as the loop
runs. The data exists at runtime; nobody writes it down.

## Solution

The orchestrator writes an append-only, git-committed JSONL audit log as it
runs: one record per agent run (planner, implementer, escalated implementer,
reviewer, merger), carrying identity (ticket, session, cycle, base commit),
the models and versions actually used, true token totals and an estimated
cost clearly flagged as estimated, start/end/duration, outcome and escalation
linkage, cheap quality proxies, and pointers back to primary sources (Claude
session ids, transcript paths, commit SHAs). The log records facts only;
analysis happens at audit time — an AI auditor with plain file tools can
aggregate per ticket, per effort, per model, or per orchestration variant,
and compare variants across history because every record names the base
commit that fully determined the orchestration content.

## User Stories

1. As an AFK-loop operator, I want every agent run recorded with its true
   token totals, so that I know what a session actually consumed.
2. As an AFK-loop operator, I want token counts broken down by type (input,
   output, cache read, cache write) and by model, so that cache behavior and
   model mix are visible, not just a single number.
3. As an AFK-loop operator, I want an estimated dollar cost per agent run,
   clearly flagged as an estimate, so that I get a glanceable cost figure
   without pretending subscription usage has an exact price.
4. As an AFK-loop operator, I want each record to name the base commit the
   session ran from, so that runs group by orchestration variant without me
   remembering what I changed when.
5. As an AFK-loop operator, I want an optional experiment label I set when
   launching a session, so that deliberate A/B runs read by name instead of
   by commit hash.
6. As an AFK-loop operator, I want escalations recorded as linked records
   (failed fast leg, escalated successor), so that I can count how often the
   fast model fails and what the escalation costs.
7. As an AFK-loop operator, I want each record to say whether the agent
   signaled completion or exhausted its iterations, so that silent
   non-completion is countable.
8. As an AFK-loop operator, I want the number of inner iterations each agent
   used, so that I can see how hard each run had to work.
9. As an AFK-loop operator, I want each agent run's start time, end time,
   and duration recorded, so that elapsed time per agent is a fact, not a
   log-scrape.
10. As an AFK-loop operator, I want ticket-level and effort-level execution
    time derivable from the records (both summed compute time and wall-clock
    span), so that I can see what a ticket or an effort really took.
11. As an AFK-loop operator, I want commit counts and SHAs per agent run, so
    that output volume and the exact produced work are both on record.
12. As an AFK-loop operator, I want reviewer activity (commit count, lines
    changed) recorded as a findings proxy, so that review impact is
    countable without changing the review prompt.
13. As an AFK-loop operator, I want the audit log committed to the repo, so
    that history survives checkouts and rides along with the tickets it
    describes.
14. As an AI auditor, I want the log as append-only JSONL with one record
    per line, so that I can aggregate it with plain file tools and no
    schema ceremony.
15. As an AI auditor, I want each record to carry pointers to primary
    sources (Claude session ids, transcript paths, commit SHAs, ticket
    path), so that I can re-derive or deepen any metric from the originals.
16. As an AI auditor, I want a schema version field in every record, so that
    the format can grow without making old lines unreadable.
17. As an AI auditor, I want the Claude Code CLI version in every record, so
    that a behavior shift from a CLI update is distinguishable from an
    orchestration effect.
18. As an AI auditor, I want the cost figure's basis named in the record, so
    that "estimated" is machine-readable, not a footnote.
19. As the maintainer, I want audit writing to be best-effort and never fail
    or block the run, so that observability cannot take down the work it
    observes.
20. As the maintainer, I want the audit writer to receive facts from the
    entrypoint rather than reading environment or process state itself, so
    that the tokens visible in `ps` and `.env` can never leak into a
    committed file.
21. As the maintainer, I want the orchestrator to commit the audit log at
    session end, so that the dirty-tree guard and the audit log coexist
    without manual cleanup.
22. As the maintainer, I want token totals summed from the stream's
    per-call result lines rather than the library's last-message usage
    field, so that the recorded numbers are actually totals.
23. As the maintainer, I want the existing status file and board tab
    untouched, so that live observability and durable audit stay separate
    concerns.

## Implementation Decisions

- **Grain**: one JSONL record per agent run — planner, implementer,
  escalated implementer, reviewer, merger. Nothing is recorded below agent
  granularity (no per-inner-iteration records; inner iterations contribute
  sums and pointers to their agent's record).
- **Record contents**: schema version; session id and session start; cycle
  number; role and agent name; model string actually passed; ticket path
  (repo-relative; `null` for planner and merger, which are cycle-level);
  branch; base commit hash; optional variant label; Claude Code CLI version
  (from the stream); start/end timestamps (ISO-8601 UTC) and duration in
  ms; outcome (finished/failed) and completion signal vs iterations
  exhausted; inner iterations used; escalation link to the record it
  replaces; token usage summed by type and by model; estimated cost with an
  explicit basis field marking it a Claude-Code-reported estimate; commit
  SHAs produced; reviewer lines changed where the role is reviewer; Claude
  session ids and transcript paths for every inner iteration.
- **Facts, not analysis**: the log stores per-agent facts only. Ticket and
  effort execution time (summed durations and wall-clock span), retry
  detection (same ticket across cycles), merge success, and any grading are
  derived at audit time by whoever reads the log. No aggregate records, no
  precomputed rollups.
- **No apportioning**: planner and merger records carry `ticket: null` and
  count toward session/effort totals only; their time and tokens are never
  split across tickets.
- **Token source**: the final stream-json `result` line of each inner
  Claude call, captured through the per-agent stream-event hook the
  entrypoint already uses; summed per agent run. The library's returned
  usage field (last assistant message only) is never used. The result line
  also supplies the cost figure, per-model usage, and the CLI version.
- **Storage**: a single append-only JSONL file, git-tracked inside the
  Sandcastle working directory (its logs and status stay gitignored). One
  global file, not per-session files: appends merge cleanly and one file is
  the cheapest thing for an auditor to read.
- **Commit discipline**: the orchestrator commits the audit log at session
  end. The pre-run dirty-tree guard gains one carve-out: if the only dirty
  path is the audit log (a crashed session's leftovers), commit it and
  proceed; any other dirt still refuses as today.
- **Writer module**: a small audit writer alongside the existing status
  recorder, fed by the entrypoint with lifecycle events, raw stream lines,
  and git-derived facts (base commit, commit SHAs, lines changed). Like the
  recorder it never reads argv or the environment; the variant label is
  read from the environment by the entrypoint and passed in as a value.
  Appends are line-atomic; failures are swallowed after a stderr warning —
  audit gaps are acceptable, failed runs are not.
- **Variant label**: an optional environment variable read at launch,
  recorded verbatim in every record of the session; absent means unlabeled.
  The base commit remains the authoritative fingerprint.
- **Quality proxies only**: escalation occurrence, completion signal,
  iterations used, commit counts, reviewer lines changed. Structured review
  findings and AI-graded quality are future extensions the schema version
  field and the primary-source pointers leave room for.
- **Status recorder untouched**: the live status file, its semantics, and
  the board's Sandcastle tab are unchanged.

## Testing Decisions

- Good tests assert external behavior at the highest seam and never test
  parser internals, module structure, or private helpers.
- **One synthetic seam**, mirroring the existing recorder tests: a test
  drives the audit writer with synthetic lifecycle events and fabricated
  raw stream lines (including stream-json `result` lines carrying usage,
  per-model usage, cost, and version), then asserts on the JSONL lines
  written. No real agents, no orchestrator loop, no real git: git-derived
  facts enter the seam as plain values.
- The orchestrator entrypoint stays a thin wiring layer with no automated
  test, as decided for the status recorder.
- Tests live in the existing bash harness (`tests/run` conventions: `test_*`
  functions, fresh scratch dir per test), same style as the status
  recorder's tests.
- Behaviors to cover at that seam: a complete record for a finished agent
  (identity, timestamps, duration, outcome); token summing across several
  result lines including per-model breakdown; the cost field present and
  flagged with its basis; the escalation pair linked with the fast leg
  failed; completion-signal vs iterations-exhausted recorded; `ticket:
  null` on planner/merger records; variant label present when given,
  absent otherwise; transcript/session pointers collected per inner
  iteration; append-only across two sessions (no truncation, no
  overwrite); malformed or missing result lines degrade the record, never
  throw; a write failure is swallowed.

## Out of Scope

- Any visualization or board tab for audit data; the log is for AI auditing
  with file tools.
- Analysis tooling, rollup scripts, or precomputed aggregates; analysis is
  the auditor's job at read time.
- Granularity below the agent run (per-inner-iteration or per-tool-call
  records).
- Changing any agent prompt, including structured review findings output.
- AI-graded quality scoring.
- A maintained price table; the recorded cost is Claude Code's own estimate.
- Apportioning planner/merger time or tokens across tickets.
- Budget enforcement (per-run spend caps) and OTEL/telemetry wiring.
- Backfilling runs that predate the audit log.
- Changes to the sandcastle library itself; only the repo's entrypoint
  wiring and its own modules.
- Recording anything from process argv or the environment beyond the
  explicitly passed variant label (token exposure).

## Further Notes

- Grilling decisions behind this spec: `.scratch/sandcastle-audit/decisions.md`
  (includes the exploration facts: what the library returns and discards,
  the last-message usage footgun, where transcripts land, the secrets
  caveat).
- The status recorder's "facts passed straight from the plan/config — never
  inferred" rule applies to the audit writer as well.
- Published at `ready-for-human` per this repo's tracker conventions:
  `ready-for-agent` is reserved for `/to-sandcastle`.
