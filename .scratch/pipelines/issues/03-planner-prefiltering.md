# Planner pre-filtering

Type: grilling
Status: resolved

## Question

Should the planner keep receiving all tickets and filtering them itself, or
should `main.mts` pre-filter mechanically via the kastellan tracker? Options:

1. **Status quo** — the plan prompt embeds every ticket (`find | cat`) and the
   planner filters by prose rules. Filtering can drift or hallucinate, but the
   planner sees out-of-scope tickets as context (e.g. a released ticket blocked
   by a still-`ready-for-human` one).
2. **Full mechanical** — `listReady(types)` selects what the plan prompt sees;
   the planner only infers dependencies. No scope hallucination, but blocked-by
   edges that cross into out-of-scope tickets become invisible.
3. **Middle shape** — mechanical work list + the full ticket set embedded as
   read-only context for dependency inference.

Resolve to: one of the three, or defer execution to a later effort (decide
yes/no/defer). Bias recorded at charting: defer if the answer is "yes but
risky".

## Answer

Resolved 2026-12-13 via a one-by-one grilling walk. Outcome: **yes, build it in
this effort**, as the middle shape with a mechanical guard.

1. **Driver**: middle shape. `listReady(types)` is the only source of
   plannable tickets (the **work list**); the planner no longer filters by
   prose and only infers dependencies and ordering. This settles the open
   point in the table-contract answer (item 7): `listReady` drives ticket
   choice.
2. **Guard**: `main.mts` checks every id in the planner's `<plan>` against the
   work list and **refuses the cycle** on any id outside it, naming the id.
3. **`kastellan tracker list`**: returns exactly the `listReady` set, with
   `type` on each entry, so scaffolded upstream prompts in consuming projects
   get the release gate without prompt edits. This changes the "all open"
   meaning shipped by the kastellan effort's tracker CLI ticket.
4. **Context set**: next to the work list the plan prompt embeds, read-only,
   every ticket that is not `done`, `resolved` or `wontfix` (any type, any
   effort), minus the work list itself. Closed tickets are no longer embedded.
5. **Empty work list**: `main.mts` ends the run cleanly without starting the
   planner. The prompt's all-blocked fallback stays, limited to work-list
   tickets: it can override inferred edges, never an explicit `Blocked by:` or
   the release gate.
6. **Execution**: built now, split by half. Kastellan half: `listReady`,
   `tracker list` returning it with `type`, and the open-ticket query used for
   context. Sandcastle half: work list, context embedding, guard, empty-list
   skip and the plan-prompt rewrite in `main.mts`.
7. **Plumbing**: `main.mts` computes the work list and the context set once
   per cycle through the kastellan library and passes both as promptArgs; the
   same work-list snapshot feeds the guard and the empty-list skip. The plan
   prompt's own `find | cat` shell expression goes away.

Consequence for the specs (inference, not separately grilled): work-list
entries carry `type`, so the `PIPELINES` promptArg from the table contract is
informational for the planner rather than a filter.

Found while grilling, no decision needed, goes straight into the kastellan
spec: the tracker CLI reads its root only from `KASTELLAN_TRACKER_ROOT`
and ignores `tracker.root` in `.sandcastle/kastellan.json`, unlike the board.

### Reopened 2026-12-13: the release gate moves to a label

Reopened the same day on one concern: kastellan must work out of the box and
stay independent of the claude-config skill suite. Facts behind it: stock
`/to-tickets` (mattpocock-skills 1.3.1) writes local tickets with
`**Status:** ready-for-agent` and no `Type:` line; this repo's manual gate
(publish at `ready-for-human`, `Type: task`, release via `/to-sandcastle`) is a
local convention that reaches no consuming project. Upstream Sandcastle's
GitHub flow gates on a separate `Sandcastle` label
(`gh issue list --label Sandcastle`; declining `--create-label` strips the
filter). Decisions, which supersede the status-based definition wherever items
1 to 7 above say `listReady`:

8. **Gate is the label, not the status**: a ticket is released when it carries
   the `Sandcastle` label, written as a `Labels: Sandcastle` line, independent
   of `Status:`.
9. **`listReady(types)` redefined**: open (not `done`, `resolved` or
   `wontfix`), carries the label, unblocked, normalized type in the selected
   set. It does not require `Status: ready-for-agent`; kastellan no longer
   depends on the triage vocabulary. This replaces the definition in the
   table-contract answer (item 7).
10. **Release command**: `kastellan tracker release <effort or ticket>` adds
    the label. That command is the manual gate; no skill is involved.
11. **Ungated mode**: a config key holds the label name, default `Sandcastle`;
    setting it to none drops the label filter, mirroring upstream's declined
    label. Key name provisional (`tracker.label`).
12. **Untyped tickets**: a config key says what a ticket without a `Type:` line
    counts as, default `task`, so stock tickets are plannable; this repo sets
    it to "never planned" to keep its pre-`Type:` rule. Key name provisional
    (`tracker.untyped`). This amends the locked type-normalization contract
    (decisions.md item 10): missing `Type:` is no longer unconditionally null.

Rejected: delivering the gate as a claude-config overlay (ties kastellan to the
skill suite); a new `Status:` value such as `released` (the label matches
upstream and leaves `Status:` to triage).

Left open, now on the map's Not yet specified: board treatment of released
tickets; this repo's migration to the label; which types `kastellan tracker
list` uses when called bare.

*Amended 2026-12-13* by the label-gate migration answer
(`06-label-gate-migration.md`, item 3): this repo does not opt out; untyped
tickets count as `task` here too.
