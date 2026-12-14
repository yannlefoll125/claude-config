# Spec: Pipelines, sandcastle half

Status: ready-for-human

Revised 2026-12-14. This version replaces the spec of 2026-12-13 and
supersedes its tickets 01 to 04, which must not be released.

Parent material, referenced and not restated: the wayfinder map
[`../map.md`](../map.md), the locked scope decisions
[`../decisions.md`](../decisions.md), the decision tickets under
[`../issues/`](../issues/), the dogfooding decisions
[`../../dogfooding/decisions.md`](../../dogfooding/decisions.md) and
[ADR 0013](../../../docs/adr/0013-the-loop-runs-a-pinned-kastellan-release.md).
The dogfooding decisions are later than the decision tickets and win where
the two disagree (where the orchestrator code lives, and prompt overrides).
Where this spec and either source disagree, the source wins and this spec is
wrong. This half is written against the kastellan half
([`../kastellan/spec.md`](../kastellan/spec.md)) and needs it merged first.

## Problem Statement

This repo's AFK loop treats every ticket the same way. One orchestrator
script runs one recipe (implement with escalation, review, Documenter) for
whatever the planner picks, and the planner picks by reading every ticket in
the tracker and applying rules written in prose.

- I cannot hand the loop a documentation ticket: it would get a code
  implementer, a code review, an escalation to the strongest model when it
  finds nothing to change, and a Documenter pass over its own docs.
- Adding another kind of work means editing the one recipe and hoping the
  existing kind still behaves.
- Models and iteration budgets are constants in the script; changing one is a
  code change.
- I cannot run the loop for only one kind of work.
- Which tickets are workable is decided by the planner's reading of status
  and type rules. It can drift, and nothing checks its answer.
- Every cycle pays for a planner run even when nothing is released, and the
  planner is fed every ticket ever written, closed ones included.
- Releasing tickets depends on a `Status:` convention that exists only in
  this repo, so the repo does not exercise the path any other kastellan user
  would take.

The loop also builds itself. Kastellan now runs from a pinned release, but
the orchestrator script and its prompts are still read from the checkout the
loop merges into, the prompts on every cycle.

- A merge can rewrite a prompt while the orchestrator that pairs with it is
  still the old one in memory.
- A bad merge into the orchestrator can leave the loop unable to start, and
  so unable to fix itself.
- The orchestrator is a project-owned script grown from a template. Another
  project that wants the same loop has to copy it and keep the copy current.

## Solution

The loop ships inside the kastellan release, and each ticket is routed to a
**pipeline** chosen mechanically by its type.

- The kastellan package holds the loop (plan, work by pipeline, merge,
  reconcile), the **handlers** that run the pipelines, and every prompt they
  use. This repo runs them from the pinned release, so nothing the loop
  merges can change the loop that is running.
- Two handlers ship: `task`, which is today's recipe unchanged, and
  `documentation`, which works all documentation tickets of a cycle one after
  another on one shared branch and reviews them once.
- The project keeps a thin entry that it owns: it lists the handlers the
  project uses, names the pipeline table and supplies the sandbox set-up. The
  project also owns the table, any handlers and prompts of its own, its
  coding standards, and its state and secrets.
- A pipeline table file names the pipelines and carries each one's settings
  (models, iteration budgets). A project can replace a shipped handler's
  prompt for one leg by naming its own file there.
- `npm run sandcastle -- --pipelines a,b` runs only the named pipelines; with
  no flag, all of them.
- The **work list** comes from kastellan, not from the planner: released,
  open, unblocked tickets of the selected pipelines. The planner only orders
  them and infers extra dependencies; the loop refuses a plan that names
  anything else and skips the planner when the list is empty.
- All of this is built through the current loop without touching what that
  loop reads. This repo then switches in one hand-made commit: a release
  bump, the thin entry, and the move to the stock release path
  (`/to-sandcastle` as a thin wrapper over `kastellan tracker release`,
  tickets published at stock `ready-for-agent`, no `Type: task`
  requirement).

## User Stories

The loop in the release

1. As the maintainer of a repo that builds kastellan with its own loop, I
   want the loop's code to run from the pinned release, so that a merge
   cannot change the loop that is running.
2. As that maintainer, I want every prompt the loop reads to come from the
   same release as its code, so that a prompt and the code that pairs with
   it cannot disagree in the middle of a run.
3. As that maintainer, I want a bad merge into the kastellan sources to leave
   the loop able to start, so that the loop can still fix what it broke.
4. As a kastellan user in another project, I want the loop to come with the
   package, so that I do not copy and maintain an orchestrator script.
5. As a maintainer, I want the loop to keep its present guards and
   housekeeping (refusal on a dirty tree, a leftover audit log committed on
   its own, stale work branches and worktrees removed, a cap on cycles, the
   audit log committed at the end), so that moving it changes nothing I rely
   on.
6. As a maintainer, I want the loop built as one self-contained unit that
   takes handlers, a table and options, so that a second loop can be added
   later without changing the handlers.

The project entry

7. As a maintainer, I want a short entry file in my project that I own, so
   that what is specific to my project is in one place I can read.
8. As a maintainer, I want the entry to list the handlers my project uses, so
   that nothing runs that I did not name.
9. As a maintainer, I want the entry to say where the pipeline table is, with
   the standard location as the default, so that a stock project writes
   nothing.
10. As a maintainer, I want the sandbox provider and the worktree set-up
    (install hook, files copied in) given in the entry, so that the release
    does not assume my machine.
11. As a maintainer, I want the planner, merger and reconciler models and the
    cycle cap given in the entry, so that they stay mine to change without a
    new release.
12. As a maintainer, I want the entry to hold no logic of its own, so that
    there is nothing in it for a merge to break.

Handlers

13. As a maintainer, I want the `task` and `documentation` handlers shipped
    with the package and usable by name, so that the common routes need no
    code of mine.
14. As a maintainer, I want to register a handler of my own for a ticket type
    of my own, with a name, an optional settings schema and a run function,
    so that a new route is an addition, not an edit to the loop.
15. As a handler author, I want my handler given its tickets for the cycle,
    its validated settings and the means to start instrumented runs and
    sandboxes, so that I write only the recipe.
16. As a handler author, I want to return the branches I completed and the
    tickets to close on each, so that merging and closing stay the loop's
    job.
17. As a handler author, I want to declare my legs and each leg's default
    prompt, so that the loop can resolve overrides and check the files for
    me.
18. As a maintainer, I want one handler failing not to cancel the others, so
    that one bad route does not waste the cycle.

Prompts

19. As a maintainer, I want every leg of a shipped handler to have a prompt
    in the release, so that the handler works with no file of mine.
20. As a maintainer, I want to replace a shipped handler's prompt for one leg
    by naming my own file in the pipeline table, so that I can tune a route
    without forking the handler.
21. As a maintainer, I want the loop to refuse to start when a prompt named
    in the table does not exist, naming the pipeline, the leg and the path,
    so that a typo is caught before any agent runs.
22. As a maintainer, I want the loop's own three prompts (plan, merge,
    reconcile) fixed in the release for now, so that the loop's contract with
    its code cannot be broken from a project.
23. As a maintainer, I want the review leg to keep reading my project's
    coding standards file, so that my standards stay mine and are still
    applied.

Pipeline table and selection

24. As a maintainer, I want a pipeline table file listing the pipelines this
    repo runs, so that I can see the routes without reading code.
25. As a maintainer, I want each pipeline's models and iteration budgets in
    that table, so that tuning one is a config edit.
26. As a maintainer, I want to define a model name once and reuse it across
    pipelines, so that changing a model is a one-line edit.
27. As a maintainer, I want the loop to refuse to start when the table is
    missing its `pipelines` section or is malformed, so that a broken table
    never runs.
28. As a maintainer, I want the loop to refuse to start when a pipeline's
    settings do not match what its handler expects, naming the pipeline and
    the item, so that a typo is caught before any agent runs.
29. As a maintainer, I want the loop to refuse to start when the table names
    a pipeline that has no registered handler, or a registered handler has no
    table entry, so that the table and the entry cannot drift apart.
30. As a maintainer, I want unknown top-level sections in the table ignored,
    so that shared values have a home and later sections can be added.
31. As a maintainer, I want `--pipelines a,b` to run only those pipelines for
    the whole run, so that I can run documentation work on its own.
32. As a maintainer, I want every pipeline to run when I give no flag, so
    that the default needs no thought.
33. As a maintainer, I want an unknown name in `--pipelines` refused with the
    valid names listed, so that a typo does not silently run nothing.

Work list, planner and guard

34. As a maintainer, I want only released tickets worked, so that the label
    is the single gate.
35. As a maintainer, I want tickets of pipelines I did not select left alone,
    so that the selection means what it says.
36. As a maintainer, I want a ticket with an open explicit blocker never
    planned, so that blocking does not depend on the planner's reading.
37. As a maintainer, I want the planner to keep inferring dependencies
    between work-list tickets (overlapping files, needed code), so that
    parallel work does not collide.
38. As a maintainer, I want the planner to see the other open tickets as
    read-only context, so that it can infer a dependency on work that is not
    released yet.
39. As a maintainer, I want closed tickets no longer fed to the planner, so
    that its prompt stops growing with history.
40. As a maintainer, I want the loop to refuse a cycle whose plan names a
    ticket outside the work list, naming that ticket, so that a planner
    mistake cannot start unreleased work.
41. As a maintainer, I want the run to end cleanly without starting the
    planner when the work list is empty, so that an idle run costs nothing.
42. As a maintainer, I want the work list, the context and the guard to come
    from one snapshot per cycle, so that they cannot disagree.
43. As a maintainer, I want the planner's all-blocked fallback limited to
    work-list tickets and to inferred dependencies, so that it can never
    override an explicit blocker or the gate.
44. As a maintainer, I want the plan prompt to stop listing tickets with its
    own shell command, so that there is one source for what is plannable.
45. As a maintainer, I want branch names to stay deterministic per ticket for
    `task` tickets, so that progress from an earlier cycle is picked up.

The `task` pipeline

46. As a maintainer, I want `task` tickets worked exactly as today (implement
    with escalation, review, Documenter, in parallel, one branch each), so
    that this change does not alter existing behaviour.
47. As a maintainer, I want an untyped ticket routed to the `task` pipeline,
    so that stock tickets work without a `Type:` line.
48. As a maintainer, I want the Documenter and the Reconciler to behave as
    they do today (outcomes read from git facts, a failed doc pass never
    blocking a merge, the reconciler gate, the backstop ticket), so that doc
    upkeep survives the move.

The `documentation` pipeline

49. As a maintainer, I want to hand the loop a hand-written documentation
    ticket (`Type: documentation`), so that doc work runs AFK.
50. As a maintainer, I want all documentation tickets of a cycle worked one
    after another on one shared branch, each seeing the previous ones'
    commits, so that they never conflict with each other.
51. As a maintainer, I want documentation work to run alongside the `task`
    pipeline of the same cycle, so that it does not slow code work.
52. As a maintainer, I want one cheap review over the shared branch with a
    documentation-specific prompt, so that wrong claims are caught before
    merge.
53. As a maintainer, I want that review to check claims against the code, the
    tickets' acceptance criteria and the doc conventions, so that it reviews
    what matters for prose.
54. As a maintainer, I want no escalation to a stronger model, so that
    "nothing to change" does not buy an expensive retry.
55. As a maintainer, I want a ticket whose docs are already correct to end
    with a recorded finding committed in the ticket, so that it is closed and
    not planned again every cycle.
56. As a maintainer, I want an attempt that commits nothing treated as a
    failure, marked failed, with the ticket left open, so that a real failure
    is visible.
57. As a maintainer, I want a failed documentation ticket not to stop the
    tickets after it, so that one bad ticket does not block the rest.
58. As a maintainer, I want only the documentation tickets that committed
    closed at merge, so that a failed one stays open.
59. As a maintainer, I want the implement leg capped at an iteration budget
    set in the table, 20 in this repo, so that a runaway ticket cannot hold
    the shared branch.
60. As a maintainer, I want no Documenter leg on the documentation branch, so
    that docs are not re-documented.
61. As a maintainer, I want the reconciler to run when the documentation
    branch and a `task` branch touched the same doc file in one cycle, so
    that their edits are made coherent.
62. As a dashboard user, I want documentation runs shown under the existing
    implementer and reviewer roles, so that the dashboard and the audit log
    need no change.
63. As a reader of the audit log, I want each documentation implement leg
    recorded with its ticket, and the review with the shared branch, so that
    I can trace what ran.

Compatibility

64. As a consumer of the package below 1.0, I want release notes in the
    package saying what to change in my entry, my table or my handlers when a
    release breaks them, so that an upgrade is a known edit.
65. As a consumer, I want the loop to refuse to start with a message naming
    the mismatch when my entry, table or handlers do not fit the release, so
    that an incompatible upgrade fails before any agent runs.

Building it through the loop, and the switch

66. As the maintainer of this repo, I want no ticket of this half to add,
    edit or remove anything in the project's sandcastle directory, so that
    the loop that builds the new loop keeps running unchanged.
67. As that maintainer, I want the docs and the skill that describe or drive
    the present release gate left alone by tickets as well, so that the
    running loop and its agents are never told about a gate that is not live
    yet.
68. As that maintainer, I want the thin entry and this repo's pipeline table
    to exist as checked fixtures before the switch, so that the switch copies
    something already verified.
69. As that maintainer, I want the switch to be one commit made outside the
    loop (release cut and pinned, thin entry in place, old orchestrator files
    removed, release path and docs moved over), so that there is never a
    half-switched state.
70. As that maintainer, I want to fall back by reverting that one commit and
    reinstalling, so that a bad switch costs minutes.
71. As that maintainer, I want the switch ticket never releasable to the
    loop, so that the loop cannot attempt to replace itself.

Release path in this repo

72. As a maintainer, I want `/to-sandcastle <effort or ticket>` to run
    `kastellan tracker release`, relay its report and commit the released
    tickets, so that the skill holds no release rules of its own.
73. As a maintainer, I want `/to-sandcastle` with no argument to relay the
    CLI's list of what is releasable and ask which to release, so that the
    no-argument behaviour is kept.
74. As a maintainer, I want the commit scoped to the tickets the report marks
    released, and skipped when there are none, so that a release that changed
    nothing leaves no commit.
75. As a maintainer, I want tickets published at stock `ready-for-agent`, so
    that this repo's tickets look like any other project's.
76. As a maintainer, I want to stop adding `Type: task` to tickets, so that
    `Type:` lines appear only where the type differs.
77. As a maintainer, I want the Documenter's and Reconciler's doc-upkeep
    tickets published under the same rule and still not worked until I
    release them, so that their gate is the label too.
78. As a maintainer, I want the loop, the skill and the docs to switch
    together, so that there is never a state where the loop finds nothing or
    the docs describe the old gate.

Documentation

79. As a reader of the package documentation, I want the loop, the entry, the
    handler interface, the table format, the prompts and their overrides
    described, so that I can set up a project or write a handler without
    reading the source.
80. As a reader of the package documentation, I want the terms handler, leg
    and loop defined there, so that the package has one vocabulary.
81. As a reader of this repo's agent docs, I want the loop's flow described
    as publish, release with the label, work by pipeline, close, so that the
    docs match the code.
82. As a reader of this repo's agent docs, I want the terms pipeline,
    documentation ticket, path and work list defined there, so that later
    work uses one vocabulary.

## Implementation Decisions

Where the code lives

- The loop, the handler interface and registry, the `task` and
  `documentation` handlers, the doc-maintenance logic (Documenter leg,
  reconciler gate and leg, backstop ticket) and all prompts are part of the
  kastellan package source and of its packed release.
- Prompts are files inside the packed file set. The package resolves them
  from its own location and hands the loop absolute paths, so they never
  depend on the project's working directory.
- The package exports the loop's start function, the handler type and the two
  shipped handlers. The thin entry is the only code that imports them by
  name. Which export path they sit under is the implementation's choice.
- The package declares what the moved code needs as its own dependencies
  (the schema validator the entry used, and the YAML parser the kastellan
  half already brings).
- The loop is one self-contained unit: handlers, table location and options
  in; nothing in it is wired into the rest of the package. No registry of
  loops and no loop name is introduced now.

The entry

- The entry calls the loop's start function with: the handlers the project
  registers (shipped ones passed by reference, the project's own beside
  them), the pipeline table location (default: the standard location the
  kastellan half defines), the sandbox provider, the worktree set-up (install
  hook and the list of files copied into a worktree), the planner, merger and
  reconciler models, and the cycle cap (default 100).
- The entry holds no logic. Argument parsing, start-up checks, the cycle, the
  merge and the reconcile are the loop's.
- Agents are Claude Code agents built from model names, as today.

Handler interface

- A handler has a name, an optional settings schema and a run function. Its
  name is the pipeline name, the table key and the ticket type it handles;
  there is no alias.
- A handler declares its legs, each with a default prompt file. For a shipped
  handler the defaults are in the release; a project handler's defaults are
  its own files.
- The run function receives its planned tickets for the cycle (the work-list
  entry plus the planner's title and branch), its validated settings, the
  resolved prompt per leg, and a context giving instrumented `run` and
  `createSandbox`, the sandbox provider and worktree set-up, and the
  branch-ahead check.
- It returns the branches it completed with the tickets to close on each, and
  any doc-failure flags. It never merges or closes.

Pipeline table

- The table is a YAML file. Its root is an object with a required `pipelines`
  key; other top-level keys are allowed and ignored (homes for anchors, a
  possible loop section later).
- The `pipelines` subtree is validated for structure only: a record from
  pipeline name to a record from item name to any JSON value. Meaning is
  validated only by the handler's own schema. Both shipped handlers declare
  one.
- A leg's settings are an object-valued item named after the leg. In it,
  `prompt` is reserved: an optional path, relative to the project root, to a
  prompt file that replaces the leg's default.
- Models are configuration, shared between pipelines with YAML anchors.
- `task` settings: `implement: { model, escalationModel, maxIterations }`,
  `review: { model }`, `document: { model }`. Escalation is a path inside the
  implement leg, not a leg, and uses the implement prompt.
- `documentation` settings: `implement: { model, maxIterations }` and
  `review: { model }`, all required.
- This repo's table carries today's values for `task` (fast model, escalation
  model, 100 iterations) and, for `documentation`, the fast model on both
  legs and 20 iterations.

Start-up

- The loop refuses to start, before any agent runs and with a non-zero exit,
  on: a dirty tree (a leftover audit log alone is committed, not refused); a
  table that is missing, unparseable or fails the envelope; settings that
  fail their handler's schema; a table key without a registered handler; a
  registered handler without a table key; a registered handler that does not
  have the shape the release expects; a `prompt` item naming a file that does
  not exist; an unknown name in `--pipelines`. Each refusal names what is
  wrong.

Selection

- `--pipelines` is a flag only, read with the standard argument parser, flat
  and comma-separated; the `--` before it on the npm command line is required
  and documented. Omitted means every table key. An unknown name refuses to
  start, naming it and listing the valid names. No environment variable.
- The selected set is computed once at start-up and is the type set of every
  work-list query of the run.

Cycle

- Each cycle takes one snapshot through the kastellan library queries: the
  work list for the selected set, and the open-ticket set. The context set is
  the open tickets minus the work list.
- Empty work list: the run ends cleanly and the planner is not started.
- The planner receives the work list and the context set as prompt arguments,
  each ticket rendered as its path followed by its content, plus the selected
  pipeline names for information.
- The plan prompt is written for this: plan only work-list tickets; explicit
  blockers are already applied; infer further edges among work-list tickets
  and from context tickets; the all-blocked fallback may override inferred
  edges only and only picks from the work list. It contains no shell listing
  of tickets and no status or type rules. The branch-name rule is kept.
- The plan's shape is unchanged (id, title, branch). The loop takes each
  planned ticket's type from the work-list entry with that id.
- Guard: every id in the plan must be in the snapshot's work list; otherwise
  the offending id is named and the whole run stops with a non-zero exit.
- Planned tickets are grouped by type and handed to their handlers. All
  handlers run concurrently, and one failing does not cancel the others.
- Merge and reconcile work as today apart from their inputs: the merger gets
  every completed branch and the tickets to close; the reconciler gate gets
  every completed branch and every doc-failure flag. The merger closes a
  ticket by setting `Status: done` and leaves its label in place.
- Planner, merger and reconciler runs stay serial with each other, since they
  write the real checkout.

`task` handler

- Today's execute-and-review body behind the handler interface, with its
  models and iteration budget read from its settings. No behaviour change:
  one sandbox and branch per ticket, tickets in parallel, fast attempt then
  escalation when nothing was committed and the branch is not ahead, review
  when the branch is ahead, then the Documenter leg, doc-failure flags raised
  as today.

`documentation` handler

- One sandbox on one shared branch per cycle, with a fixed, deterministic
  branch name owned by the handler; the planner's per-ticket branch names are
  ignored for these tickets. Only one sandbox is ever open on that branch.
- Tickets run serially in plan order. Each implement leg uses the
  documentation implement prompt, the configured model and iteration budget,
  and reports under the `implementer` role with its ticket id.
- A leg that adds commits completes its ticket. A leg that throws or adds no
  commit is marked failed, its ticket is left open, and the next ticket runs.
- No escalation and no Documenter leg; the handler raises no doc-failure
  flag.
- When the branch is ahead of the current branch, one review leg runs (one
  iteration, the configured review model, the documentation review prompt),
  reporting under the `reviewer` role with the branch and no ticket.
- The handler returns the shared branch with the completed tickets, so the
  merger closes only those.

Prompts shipped in the release

- `task`: implement, review and document prompts, carried over from the
  present ones. The review prompt keeps pointing at the project's coding
  standards file in the project's sandcastle directory.
- `documentation` implement prompt: work exactly one ticket on the shared
  branch; earlier commits on the branch are other tickets' finished work and
  stay; follow the doc conventions and vocabulary; when the docs already
  satisfy the ticket, record that finding in the ticket file and commit it;
  never close the ticket (the merger does); signal completion as the other
  prompts do.
- `documentation` review prompt: review the whole branch diff; check every
  claim against the code, each ticket's acceptance criteria and the doc
  conventions; fix what is wrong in place and commit; no test or
  coding-standard checks.
- Loop: plan (as described under Cycle), merge and reconcile, the last two
  carried over. They are fixed: no table item overrides them.
- Every shipped prompt is written for the state after the switch: doc-upkeep
  tickets are filed at the stock publishing status, without a `Type:` line
  requirement and without the label. Wording is the implementation's.

Doc maintenance

- The logic is carried into the package with its behaviour unchanged. Doc
  scope stays the project's context file plus its docs directory, and the
  doc-upkeep effort stays a fixed effort under the tracker root. Neither is
  configurable here.
- The backstop ticket is written at the stock publishing status.

Compatibility

- The package carries a release-notes file inside its packed file set. Every
  release that breaks the entry's imports, the table format or the handler
  interface says there what to change.
- Mismatches are caught structurally by the start-up checks above; a removed
  export fails at import and names itself. No format version field is added
  to the table.

Building it through the loop

- No ticket of this half adds, edits or removes anything in the project's
  sandcastle directory. The present entry, its doc-maintenance module and its
  six prompts stay as they are until the switch. What the package needs from
  them is written as new files in the package; the doc-maintenance logic is
  copied, not moved.
- The same holds for what tells people and agents how the present gate
  works: the `/to-sandcastle` skill (source and installed copy), the agent
  docs on the tracker and on doc maintenance, and the project instruction
  file's publishing rules. They change only at the switch.
- Tests are not covered by that rule. The existing doc-maintenance tests are
  retargeted at the package copy; the frozen original goes at the switch.
- The thin entry is delivered as a consumer fixture that is typechecked
  strict, and this repo's pipeline table as a fixture the loop tests load.
  The switch copies both into place.

The switch

- One commit, made outside the loop, with the suite green. Its ticket carries
  a type that no pipeline handles, so neither the present gate nor the label
  gate can release it.
- It contains: a release cut from the source and pinned; the thin entry and
  the pipeline table in the project's sandcastle directory; the removal of
  the old orchestrator's doc-maintenance module and of every prompt file
  there; the release-path cutover below; ADR 0013's "not covered yet" section
  brought up to date.
- Before committing, the loop is started once on an empty work list and must
  exit cleanly without starting the planner.
- Falling back is reverting the commit and reinstalling.

Release path cutover (part of the switch)

- `/to-sandcastle` is rewritten as a thin wrapper: it passes its arguments to
  `kastellan tracker release`, relays the report, and invokes the commit
  skill scoped to the tickets the report marks `released`; with none released
  it skips the commit. With no argument it relays the CLI's releasable
  listing and asks which to release. It edits no ticket itself. The report's
  one remaining next step stays `npm run sandcastle`.
- The skill source and its installed copy change together, as the repo's
  skill-authoring rule requires.
- Publishing status reverts to stock: tickets are published at
  `ready-for-agent`, meaning fully specified, and wait for the label. The
  repo's hand-written publishing-status rule and the tracker doc's publishing
  and AFK-loop sections are rewritten to say so. The release-commit rule
  stays.
- The `Type: task` requirement is removed from the tracker doc. `Type:` lines
  are written only for documentation tickets, wayfinder tickets and tickets
  that must stay out of the loop.
- The doc-maintenance doc is updated for the shipped prompts and for
  doc-upkeep tickets under the stock status.
- No ticket is in flight at the switch. Anything published before it is
  released afterwards with the release command, whatever its `Status:`.

Vocabulary

- **Handler**, **leg** and **loop** are defined in the package
  documentation. **Pipeline**, **documentation ticket**, **path** and **work
  list** are defined in this repo's agent docs, at the switch.
  **Documenter** stays the per-branch doc leg. The root glossary is not
  touched.

## Testing Decisions

A good test here asserts on what the loop does as seen from outside: whether
it started and with what message and exit code; which agent runs were
started, in what order, on which branch and with which role, model, prompt
file and prompt arguments; which branches and tickets reach the merger; and
what reaches the reconciler gate. No test asserts on internal helper
structure, and no test starts a real agent.

Two seams (confirmed with the user):

1. **The loop's start function, imported from the package source by path and
   run by a driver script** with the scripted fake Sandcastle, in a temporary
   git repo that holds a fixture tracker tree and a pipeline table. Prior
   art: the doc-maintenance tests (driver script, temp repo, JSON on the last
   line, assertions in the shell test file) and the instrument driver. The
   fake gains what the loop needs and it lacks today: a scripted run can
   commit on its branch in the temp repo, and it records the options each run
   was started with. This seam covers:
   - every start-up refusal, and the clean exit on an empty work list with no
     planner run;
   - selection, with and without the flag, and an unknown name;
   - the snapshot's work list and context set as the planner receives them;
   - the guard;
   - the `task` handler's unchanged behaviour (escalation, review gating,
     Documenter, flags, parallel tickets);
   - the `documentation` handler (serial order, shared branch, one review, no
     escalation, a failed leg not stopping the rest, completed tickets only,
     budget and models taken from the settings);
   - a project-registered handler receiving its tickets and settings;
   - prompt resolution: shipped default, table override, missing override;
   - merge and reconcile inputs, and one handler failing while another
     completes;
   - this repo's own pipeline table fixture loading without refusal.
   The retargeted doc-maintenance tests stay as they are in substance.
2. **The thin entry as a consumer fixture, typechecked strict**, importing
   the package by name with the name mapped to the source. Prior art: the
   existing ported-main and drop-in fixtures and their typecheck test. It
   catches an entry that no longer fits the package's exported types.

The earlier spec's second seam (the real entry run in a fixture repo) is
dropped: the entry holds no logic, and the start-up paths it existed for are
now covered through seam 1.

The `/to-sandcastle` skill is a prompt and is covered by the existing skill
lint only. The package still typechecks strict. A prompt missing from the
packed file set is not caught by either seam; the switch's start-once check
is what catches it.

## Out of Scope

- Everything in the kastellan half.
- Delivering kastellan to other projects through the claude-config install
  and push channel, and the opt-in key in a project's Intent (dogfooding
  decisions 9 and 11): a separate effort. This spec only keeps the package
  free of any reference to claude-config.
- A mechanical merge gate (dogfooding decision 2).
- A second loop, a registry or names for loops, a loop section in the table,
  and overriding the loop's own prompts.
- Moving the planner, merger and reconciler models into the table.
- `kastellan init` scaffolding the thin entry or a pipeline table; it keeps
  scaffolding instrumented upstream templates.
- Agent providers other than Claude Code.
- A configurable doc scope or doc-upkeep location.
- A generic concurrency setting; staged or sequential pipeline runs; any
  richer `--pipelines` grammar.
- Path selection by an agent inside a pipeline.
- An autonomous research pipeline.
- Automated sources of documentation tickets: `/to-tickets` emitting typed
  tickets, and migrating doc-upkeep to `Type: documentation`.
- Moving kastellan to its own repository, and publishing it to a registry.

## Further Notes

Points this spec settles that neither the decision tickets nor the
dogfooding decisions grilled; each is an inference and the first place to
look if review disagrees:

- The release-path cutover (skill, publishing status, `Type: task` rule,
  agent docs) rides the hand-made switch and is not a loop ticket. Two facts
  force it: the pinned release has no `tracker release` command until the pin
  advances, and a rewritten skill would label tickets the still-running old
  loop does not read.
- The agent docs and the `/to-sandcastle` skill are frozen for tickets along
  with the sandcastle directory. The dogfooding rule names only the
  directory; the present plan prompt sends agents to the tracker doc, so it
  has to hold still for the same reason.
- This repo's pipeline table is created at the switch, not by a ticket,
  because its standard location is inside the sandcastle directory. Until
  then the kastellan CLI sees no table and selects `task`, which is correct
  for the old loop.
- The switch ticket is kept out of the loop by its type. The type's name is
  the ticket breakdown's choice.
- What the entry supplies beyond handlers and the table location: sandbox
  provider, worktree set-up, the three loop-role models and the cycle cap.
  The dogfooding decisions say "registers handlers and points at the pipeline
  table"; the rest is what cannot sensibly be fixed in a release.
- Prompt overrides apply to any handler's legs through one mechanism, with
  `prompt` reserved inside a leg's settings. The dogfooding decisions ask for
  it for shipped handlers only. This replaces the documentation-shape
  answer's "prompt file paths are constants in the handler".
- Escalation is settings of the implement leg, not a leg of its own, so that
  one leg has one prompt. The earlier spec gave it a leg object.
- "Refuses to start with a message naming the mismatch" is met by structural
  checks, with no version field in the table.
- "Built so further loops can be added" is met by the loop being
  self-contained; no loop registry or name exists yet.
- Doc scope and the doc-upkeep location move into the package as fixed
  conventions of the stock skills' layout, not as claude-config knowledge.
- The `documentation` pipeline uses the fast model on both legs in this
  repo; the shape answer fixed it for the review only.
- Carried over from the earlier spec: the shared documentation branch has one
  fixed name, reused once merged and deleted; the planner does not emit a
  type; a guard refusal stops the whole run; a documentation ticket is
  "completed" by its leg adding commits, and if a cycle dies between that
  commit and the merge, the next cycle's "already satisfied" rule produces
  the closing commit; the merger leaves the label on closed tickets.

Ordering: the tickets of this half need the kastellan half merged into the
source, since the loop calls its library queries; they do not need the pin
advanced, because tests reach the source by path. The pin advances once, at
the switch.

The dogfooding hazard the earlier spec ended on is removed by construction:
nothing a ticket of this half touches is read by the running loop.
