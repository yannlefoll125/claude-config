# Pipelines effort — destination & scope decisions

Recorded 2026-12-09 from the one-by-one walk that fixed the wayfinder destination.
The wayfinder map for this effort is `map.md` in this directory (created in the
charting step); these decisions seed its Destination, Notes, and Out-of-scope
sections.

1. **Destination** — the map is done when both halves are specced and broken
   into implementation tickets at `ready-for-human`, via user-invoked `/to-spec`
   then `/to-tickets` (one run per half). The wayfinder resolves every decision
   those commands need; it never produces the spec or tickets itself.
2. **Structure** — umbrella effort `.scratch/pipelines/` holds the wayfinder map
   and its decision tickets. Two sub-efforts, each with its own `spec.md` and
   `issues/`: the kastellan half (ticket-type parsing/normalization, `listReady`,
   CLI query, board chip) and the sandcastle half (pipelines table, per-type
   routing in `main.mts`, documentation pipeline).
3. **doc-upkeep migration** — out of scope. doc-upkeep keeps publishing
   `Type: task`; migrating it to `Type: documentation` is a future effort.
4. **Planner pre-filtering** — a decision ticket on the map (not decided now).
   Options to weigh there: status quo (planner filters in prose over all
   embedded tickets), full mechanical pre-filter (`listReady` selects what the
   plan prompt sees), and the middle shape (mechanical work list + full ticket
   set embedded as read-only context for dependency inference).
5. **Board type chip** — in scope for the kastellan sub-effort, flagged
   cuttable: render the ticket type on board cards once the tracker parses it.
6. **Vocabulary** — adopted: **Pipeline** = the per-`Type:` execution recipe the
   orchestrator runs for a ticket (prompt, legs, models, concurrency);
   **Documentation ticket** = a ticket with `Type: documentation`;
   **Documenter** stays reserved for the existing per-branch doc leg
   (`docs/agents/doc-maintenance.md`). Record in the agent docs during the
   effort, not in CONTEXT.md's distribution glossary.
7. **v1 documentation-ticket source** — hand-authored by the user only.
   `/to-tickets` and doc-upkeep are untouched; automated sources are future
   work.

## Charting decisions (same day, second walk)

8. **Routes, not variations** — a Pipeline is selected once, mechanically, by
   `Type:`; variation inside it is a *path*, decided at runtime (mechanically,
   like today's escalation and review gating, or by an agent in the future).
   New table keys only for genuinely different routes; path logic stays code in
   `main.mts`, never route data. Agent-arbitrated path selection is out of
   scope for this effort.
9. **Execution-time pipeline selection** — in scope: a per-run selector on
   `main.mts` (`--pipelines A,B,C`, comma-separated flat subset of the table's
   keys, all active each cycle; default all keys). No `runByDefault`. Staged or
   sequential grouping (meta orchestration) is out of scope; sequencing is
   composed from multiple invocations in the shell. Mechanics (flag vs env,
   unknown-key behavior, how the selection reaches the plan prompt) belong to
   the table-contract ticket.
10. **Type-normalization contract** — locked: missing `Type:` line parses to
    `null` and is never planned (preserves the pre-`Type:` rule);
    normalization mirrors status parsing (strip bold markers/whitespace,
    lowercase); no alias map in v1.
    *Amended 2026-12-13* by the planner pre-filtering ticket
    (`issues/03-planner-prefiltering.md`, items 8 to 12): what an untyped
    ticket counts as is configurable, default `task`.
11. **Charting shape** — four decision tickets: pipeline table + run selection
    contract (grilling); documentation pipeline shape (grilling, blocked by the
    table contract); planner pre-filtering (grilling); sandcastle API
    constraints (research, fired at charting). Everything else is fog or out of
    scope on the map.
