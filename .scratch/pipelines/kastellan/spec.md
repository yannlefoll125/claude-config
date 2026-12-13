# Spec: Pipelines, kastellan half

Status: ready-for-human

Parent material, referenced and not restated: the wayfinder map
[`../map.md`](../map.md), the locked scope decisions
[`../decisions.md`](../decisions.md), and the decision tickets under
[`../issues/`](../issues/). Where this spec and a ticket answer disagree, the
ticket answer wins and this spec is wrong.

## Problem Statement

I run an AFK loop over a local-markdown tracker, and kastellan is the package
that reads that tracker for the loop and for the web app. Today kastellan
cannot tell me, or the orchestrator, which tickets are actually meant for the
loop:

- `kastellan tracker list` returns every open ticket. The planner then decides
  in prose which ones to work, which can drift.
- There is no gate kastellan owns. In this repo the gate is a `Status:` flip
  done by a skill of the claude-config suite; a project that only installed
  kastellan and the stock skills has no gate at all.
- Kastellan does not understand ticket types, so it cannot hand the
  orchestrator "the tickets of the pipelines selected for this run".
- Blocked tickets are listed as if they were workable.
- The tracker CLI ignores the tracker root set in the config file.
- The web app is called "the board", but it already holds more than one board
  worth of things (ticket columns, a Sandcastle tab, an audit tab), and a
  second board is planned.

## Solution

Kastellan gains its own release gate and its own notion of what is ready, on
top of the stock tracker and with no cooperation from any skill:

- A ticket is **released** when it carries the `Sandcastle` label on a
  `Labels:` line. `kastellan tracker release` adds the label and
  `kastellan tracker unrelease` removes it.
- A ticket has an **effective type**: its `Type:` line, normalized; a ticket
  without one counts as `task`.
- The **work list** is one query: open, released, unblocked tickets whose
  effective type is in a given set. The orchestrator calls it as a library
  function; `kastellan tracker list` prints it.
- `kastellan pipelines` prints the pipeline names a project defines, which is
  the type set the CLI uses by default.
- The web app becomes the **Kastellan Dashboard**; its existing ticket view is
  the **tracker board**, which now shows each ticket's labels as chips and its
  normalized type.

## User Stories

Release gate

1. As a maintainer, I want to release one ticket to the loop by naming its
   file, so that I control exactly what the loop works.
2. As a maintainer, I want to release every eligible ticket of an effort by
   naming the effort, so that I do not label tickets one at a time.
3. As a maintainer, I want to name several efforts or tickets in one command,
   so that one call covers one release decision.
4. As a maintainer, I want an effort release to cover only that effort's own
   `issues/` directory, so that releasing an umbrella effort does not release
   its sub-efforts.
5. As a maintainer, I want release to skip tickets whose type no pipeline
   handles, so that a label always means "plannable".
6. As a maintainer running a wayfinder map, I want decision tickets
   (`research`, `prototype`, `grilling`) never to be labelled, so that they
   stay with the map even though they share a directory with implementation
   tickets.
7. As a maintainer, I want a ticket of an unhandled type refused even when I
   name it by path, so that I cannot release something the loop will never
   pick up.
8. As a maintainer, I want release to work whatever the ticket's `Status:`
   is, as long as it is open, so that kastellan does not depend on a triage
   vocabulary.
9. As a maintainer, I want the report to show each ticket's status, so that I
   notice a `needs-info` ticket going through.
10. As a maintainer, I want closed tickets skipped and reported as closed, so
    that releasing an effort twice is harmless.
11. As a maintainer, I want an already released ticket reported as such and
    left untouched, so that the command is idempotent.
12. As a maintainer, I want blocked tickets labelled anyway, so that I release
    an effort once and the loop works through it as blockers close.
13. As a maintainer, I want the report to name blockers that are not
    themselves released, so that I see a ticket that would otherwise wait
    forever.
14. As a maintainer, I want a bare `kastellan tracker release` to list each
    effort with its count of releasable tickets and change nothing, so that I
    can see what there is to release.
15. As a maintainer, I want `kastellan tracker unrelease` to take the same
    targets and remove the label, so that I can pull a ticket back without
    editing files.
16. As a maintainer, I want unrelease to remove the label whatever the
    ticket's type, so that a stray label can always be cleaned up.
17. As a maintainer, I want the `Labels:` line removed when the gate label
    was its only label, so that unreleased tickets look as they did before.
18. As a maintainer, I want other labels on a ticket preserved by release and
    unrelease, so that kastellan only ever touches its own label.
19. As a maintainer, I want a readable one-line-per-ticket report, so that I
    can run the gate by hand.
20. As a skill or script author, I want the same report as JSON, so that a
    wrapper can relay it and know which files changed.
21. As a script author, I want exit code 0 when nothing changed and non-zero
    only when a target does not exist, so that "nothing to release" is not an
    error.
22. As a maintainer, I want to rename the gate label in the config, so that
    the gate fits a project that already uses another label.
23. As a maintainer, I want to switch the gate off in the config, so that a
    project that does not want a gate has every open ticket of a pipeline
    type plannable.
24. As a maintainer of an ungated project, I want release and unrelease to
    refuse with a message saying the tracker is ungated, so that I learn the
    gate is off instead of believing I released something.

Work list and types

25. As an orchestrator author, I want one library call returning the work
    list for a set of types, so that the planner receives only tickets it may
    plan.
26. As an orchestrator author, I want every work-list entry to carry its
    effective type, so that I can route each ticket to its pipeline without
    re-reading the file.
27. As an orchestrator author, I want blocked tickets left out of the work
    list until every blocker is closed, so that blocking is enforced
    mechanically.
28. As an orchestrator author, I want a second library call returning every
    open ticket of any type and effort, so that I can give the planner
    read-only context for inferring dependencies.
29. As a user of the stock skills, I want a ticket without a `Type:` line to
    count as `task`, so that tickets written by stock `/to-tickets` are
    plannable without edits.
30. As a maintainer, I want to configure what an untyped ticket counts as,
    including "nothing", so that a project with its own rule can keep it.
31. As a ticket author, I want `Type:` read the way `Status:` is read (bold
    markers and surrounding whitespace ignored, case ignored), so that
    `**Type:** Documentation` and `Type: documentation` are the same type.
32. As a ticket author, I want no alias map, so that a type name means
    exactly one pipeline name.
33. As a user of a scaffolded project, I want a bare
    `kastellan tracker list` to print the work list, so that the stock
    prompts honour the release gate without being edited.
34. As a user of a project with no pipeline table, I want the bare list to
    select `task`, so that a stock project needs no extra file.
35. As a user of a project with a pipeline table, I want the bare list to
    select every pipeline the table names, so that the CLI and the
    orchestrator agree on what is plannable.
36. As a prompt author, I want `--types a,b` to narrow the list, so that a
    prompt dedicated to one pipeline sees only its tickets.
37. As a prompt author, I want an unknown name in `--types` refused with the
    valid names listed, so that a typo does not look like "nothing released".
38. As a consumer of the list output, I want an untyped ticket shown with
    type `task`, never null, so that I do not have to know the default.
39. As a maintainer, I want a pipeline table that cannot be parsed to be an
    error everywhere it is read, so that a broken table is never silently
    treated as "no table".
40. As a script author, I want `kastellan pipelines` to print the pipeline
    names one per line, so that shell tooling can enumerate them.
41. As a script author, I want `kastellan pipelines <file>` to read another
    path, so that I can inspect a table outside the default location.
42. As a maintainer, I want `wontfix` tickets treated as closed, so that they
    are neither planned, released nor shown as open context.
43. As a maintainer, I want the tracker CLI to honour the tracker root from
    the config file, with the environment variable still overriding it, so
    that the CLI and the dashboard read the same tree.

Kastellan Dashboard

44. As a maintainer, I want the web app started with `kastellan dashboard`,
    so that the name matches what it has become.
45. As a maintainer, I want the port set by a `dashboard.port` config key, a
    `KASTELLAN_DASHBOARD_PORT` variable and the existing `--port` flag, so
    that every technical name says "dashboard".
46. As a maintainer, I want no alias for the old names, so that there is one
    way to spell each thing.
47. As a new user, I want `kastellan init` to offer `--dashboard-port`, so
    that scaffolding uses the same vocabulary.
48. As a maintainer of this repo, I want `npm run dashboard`, so that the
    repo's own script follows the rename.
49. As a dashboard user, I want each card on the tracker board to show one
    chip per label on the ticket, so that I can see which tickets are
    released.
50. As a dashboard user, I want the tracker board's columns to stay a plain
    view of `Status:` values, so that the board keeps showing the tracker as
    it is.
51. As a dashboard user, I want the type badge to show the normalized type,
    so that `**Type:** Task` and `Type: task` look the same.
52. As a future loop-board author, I want labels available on the card data
    as a generic list, so that a later board can read them without a data
    change.

Documentation and release

53. As a reader of the package documentation, I want the release gate, the
    work list, the new commands, the new config keys and the rename
    described, so that I can use them without reading the source.
54. As a reader, I want the terms Kastellan Dashboard, board, tracker board
    and work list defined where the package is documented, so that the
    vocabulary is consistent.
55. As a consumer of the package, I want the breaking changes called out
    (the list command's new meaning, the rename without aliases), so that I
    know what to change when I upgrade.

## Implementation Decisions

Ticket reading

- One ticket-reading module serves the CLI, the library queries and the
  dashboard. Today the tracker module and the dashboard server each parse
  ticket files on their own; the type, label and blocking rules below must
  not be implemented twice.
- `Type:` and `Labels:` are read like `Status:`: bold markers stripped,
  surrounding whitespace trimmed. `Type:` is lowercased. `Labels:` is a
  comma-separated list; label text keeps its case, and the gate label is
  matched case-insensitively (not grilled, see Further Notes).
- **Effective type**: the normalized `Type:` value; for a ticket with no
  `Type:` line, the configured untyped default. No alias map.
- **Closed** means `Status:` is `done`, `resolved` or `wontfix`. Everything
  else, including a ticket with no `Status:` line, is open.
- **Unblocked** means every ticket named on the `Blocked by:` line, resolved
  within the same `issues/` directory, is closed. A blocker number that
  matches no file is treated as not closed (see Further Notes).

Library queries (exported from the package entry point)

- `listReady(types)` returns the work list: tickets that are open, released
  (or any open ticket in ungated mode), unblocked, and whose effective type
  is in `types`. Entries carry `id` (the cwd-relative path, as today),
  `title`, `status`, `type` (the effective type), `blockedBy` and `labels`.
- An open-ticket query returns every ticket that is not closed, of any type
  and any effort, released or not, with the same entry shape. The
  orchestrator subtracts the work list from it to build the planner's
  context set; that subtraction is the sandcastle half's business.
- A pipeline-names query returns the keys under `pipelines:` in the pipeline
  table, `["task"]` when the file is missing, and throws when the file
  exists but cannot be parsed or has no `pipelines` object. Kastellan reads
  only the key names; validating the bags belongs to the orchestrator. This
  is where kastellan takes its first runtime dependency, a YAML parser.

Configuration

- `tracker.label`: the gate label name, default `Sandcastle`. An empty string
  means ungated: the label filter is dropped.
- `tracker.untyped`: what a ticket without a `Type:` line counts as, default
  `task`. An empty string means such a ticket has no type and is never
  listed or released.
- `board.port` is renamed `dashboard.port`.
- The existing loader's rule that an empty environment variable means "not
  set" stays, so ungated mode and the empty untyped default are set in the
  config file, not through the environment.
- The tracker CLI resolves its root through the shared config loader, like
  the dashboard: config file value, overridden by the existing environment
  variable.

CLI

- `kastellan tracker list [--types a,b]` prints the work list as JSON. With
  no flag the type set is the pipeline-names query's result. `--types` is a
  flat comma-separated list; a name that is not in that result exits
  non-zero, naming it and listing the valid names. This replaces the "all
  open tickets" meaning.
- `kastellan pipelines [file]` prints the pipeline names one per line. The
  optional path defaults to the standard pipeline table location.
- `kastellan tracker release [targets...] [--json]`:
  - A target is an effort slug relative to the tracker root, an effort
    directory path, or a ticket file path. Several may be given. An effort
    covers only its own `issues/` directory.
  - A ticket is labelled when it is open and its effective type is one of
    the pipeline names. Blocked tickets are labelled.
  - Outcomes, one per ticket: `released`, `already-released`, `closed`,
    `skipped` with a reason (type not handled by any pipeline, or no type).
  - Text report: one line per ticket with outcome, ticket path, status and a
    note; the note marks a blocked ticket and names its unreleased blockers.
    A count line closes the report. `--json` prints the same entries as an
    array.
  - No target: prints each effort with its count of releasable tickets
    (open, pipeline type, not yet labelled) and changes nothing.
  - Exit code 0 unless a target does not exist.
- `kastellan tracker unrelease <targets...> [--json]` takes the same targets
  and removes the gate label from every ticket carrying it, whatever its
  type or status. Same report shape, with outcomes `unreleased` and
  `not-released`.
- In ungated mode both commands exit non-zero with a message saying the
  tracker is ungated and every open ticket of a pipeline type is already
  plannable.
- Writing the label: if the ticket has a `Labels:` line, the label is
  appended to it; otherwise a `Labels:` line is inserted directly after the
  `Status:` line, in the same style (bold or plain), or after the title when
  there is no `Status:` line. Removing the last label removes the line.
  Nothing else in the file changes.
- `tracker view` and `tracker close` are unchanged.

Kastellan Dashboard

- The web app is renamed in every technical name with no alias: the
  `dashboard` command, the `dashboard.port` key,
  `KASTELLAN_DASHBOARD_PORT`, `KASTELLAN_DASHBOARD_PAGE`, the
  `--dashboard-port` flag of `init`, the source directory, the start-up
  message, the package description, and this repo's `npm run dashboard`
  script. The server's JSON endpoint for the tracker board follows the same
  rule (see Further Notes).
- The tracker board keeps its status-only columns. Each card gains
  `labels: string[]` and its `type` becomes the effective type. The page
  renders one chip per label next to the existing working indicator; it does
  not know which label is the gate. No label filter.
- The Sandcastle tab and the audit tab are untouched apart from the rename.

Scaffolding

- Scaffolded prompts keep calling the bare list command; they get the gate
  through its new meaning. The scaffolder's own port flag is renamed.

Documentation and vocabulary

- The package README documents the gate, the work list, the commands, the
  config keys and the rename, and defines **Kastellan Dashboard**, **board**,
  **tracker board** and **work list**.
- Other repo documents and skills that name the web app or its command by
  the old name (the root glossary where it does, the
  instrument-sandcastle-main skill) are updated in the same change as the
  rename. Past specs and decision logs under `.scratch/` are history and
  stay as written.

Release

- The package version gets a minor bump: under 1.0 this carries the breaking
  changes. The sandcastle half builds against the result.

## Testing Decisions

A good test here drives a public entry point against a fixture tracker tree
in a temporary directory and asserts on what a user or the orchestrator would
see: stdout, exit code, the JSON served, and the resulting ticket files. No
test reaches into parsing helpers or asserts on internal structure.

Three seams, all existing (confirmed with the user):

1. **The CLI against a fixture tree** — prior art: the tracker CLI tests in
   the repo's kastellan test file. Covers `tracker list` (gate, blocking,
   effective type, `--types`, unknown name, table present / missing /
   unparseable, ungated mode, untyped default), `pipelines`,
   `tracker release` and `unrelease` (every outcome, effort scope versus
   sub-efforts, bold and plain `Status:` styles, existing `Labels:` line,
   last-label removal, bare listing, `--json`, exit codes, ungated refusal),
   and the config-file tracker root.
2. **The real dashboard server on an ephemeral port** — prior art: the
   dashboard server tests, which start the server and assert on its JSON.
   Covers `labels` on cards, the normalized type, the renamed command,
   environment variables and endpoint, and that the old names no longer
   work.
3. **The package imported by its scoped name through the existing driver
   scripts** — prior art: the config-loader tests. Covers the new and
   renamed config keys (defaults, file, environment override) and the two
   library queries, with the thinnest check for `listReady` since the CLI
   seam already exercises it.

Existing tests that assert the old list meaning, the old config shape or the
old names are updated, not kept alongside. The package still typechecks
strict.

## Out of Scope

- Everything in the sandcastle half: the pipeline table's bag validation, the
  routing in the orchestrator, the plan-prompt rewrite, the guard against
  ids outside the work list, the documentation pipeline, and this repo's
  cutover (`/to-sandcastle` as a wrapper over the release command, the
  publishing-status and `Type: task` doc rules).
- The loop board, and any label filter on the tracker board.
- Aliases for the old `board` names.
- A type alias map.
- Recursion into sub-efforts for release, by default or by flag.
- A configurable list of statuses that hold a release.
- `/to-tickets` emitting typed tickets; the doc-upkeep migration to
  `Type: documentation`.
- Publishing the package to the registry: the user's own step.

## Further Notes

Points this spec settles that the decision tickets did not grill; each is a
small inference and is the first place to look if review disagrees:

- The gate label is matched case-insensitively (left to the spec by the
  board-treatment answer).
- The config key names `tracker.label` and `tracker.untyped` were provisional
  in the planner pre-filtering answer and are fixed here; the empty string is
  the "none" value for both, because the config loader keeps a key's type.
- `tracker.untyped` is kept as a key although this repo no longer opts out
  (label-gate migration answer, item 3).
- A blocker number matching no ticket file keeps the ticket blocked; a
  `wontfix` blocker counts as closed.
- The dashboard's JSON endpoint is renamed along with everything else, read
  from "`dashboard` in every technical name, no aliases".
- Unrelease outcomes are named `unreleased` and `not-released`; the release
  answer only fixed "same report shape".
- The open-ticket query's name is left to implementation.

Ordering: this half ships first; the sandcastle half's spec is written
against it (documentation pipeline shape answer, item 10). The umbrella
map's Destination says tickets land at `ready-for-human`, which holds until
the sandcastle half's cutover.
