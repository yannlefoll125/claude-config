# Spec: kastellan — distributable orchestrator + board

Status: ready-for-human

Provenance: wayfinder map `.scratch/kastellan/map.md`, decisions ledger
`.scratch/kastellan/decisions.md` (decisions 1–26), ticket Answers under
`.scratch/kastellan/issues/`, research under `.scratch/kastellan/research/`,
prototype findings `.sandcastle/prototype-instrument/FINDINGS.md` (branch
`prototype/instrument-wrapper`). Those documents are the decision authority;
this spec restates only what building needs.

## Problem Statement

The Config Repo runs a working AFK loop today: a Sandcastle orchestrator with
hand-woven recorder/audit instrumentation, a board webapp that shows ticket
lanes, live loop status, and audit records, and a local-markdown issue
tracker. But all of it is welded into this one repository. The user cannot
have the same loop, board, and audit trail in any other project without
copying files by hand — and hand-copies fork instantly: a 410-line `main.mts`
where template logic and instrumentation plumbing are interleaved, ad-hoc env
var names, and a board server that assumes this repo's layout. There is no
install story, no upgrade story, and no way to apply the instrumentation to a
main file the user wrote themselves.

## Solution

`@ylefoll/kastellan`: a public scoped npm package, published from the Host,
that is a thin layer on `@ai-hero/sandcastle` — upstream's API stays fully
visible, never wrapped away. The package carries all runtime code: the board
server and page, the recorder, the audit and audit-git modules, the local-md
tracker CLI, an API-preserving instrumentation wrapper with a pre-instrumented
drop-in module, and a `kastellan init` CLI. Init is fully mechanical: it runs
upstream `sandcastle init --issue-tracker custom` non-interactively, fills the
custom-tracker seam with the local-md commands, writes a small config file,
and swaps the scaffolded template onto the instrumented module. User-owned
files (main file, prompts, config) are scaffolded once and never hidden inside
the package. For a hand-written main file, a Payload skill in the Config Repo
applies the same instrumentation by import swap plus judgment metadata. One
config file per consuming project drives orchestrator, board, and audit alike,
with a single `KASTELLAN_*` env-override scheme. Acceptance constraint
(decision 15): this repo itself runs on the package.

## User Stories

1. As a project owner, I want to run `kastellan init` in a fresh repo and get
   a working AFK loop scaffold, so that adopting the orchestrator takes
   minutes, not a hand-copy of another repo.
2. As a project owner, I want init to be fully non-interactive via flags, so
   that an agent in a Sandbox can scaffold a project without a TTY.
3. As a project owner, I want to choose any of the five upstream templates
   (blank, simple-loop, sequential-reviewer, parallel-planner,
   parallel-planner-with-review) at init, so that my orchestration style is
   not dictated by kastellan.
4. As a project owner, I want init to fill the upstream custom-tracker seam
   with working local-md commands, so that the scaffold runs against markdown
   tickets immediately instead of failing on the upstream sentinel.
5. As a project owner, I want init to write only non-default config values, so
   that my config file stays small and defaults can improve in the package.
6. As a project owner, I want init to fail loudly on an upstream version it
   doesn't know, so that a silent half-applied scaffold never reaches me.
7. As a project owner, I want to upgrade runtime behavior through npm and the
   scaffold by re-running init, so that each upgrade path is one obvious
   command.
8. As a project owner, I want to install kastellan anonymously from the npm
   registry, so that credential-less Sandboxes can `npm install` it like any
   dependency.
9. As a project owner with a hand-written main file, I want instrumentation
   applied by swapping one import to a pre-instrumented module, so that
   adopting the board and audit trail doesn't mean rewriting my orchestration.
10. As a project owner, I want the instrumented `run`/`createSandbox` to keep
    upstream's exact shape and types, so that every upstream feature —
    structured output, resume/fork, hooks — works unchanged through kastellan.
11. As a project owner, I want runs without any kastellan metadata to still be
    instrumented (role defaulting to the run's name), so that the import swap
    alone yields honest, full coverage.
12. As a project owner, I want to turn the recorder and the audit log on and
    off independently in config, with no code changes in my main file, so that
    each project records exactly what it needs.
13. As a project owner, I want audit-log git-committing to be a sub-setting of
    audit, so that durable history and repo hygiene are separate choices.
14. As a project owner, I want one `KASTELLAN_*` env scheme mirroring the
    config keys, so that I can override any setting per-invocation without
    memorizing ad-hoc names.
15. As a project owner, I want the variant label to be env-only
    (`KASTELLAN_VARIANT`), so that A/B labels never leak into committed
    config.
16. As an orchestration agent in the loop, I want the prompt's tracker
    commands (list-as-JSON, view, close) to work against the project's
    markdown tickets, so that I can pick, read, and close work without
    GitHub access.
17. As an orchestration agent, I want the list command's JSON to carry status
    and blocked-by edges, so that a planner can schedule parallel work
    without re-parsing ticket files.
18. As an orchestration agent, I want closing a ticket to write the done
    status and a closing comment, so that the board and the humans see why a
    ticket closed.
19. As the Payload skill, I want a documented package API (drop-in module,
    `instrument()` factory, judgment bag, result tag), so that I can
    instrument a custom main file and verify my work by typecheck alone.
20. As the Payload skill, I want judgment to be expressible per run in a
    small bag (role, model, ticket, branch, escalation link, assess), so that
    everything mechanical stays in the wrapper and I only supply what code
    context reveals.
21. As a board viewer, I want ticket lanes, live loop status, and audit
    records served from the package's board against any consuming project, so
    that every project gets the same cockpit.
22. As a board viewer, I want the canonical four roles (planner, implementer,
    reviewer, merger) to keep their special affordances while unknown roles
    render generically, so that custom orchestrations still show up sensibly.
23. As a board viewer, I want escalation links between a failed fast leg and
    its escalated run on both recorder and audit streams, so that I can trace
    why a stronger model was spent.
24. As a board viewer, I want an assess-overridden failure to look failed in
    the audit record (no finished-looking completion story), so that the
    record never contradicts the outcome.
25. As the kastellan maintainer, I want all runtime code in one workspace
    package inside this repo, so that one `npm publish` from the Host ships
    board, audit, tracker CLI, wrapper, and init together under one version.
26. As the kastellan maintainer, I want the board's lane/card/column data
    model frozen as the v1 tracker-adapter contract, so that a future tracker
    implements a known target instead of chasing the board.
27. As the kastellan maintainer, I want upstream interface additions to fail
    kastellan's compile (typed member-by-member delegation), so that the thin
    layer drifts loudly, never silently.
28. As the user of this Config Repo, I want this repo migrated onto the
    package (main file on the drop-in module, board script on the package
    server, old env names gone), so that the package is proven by its first
    real consumer.
29. As a security-conscious user, I want publishing to happen only from the
    Host, so that no Sandbox ever needs or holds a registry credential.

## Implementation Decisions

Numbers in parentheses reference the decisions ledger.

- **Package**: `@ylefoll/kastellan`, public scoped package on the npm
  registry, published manually from the Host (1, 3; ticket 04). This repo
  becomes an npm workspace root; kastellan is a workspace package in its own
  subdirectory with its own version. Vendored `npm pack` tarballs via `file:`
  are the documented fallback channel only. Git dependencies and GitHub
  Packages are ruled out (npm 12 lockdown; token required even for public
  installs — research ticket 01).
- **Thin layer** (4): the package depends on `@ai-hero/sandcastle` and never
  wraps its API away. A consuming main file is plain sandcastle code plus
  kastellan's instrumentation; upstream features are usable immediately.
- **Package/scaffold split** (7): all runtime code lives in the package —
  board server + page, recorder, audit, audit-git (importable modules), the
  local-md tracker CLI, the instrumentation wrapper, the init CLI. The
  scaffold writes only user-owned files: main file, prompt files, config,
  env example.
- **Instrumentation wrapper** (9, 16–19; prototype-validated): the public
  shape is `instrument(sandcastle, config)` returning same-shaped
  `run`/`createSandbox`. Per-run judgment rides an optional bag; results carry
  a `kastellan` tag used for escalation links. From the prototype, the
  decision-rich shape (trimmed):

  ```ts
  // per-run judgment bag (all optional; sandbox-level defaults supported)
  kastellan?: {
    role?: string              // any string; defaults to the run's name, then "agent"
    model?: string             // caller-supplied — upstream exposes only the agent name
    ticket?: string
    branch?: string
    escalatesFrom?: KastellanTag   // the prior result's tag; markFailed(tag) flags the fast leg
    assess?: (result) => outcomeOverride   // e.g. fast leg produced nothing → "failed"
  }
  // instrument() config supplies session facts: sessionId, baseCommit, variant; setCycle() per cycle
  ```

  The wrapper owns everything mechanical: lifecycle on both streams
  (queue/start/finish/fail), per-run log file and heartbeat, token/cost/
  pointer capture from raw stream lines, completion/commits/iterations into
  the audit record, git-derived reviewer lines-changed (injectable for
  tests). Upstream's three `run()` overloads are mirrored by hand; `Sandbox`
  is delegated member-by-member so upstream additions break compile.
- **Drop-in module as the primary swap** (21): a package export provides
  pre-instrumented same-shaped `run`/`createSandbox` that reads the config
  file and derives session facts at import — instrumenting any main file is
  one import line. The `instrument()` factory stays exported for advanced
  use. Audit-git guard/commit helpers remain package exports the template
  calls, gated by the audit sub-setting.
- **Roles widen to any string** (17): recorder, audit, and board accept
  arbitrary roles; the canonical four keep special board affordances; unknown
  roles render generically.
- **Bagless calls are instrumented** (18), role defaulting to the run's name
  (fallback "agent"). The skill only upgrades metadata quality.
- **Completion-story quirk fixed** (19): an assess override to outcome
  "failed" suppresses the completion/inner-iterations fields in the audit
  record (today's finished-looking story is documented behavior, not kept).
- **`kastellan init` is fully mechanical — no agent** (8, 20): it runs
  upstream `sandcastle init --issue-tracker custom` non-interactively, fills
  the `SETUP_ISSUE_TRACKER` seam with the local-md CLI's three commands,
  writes the config file, and applies a version-pinned instrumentation swap
  to the scaffolded template. Kastellan declares a supported upstream range
  and fails loudly on templates it doesn't know. Scaffold upgrades = re-run
  init; runtime upgrades = npm. All five upstream templates are supported at
  launch (26): the import swap is uniform everywhere; the parallel-planner
  family additionally gets pre-placed judgment bags.
- **Tracker interface, two halves** (12; ticket 05). Agent-facing: upstream's
  custom-tracker seam adopted as-is — a tracker is three shell commands
  (list-open-tasks-as-JSON, view by id, close by id) substituted into prompts
  at init time; local-md implements them as a small CLI in the package,
  reading the Config Repo's markdown-ticket conventions; close writes the
  done status plus a closing comment; the list JSON carries at least id,
  title, status, and blocked-by edges. Board-facing: today's board data model
  (lanes/cards/columns; status/type/blocked-by parsing; counts, activity,
  spec/map ref) is frozen as the v1 adapter contract, evolved only by
  versioning. Prompt wiring is init-time placeholder substitution — no
  runtime include/partial system; re-running init refreshes prompts.
  Local-md is the only tracker implementation for now (5).
- **Config** (10, 23–24; ticket 07): one plain-JSON file per consuming
  project at `.sandcastle/kastellan.json` — no `.kastellan/` directory,
  upstream hardwires `.sandcastle/` as its anchor. Read by orchestrator
  instrumentation and board server alike. v1 schema (defaults shown; init
  writes only non-defaults):

  ```json
  {
    "tracker": { "kind": "local-md", "root": ".scratch" },
    "recorder": true,
    "audit": { "enabled": true, "commit": true },
    "board": { "port": 4173 }
  }
  ```

  plus overridable-but-normally-omitted paths (status/audit/logs). Recorder
  and audit are independent null-object toggles (11): off-modes change no
  caller code and write nothing; board tabs render only for enabled sources.
- **Env overrides** (25): a single `KASTELLAN_*` scheme, nested key →
  underscore path (`KASTELLAN_BOARD_PORT`, `KASTELLAN_TRACKER_ROOT`, …).
  Today's ad-hoc names (`BOARD_ROOT`, `PORT`, `SANDCASTLE_STATUS`,
  `SANDCASTLE_AUDIT`, `BOARD_PAGE`) are dropped; the variant var becomes
  `KASTELLAN_VARIANT` and stays env-only.
- **Payload skill scope** (13, 22): the instrumentation skill lives in the
  Config Repo's Payload, referencing the package's documented API — not
  bundled in the package. It swaps the import, places judgment bags where
  code context reveals them (roles, tickets, escalation links, assess
  policies), and verifies by typecheck. No runtime validation; no board
  contract beyond using the drop-in module with the shared config.
- **Migration as acceptance** (15): this repo becomes the first consumer —
  its orchestration on the drop-in module, its board script on the package's
  server, old env names replaced. The spec is accepted only when this repo
  runs on the package.
- **Vocabulary**: kastellan terms must not collide with the Config Repo's
  reserved Language (Payload, Install, Push, Target, …). "kastellan" itself
  (Breton: castellan) is a working name, cheap to change pre-publication (14).

## Testing Decisions

A good test exercises an outer boundary and asserts only on externally
observable behavior — files written, JSON served, exit codes, compile
success — never on wrapper internals. Two seams, both with prior art in this
repo (confirmed with the user):

- **Seam 1 — the CLI boundary, via the existing bash test suite** (prior art:
  `tests/run` harness, `tests/board.sh` fixture-tree style):
  - `kastellan init` runs in a throwaway directory against the pinned
    upstream and the suite asserts on the files written: upstream scaffold
    present, tracker seam filled with the local-md commands, config holding
    only non-defaults, template import swapped. An unsupported upstream
    version must fail loudly before writing.
  - The local-md tracker CLI runs against a fixture tracker tree; assertions
    cover the list JSON (ids, titles, status, blocked-by edges), view output,
    and close's file mutation (done status + closing comment).
  - The board server test carries over: real server on an ephemeral port
    against a fixture tree, asserting on served JSON — this doubles as the
    frozen v1 adapter-contract test.
- **Seam 2 — the `instrument()` library boundary against a scripted fake**
  (prior art: the prototype's demo and fake, and the synthetic-events style
  of the existing audit test): a scripted fake sandcastle driven through
  `instrument()` and through the drop-in module runs a full
  plan→execute→escalate→review→merge cycle; assertions read only the
  recorder status file and audit JSONL — lifecycle states, heartbeats,
  token/cost capture, escalation links on both streams, assess-based
  override with suppressed completion story, derived reviewer lines-changed,
  cycle/variant stamping. Null-object off-modes assert nothing is written.
  Compile-time half: strict typecheck of a representative main file ported
  onto the wrapper proves API preservation (overload set, structured-output
  typing) — API-shape claims are proven by `tsc --strict`, not runtime tests.

Existing lower-level tests (the audit writer fed synthetic lifecycle events)
move with their module into the package unchanged; they are not a new seam.
The acceptance constraint sits above both seams: this repo's own loop and
board running on the package.

## Out of Scope

- Public-grade polish, docs, and naming for strangers; extracting kastellan
  to its own repository; publishing for an audience (decision 3 — private,
  the user's own projects only).
- Making the Config Repo's skill suite (`/to-tickets`, `/to-sandcastle`, …)
  tracker-agnostic (decision 5).
- Building the central serving API (MCP/REST) — standing direction the design
  must not foreclose, nothing more (decision 13).
- Any second tracker implementation; a runtime prompt-include/partial system
  (init-time substitution only); changes to the board data model beyond
  freezing it as v1.
- Git-dependency or GitHub-Packages distribution (ruled out by research —
  `.scratch/kastellan/research/consumption-channels.md`).
- Automated/CI publishing; any publish path other than the Host.

## Further Notes

- Upstream facts (five templates, non-interactive init flags, custom-tracker
  seam mechanics, instrumentation surface) are verified against
  `@ai-hero/sandcastle` v0.19.0; the init guide exists only at the `v0.19.0`
  git tag — pin doc references (research ticket 02).
- The prototype (branch `prototype/instrument-wrapper`; gitignored working
  copy with findings) shrank this repo's main file 410 → 187 lines; what
  remains is template logic plus one judgment bag per run. The prototype is
  throwaway — the package reimplements, guided by its findings.
- Stream-callback caveat from the prototype: upstream fires per-event
  callbacks only in file-logging mode; a caller insisting on stdout logging
  loses heartbeat and token capture — the wrapper honors the choice and
  degrades gracefully.
- The model is always caller-supplied in the judgment bag: upstream exposes
  only the agent's name, and the audit stance is "facts passed, never
  inferred".
- The upstream `sandcastle init` refuses to run when `.sandcastle/` already
  exists; this repo's migration therefore swaps its existing files by hand
  onto package imports rather than re-running init.
