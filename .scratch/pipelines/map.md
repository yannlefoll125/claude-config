# Pipelines — wayfinder map

Label: wayfinder:map

## Destination

Both halves specced and broken into implementation tickets at `ready-for-human`:
the kastellan half (ticket-type parsing/normalization, `listReady`, CLI query,
board chip) and the sandcastle half (pipeline table, per-type routing in
`main.mts`, run selection, documentation pipeline). Specs and tickets are
produced only by the user invoking `/to-spec` then `/to-tickets`, one run per
sub-effort; this map is done when every decision those commands need is
resolved.

## Notes

- Umbrella effort: this directory holds the map and its decision tickets; the
  two sub-efforts will be created as `.scratch/pipelines/<sub-effort>/` with
  their own `spec.md` and `issues/` at spec time.
- Locked destination/scope decisions live in [decisions.md](decisions.md) —
  the index below gists them; that file holds the detail.
- Vocabulary (adopted): **Pipeline** = the per-`Type:` execution recipe the
  orchestrator runs for a ticket (prompt, legs, models, concurrency).
  **Documentation ticket** = a ticket with `Type: documentation`.
  **Documenter** stays reserved for the existing per-branch doc leg
  (`docs/agents/doc-maintenance.md`). **Path** = a runtime fork inside a
  pipeline (today's escalation and review gating are mechanical paths).
  Record these in the agent docs during the effort, not in CONTEXT.md's
  distribution glossary.
- Principle — routes, not variations: a pipeline is selected once,
  mechanically, by `Type:`. Variation within it is a path, decided at runtime;
  path logic is code in `main.mts`, never route data. New table keys only for
  genuinely different routes.
- Skills per ticket type: grilling tickets → Skill "mattpocock-skills:grilling"
  + "mattpocock-skills:domain-modeling"; research → "mattpocock-skills:research".
- Board type chip: in scope for the kastellan sub-effort, flagged cuttable —
  no open decision, goes straight into that spec. (Found 2026-12-13: cards
  already carry `type` and the page renders a type badge; what remains is
  applying the type normalization.)
- Vocabulary (adopted 2026-12-13): **Kastellan Dashboard** (`dashboard`) = the
  web app `kastellan` serves, formerly "the board". **Board** = one view over
  the tickets inside the dashboard. **Tracker board** = the board whose
  columns are the tracker's `Status:` values. **Loop board** = a future board
  of derived loop states (out of scope here).
- Principle — kastellan stands on top of the stock local-markdown tracker
  (as the mattpocock skills write it) and needs no cooperation from any skill
  or from the claude-config suite: it reads tickets as they are and keeps its
  own gate (the `Sandcastle` label). Stated by the user 2026-12-13; test every
  kastellan-half decision against it.
- **Work list** = the `listReady(types)` result for one cycle: the only
  tickets the planner may plan (adopted in the planner pre-filtering ticket).
- Tracker CLI config-root bug (reads only `KASTELLAN_TRACKER_ROOT`, ignores
  `tracker.root` in `kastellan.json`): no open decision, goes straight into
  the kastellan spec.

## Decisions so far

- [Destination & scope walk](decisions.md) (items 1–7): destination framing,
  umbrella + two sub-efforts, doc-upkeep out of scope, planner pre-filtering
  ticketed, board chip in scope/cuttable, vocabulary, v1 doc tickets
  hand-authored.
- [Charting walk](decisions.md) (items 8–11): routes-not-variations principle,
  execution-time pipeline selection (`--pipelines A,B,C`, flat, default all),
  type-normalization contract locked (missing `Type:` → null, status-style
  normalization, no aliases), charting shape.
- [Pipeline table + run selection contract](issues/01-pipeline-table-contract.md):
  resolved — `.sandcastle/pipelines.yaml`, envelope-only zod
  (`Record<PipelineName, Record<ItemName, JSONValue>>` under a `pipelines:`
  key, unknown siblings allowed); each key is a namespace handled by code in
  `main.mts` with an optional-but-conventional per-namespace bag schema;
  startup refuses on validation failure or key/handler drift; models are
  config (anchors dedupe), orchestrator-role constants stay code in v1;
  `--pipelines` flag-only, unknown key refuses; selection reaches
  `listReady(types)` and a `PIPELINES` promptArg (ticket 03 picks the driver);
  `kastellan pipelines [file]` prints keys, missing file → `task`.
- [Sandcastle API constraints](issues/04-sandcastle-api-constraints.md):
  resolved — nothing in sandcastle 0.19 or the kastellan dropin forces a
  different design; design-care list (structured output top-level-only,
  promptArgs needs promptFile, branch-level exclusion, head runs stay serial,
  `--` before the flag) recorded in the ticket's Answer; full findings on
  branch `research/sandcastle-api-constraints`.
- [Planner pre-filtering](issues/03-planner-prefiltering.md):
  resolved — build now, middle shape: `listReady` is the work list and the
  only source of plannable tickets; `main.mts` refuses a cycle whose plan
  names an id outside it and skips the planner when the list is empty;
  context is open tickets only (not `done`/`resolved`/`wontfix`); both lists
  reach the prompt as promptArgs from one snapshot; `kastellan tracker list`
  returns the `listReady` set with `type`. Reopened same day: the release
  gate is a `Labels: Sandcastle` line (upstream's label), not
  `Status: ready-for-agent`; `kastellan tracker release` adds it; label name
  configurable, none = ungated; untyped tickets count as `task` by default
  (configurable). Supersedes the `listReady` definition in the table-contract
  answer and amends the type-normalization contract.
- [Board treatment of released tickets](issues/05-board-released-tickets.md):
  resolved — tracker board keeps status-only columns and shows labels as
  chips (generic `labels` list on each card), no filter; the web app is
  renamed Kastellan Dashboard, `dashboard` in every technical name, no
  aliases; the loop board is ruled out of scope.
- [This repo's migration to the label gate](issues/06-label-gate-migration.md):
  resolved — this repo runs the stock path: `/to-sandcastle` becomes a thin
  wrapper over `kastellan tracker release` plus the commit step; tickets are
  published at stock `ready-for-agent`; the `Type: task` requirement is
  dropped (untyped = `task`, no opt-out); carried by the sandcastle half as
  one cutover with `main.mts`.
- [Types used by a bare `kastellan tracker list`](issues/07-bare-tracker-list-types.md):
  resolved — bare selects the table keys (the `kastellan pipelines` set,
  missing file → `task`, unparseable file errors); `--types a,b` narrows and
  refuses a name that is not a table key; untyped tickets are filtered and
  shown as `task`.
- [Release command rules](issues/08-release-command-rules.md):
  resolved — release labels open tickets of a pipeline type only, ignores
  `Status:` beyond closed (but reports it), labels blocked tickets, covers an
  effort's own `issues/` only; bare call lists what is releasable;
  `tracker unrelease` is the inverse; text report plus `--json`; both
  commands refuse in ungated mode.
- [Documentation pipeline shape](issues/02-documentation-pipeline-shape.md):
  resolved — documentation tickets run serially on one shared branch per
  cycle, then one doc-specific review; no escalation (a no-op is committed as
  a recorded finding), no Documenter leg; 20 iterations; reconciler gate and
  kastellan roles unchanged; bag is `implement: { model, maxIterations }` and
  `review: { model }`, prompts in code. Also settles the last fog: prompt
  contents go straight into the sandcastle spec, and the specs are two
  `/to-spec` runs on the map, kastellan half first.

## Not yet specified

Nothing: every decision ticket is resolved and the fog is cleared.
Destination reached 2026-12-13: both halves are specced and ticketed
([kastellan](kastellan/spec.md), [sandcastle](sandcastle/spec.md)). No ticket
is released yet; see the dogfooding hazard in the sandcastle spec's Further
Notes.

## Out of scope

- doc-upkeep migration to `Type: documentation` (future effort; it keeps
  publishing `Type: task`).
- `/to-tickets` emitting typed tickets.
- Autonomous research-ticket pipeline.
- Staged/sequential pipeline runs (meta orchestration) — richer `--pipelines`
  grammars; sequencing is composed from multiple invocations in the shell.
- Agent-arbitrated path selection inside a pipeline.
- Loop board: a second dashboard board showing derived loop states for each
  ticket. A sizeable feature beyond the chip this map scoped; filed as
  [inbox draft](../inbox/loop-board.md), spun off from
  [Board treatment of released tickets](issues/05-board-released-tickets.md).
