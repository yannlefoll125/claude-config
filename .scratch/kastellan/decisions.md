# kastellan — distributable orchestrator + board: scoping decisions

Decisions ahead of the wayfinder map in this directory. The map's Destination
and Notes derive from these.

## Round 1 — destination and scope (2026-12-08)

1. **Destination**: decisions locked, nothing built. The map ends when every
   architectural decision needed to spec the distributable orchestrator +
   board is made; `/to-spec` / `/to-tickets` are the handoff, invoked by the
   user per the main-flow handback rule.
2. **Distribution vector**: a standalone npm package (board server +
   audit/recorder runtime, exposed as library/CLI) plus an init-style scaffold
   that writes the user-owned files — main.mts from a chosen template, prompt
   files, config. Not a claude-config Payload extension; Payload/Install
   vocabulary stays reserved for the `.claude/` machinery.
3. **Audience**: private — the user's own projects only. Public-grade polish,
   docs, and naming for strangers are out of scope.
4. **Upstream relationship**: thin layer on `@ai-hero/sandcastle`. The package
   depends on it, never wraps it; a custom main.mts is plain sandcastle code
   plus this package's instrumentation hooks, and upstream features are usable
   immediately.
5. **Tracker abstraction reach**: the pluggable-tracker seam serves the
   distributable only — board + orchestrator (prompts included) share one
   tracker interface, with local-md the only implementation for now. The
   claude-config skill suite's tracker coupling (`/to-tickets`,
   `/to-sandcastle`, …) is out of scope for this map.
6. **Consumption channel**: undecided — charted as an AFK research ticket
   (npm registry vs git dependency vs tarball, for a package living in a
   subdirectory of this repo).

## Round 2 — breadth-first architecture (2026-12-08)

Fact found first: upstream `sandcastle init` already scaffolds templates
(`blank`, `simple-loop`, `parallel-planner`) and takes `--issue-tracker`
(`github-issues`, `beads`, `custom`) — so template choice and a tracker seam
exist upstream, and kastellan's value-add is the local-md tracker, the board,
instrumentation, and the instrumentation skill.

7. **Package/scaffold split**: all runtime code lives in the npm package —
   board server + page, recorder, audit, audit-git (as importable modules),
   and the init CLI. The scaffold writes only user-owned files: main.mts,
   prompt files, config, `.env.example`; main.mts imports instrumentation
   from the package.
8. **Upstream init**: compose, don't fork. Upstream `sandcastle init`
   scaffolds the chosen template; kastellan applies instrumentation and
   tracker wiring on top (mechanically where possible, via the skill where
   judgment is needed). No forked template copies.
9. **Instrumentation shape**: design goal is an API-preserving wrapper —
   `instrument(sandcastle, config)` returning same-shaped
   `run`/`createSandbox` — so adoption is an import swap and the skill
   supplies only judgment (role names, ticket/branch metadata, escalation
   links). A prototype ticket must validate the wrapper can express today's
   hand-woven `tracked()`/`beat()`/escalation behavior before the spec
   depends on it.
10. **Configuration**: one config file per consuming project (tracker choice,
    audit toggles, paths), read by both board server and instrumentation;
    env vars become overrides. Scaffolded by init.
11. **Toggles**: `recorder` (live status.json) and `audit` (durable JSONL)
    are independent switches, null-object pattern when off so main.mts code
    is identical; git-committing the audit log is a sub-setting under audit;
    board tabs render only for enabled sources.
12. **Tracker module shape**: a tracker implementation is one module with two
    halves — a code adapter producing the board's lane/card/column data model,
    and an agent-facing prompt fragment (the conventions the plan/implement/
    merge prompts embed). That pair is the tracker interface; local-md is the
    only implementation for now. How upstream's `--issue-tracker` models the
    same thing, and whether local-md should slot into it, is an AFK research
    ticket.
13. **Instrumentation skill home**: the skill lives in claude-config's
    Payload (`skills/`), referencing the package's documented API — not
    bundled in the npm package. Standing direction noted: the user plans to
    eventually serve everything (skills, tools, templates) from a central API
    (MCP and/or REST); the architecture must not foreclose that, but it is
    beyond this map.
14. **Working name**: `kastellan` — Breton for castellan, the castle's
    keeper. Chosen over `kastell` (the castle itself); final naming is cheap
    to change pre-publication.
15. **Migration**: this repo becoming the first consumer (`.sandcastle/` +
    `board/` moved onto kastellan) is execution — not a map ticket. It binds
    the eventual spec as its acceptance constraint: this repo runs on the
    package.

## Standing ideas from the original prompt, shaping the map's frontier

- Issue tracker restricted to local-md for now, but the architecture prepares
  for modularity.
- Base orchestration template is user-chosen: one of the shipped templates, or
  the user's own main.mts and agent prompt files.
- Auditing is enable/disable-able.
- Applying audit/instrumentation to a custom main.mts can be done by a
  skill/agent rather than by code the package forces on the user.

## Round 3 — prototype reaction (2026-12-08)

16. **Wrapper accepted** (ticket 03): the spec's instrumentation API is the
    prototype's shape — `instrument(sandcastle, config)`, same-shaped
    `run`/`createSandbox`, optional per-run `kastellan` judgment bag (role,
    model, ticket, branch, escalatesFrom, assess), `kastellan` result tag for
    escalation links. Prototype: branch `prototype/instrument-wrapper`.
17. **Roles widen to any string**; the canonical four (planner, implementer,
    reviewer, merger) keep special board affordances, unknown roles render
    generically.
18. **Bagless calls are instrumented**, role defaulting to the run's `name`
    (fallback "agent"); the skill only upgrades metadata quality.
19. **Completion-story quirk fixed**: outcome overridden to "failed"
    suppresses completion/innerIterations in the audit record.

## Round 4 — application story (2026-12-08)

20. **`kastellan init` is fully mechanical**: upstream `sandcastle init
    --issue-tracker custom` run non-interactively, the SETUP_ISSUE_TRACKER
    seam filled with the local-md CLI commands, config written, and a
    version-pinned instrumentation swap applied to the known template. Unknown
    upstream versions fail loudly. Scaffold upgrades = re-run init; runtime
    upgrades = npm.
21. **Drop-in module as primary swap**: `@ylefoll/kastellan/sandcastle`
    exports pre-instrumented same-shaped `run`/`createSandbox`, reading config
    and deriving session facts at import — one import line instruments any
    main.mts. `instrument()` factory stays exported for advanced use.
22. **Payload skill scope**: import swap + judgment bags from code context +
    typecheck; no runtime validation; board contract is implicit in using the
    drop-in module with shared config.

## Round 5 — config schema (2026-12-08)

23. **Config file**: `.sandcastle/kastellan.json`, plain JSON. No `.kastellan/`
    directory: upstream hardwires `.sandcastle/` as its state anchor, so
    kastellan colocates there.
24. **v1 schema**: `tracker: { kind, root }`, `recorder: boolean`,
    `audit: { enabled, commit }`, `board: { port }`, optional path overrides
    (status/audit/logs). Init writes only non-defaults; `variant` is env-only.
25. **Env overrides**: single `KASTELLAN_*` scheme (nested key → underscore
    path); today's `BOARD_ROOT`/`PORT`/`SANDCASTLE_*`/`BOARD_PAGE` names are
    dropped, and the variant var becomes `KASTELLAN_VARIANT`.
26. **Launch templates**: all five upstream templates supported — uniform
    import swap plus honest bagless instrumentation everywhere; the
    parallel-planner family gets pre-placed judgment bags.
