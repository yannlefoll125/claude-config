# Sandcastle tab — decisions

Grilling + one-by-one walk, 2026-12-08. Feature: a read-only "Sandcastle" tab in
the issue-board webapp showing which agents are running, on which ticket, with
which model. Spec and tickets still pending (`/to-spec`, `/to-tickets`).

## Decisions

1. **Freshness: auto-poll.** The tab refreshes its data every few seconds while
   open, matching the board's existing 3s `fetch` polling. No SSE/websockets.
2. **Scope: current + session.** Show running agents plus the finished runs of
   the current/most recent Sandcastle session (one orchestrator invocation).
   Not a full-history audit log.
3. **Fields per agent:** identity, ticket, model, role/phase
   (plan/implement/review/merge), start time + elapsed, status
   (queued/running/finished/failed), escalation state ("escalated to opus 5.5").
   No log peek / last-log-line in v1.
4. **Readonly = no mutation, links allowed.** No start/stop/kill controls; rows
   may link to the ticket being worked.
5. **Staleness: show age, no verdict.** Each row shows last-activity age
   ("updated Ns ago"); no "possibly dead" threshold heuristics.
6. **Data source: `main.mts` writes `.sandcastle/status.json`.** The
   orchestrator records what it already knows (agent, role, model, ticket,
   branch, cycle, escalation, start/end, outcome); the board serves it via a
   new endpoint (e.g. `/api/sandcastle`). No scraping of existing logs,
   worktrees, or the process list; runs predating the change won't show.
7. **Heartbeat: per-event.** `onAgentStreamEvent` (sandcastle `LoggingOption`
   hook) updates the agent's last-activity timestamp in `status.json`, so the
   age column genuinely signals liveness.
8. **Placement: new effort** (this directory), own spec via `/to-spec`. The
   in-flight issue-board batch (tickets 01–06, released) stays untouched; the
   issue-board spec's "one seam only" constraint is superseded here by this
   effort's second seam, and `main.mts` is outside that spec's scope anyway.

## Facts from exploration (constraints on the spec)

- The board webapp (branch `sandcastle/issue-board-01`, merging to master) is a
  no-build `tsx` + `node:http` server, one vanilla HTML page, GET/HEAD only,
  tracker root as parameter, localhost single-user. No tabs exist yet —
  Sandcastle would be the first, so tab chrome is new work.
- Sandcastle keeps no structured state today. Logs in `.sandcastle/logs/`
  (gitignored) carry role/branch/start/iteration/outcome but **never the
  model**; the orchestrator cycle number and the escalation decision aren't
  recorded anywhere (only the existence of an `-implementer-escalated` log
  hints at escalation). Hence decision 6.
- Models are hardcoded constants in `.sandcastle/main.mts`:
  PLAN_MODEL=claude-fable-5, FAST_MODEL=claude-sonnet-5-5,
  ESCALATION_MODEL=claude-opus-5-5.
- **Security:** the bwrap agent processes expose `CLAUDE_CODE_OAUTH_TOKEN` and
  `GH_TOKEN` in clear text in `ps` argv. Nothing in this feature may read or
  echo process argv — another reason the status file, not the process list, is
  the source of truth.
- Ticket ids are repo-relative paths (`.scratch/<effort>/issues/NN-<slug>.md`);
  branch naming `sandcastle/<effort>-NN` is deterministic but ambiguous to
  reverse by string-splitting (effort slugs contain hyphens) — status.json
  should record the ticket path directly, not derive it from the branch.
