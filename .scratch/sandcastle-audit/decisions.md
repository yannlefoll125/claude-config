# Sandcastle audit log — grilling decisions

Recorded 2026-12-08 after a grilling + one-by-one walk. Goal: make Sandcastle
executions AI-auditable (tokens, estimated cost, quality proxies) so the impact
of model/orchestration changes is measurable.

## Decisions

1. **Grain** — one record per **agent run** (planner, implementer,
   implementer-escalated, reviewer, merger), each carrying: ticket path,
   sandcastle session id, cycle number, base commit hash, orchestration state
   (see 5), role, model.
2. **Storage** — **committed, append-only JSONL** in the repo (exact
   path/filename: spec decision).
3. **Cost** — record Claude Code's own `total_cost_usd` from the stream-json
   `result` line, flagged `cost_basis: "claude-code-reported-estimate"`
   (subscription ⇒ always an estimate). Raw token counts (input / output /
   cache-read / cache-write, per model) are the ground truth alongside it.
4. **Token source** — parse the final `result` line of every inner
   `claude --print` call via the `onAgentStreamEvent` hook `main.mts` already
   uses; sum per agent run. Do **not** use the library's returned `usage`
   field (last-assistant-message only — known footgun). Keep `sessionId` +
   transcript path pointers in each record so an auditor can re-derive totals
   from the JSONL transcripts.
5. **Orchestration fingerprint** — **base commit hash only**. Sandcastle
   refuses a dirty tree, so the base commit fully determines `.sandcastle/`
   contents and the library version (lockfile). No separate tree hash / md5.
6. **Environment** — additionally record `claude_code_version` (from the
   result stream): host-installed, not git-recoverable, changes behavior
   silently.
7. **Variant label** — optional human-named experiment label per session, set
   at launch (env var or CLI arg, e.g. `SANDCASTLE_VARIANT=opus-reviewer`),
   recorded verbatim in every record of the session. Fingerprint stays
   authoritative; the label is for readable analysis.
8. **Durations** (added at spec time) — each agent record carries
   startedAt/endedAt (ISO-8601 UTC) + durationMs. Nothing below agent
   granularity. Ticket and effort execution time (summed compute time *and*
   wall-clock span) are derived at audit time from the records — no
   precomputed aggregates; the log records facts, analysis is at audit time.
9. **Merger/planner attribution** — `ticket: null` on planner and merger
   records (cycle-level agents); they count toward session/effort totals
   only, never apportioned across tickets.
10. **Quality metrics v1** — harvestable **proxies only**, no prompt changes:
   escalation occurred, completion signal vs iterations exhausted, inner
   iterations used, commit count, reviewer commit count + lines changed
   (findings proxy), ticket retried next cycle, merge success. Schema stays
   extensible so structured findings or an AI-grader score can be added later;
   pointers (session ids, transcript paths, commit SHAs, ticket paths) make
   records re-auditable from primary sources.

## Load-bearing facts (from repo exploration, 2026-12-08)

- Sandcastle = `@ai-hero/sandcastle` v0.19.0 driven by `.sandcastle/main.mts`
  (`npm run sandcastle`); models/prompts/limits hardcoded there, all
  git-tracked under `.sandcastle/`.
- No history survives today: `.sandcastle/status.json` (gitignored) is
  overwritten per session; logs mix sessions; `main.mts` discards the
  library's per-run results (`iterations[].sessionId/sessionFilePath/usage`).
- Stream-json `result` lines carry `total_cost_usd`, `usage`, `modelUsage`,
  `num_turns`, `duration_ms`, `version`; the library's parser drops them, but
  `onAgentStreamEvent` sees every raw stdout line.
- Session transcripts land at
  `~/.claude/projects/-workspaces-claude-config/<sessionId>.jsonl`; summing
  their per-request usage needs de-dup by `requestId`.
- Escalation is visible in `recorder.mts` data (`escalatesFrom`, `failed`);
  review findings have no countable form (reviewer fixes directly and
  commits).
- Secrets caveat: `.sandcastle/.env` (OAuth/GH tokens) must never enter
  records; bwrap argv already leaks tokens per
  `.scratch/sandcastle-tab/decisions.md`.

## Settled at spec time (see spec.md)

- One global git-tracked JSONL file in the Sandcastle working directory;
  orchestrator commits it at session end; dirty-tree guard gets an
  audit-log-only carve-out.
- Writer: a small audit module alongside the status recorder, fed facts by
  the entrypoint (never reads env/argv itself).
- Testing seam confirmed by user: one synthetic seam (synthetic lifecycle
  events + fabricated result lines → assert JSONL), bash harness style;
  main.mts stays untested wiring.
