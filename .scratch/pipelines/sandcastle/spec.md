# Spec: Pipelines, sandcastle half

Status: ready-for-human

Parent material, referenced and not restated: the wayfinder map
[`../map.md`](../map.md), the locked scope decisions
[`../decisions.md`](../decisions.md), and the decision tickets under
[`../issues/`](../issues/). Where this spec and a ticket answer disagree, the
ticket answer wins and this spec is wrong. This half is written against the
kastellan half ([`../kastellan/spec.md`](../kastellan/spec.md)) and needs it
merged first.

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

## Solution

The orchestrator routes each ticket to a **pipeline** chosen mechanically by
the ticket's type, from a table I can read and edit:

- A pipeline table file names the pipelines and carries each one's settings
  (models, iteration budgets). Two pipelines ship: `task`, which is today's
  recipe unchanged, and `documentation`, which works all documentation
  tickets of a cycle one after another on one shared branch and reviews them
  once.
- `npm run sandcastle -- --pipelines a,b` runs only the named pipelines; with
  no flag, all of them.
- The **work list** comes from kastellan, not from the planner: released,
  open, unblocked tickets of the selected pipelines. The planner only orders
  them and infers extra dependencies; the orchestrator refuses a plan that
  names anything else and skips the planner when the list is empty.
- This repo moves to the stock release path in the same change:
  `/to-sandcastle` becomes a thin wrapper over `kastellan tracker release`,
  tickets are published at stock `ready-for-agent`, and the `Type: task`
  requirement goes away.

## User Stories

Pipeline table and selection

1. As a maintainer, I want a pipeline table file listing the pipelines this
   repo runs, so that I can see the routes without reading the orchestrator.
2. As a maintainer, I want each pipeline's models and iteration budgets in
   that table, so that tuning one is a config edit.
3. As a maintainer, I want to define a model name once and reuse it across
   pipelines, so that changing a model is a one-line edit.
4. As a maintainer, I want the orchestrator to refuse to start when the table
   is missing its `pipelines` section or is malformed, so that a broken table
   never runs.
5. As a maintainer, I want the orchestrator to refuse to start when a
   pipeline's settings do not match what its handler expects, naming the
   pipeline and the item, so that a typo is caught before any agent runs.
6. As a maintainer, I want the orchestrator to refuse to start when the table
   names a pipeline that has no handler, or a handler has no table entry, so
   that the table and the code cannot drift apart.
7. As a maintainer, I want unknown top-level sections in the table ignored,
   so that shared values have a home and later sections can be added.
8. As a maintainer, I want `--pipelines a,b` to run only those pipelines for
   the whole run, so that I can run documentation work on its own.
9. As a maintainer, I want every pipeline to run when I give no flag, so that
   the default needs no thought.
10. As a maintainer, I want an unknown name in `--pipelines` refused with the
    valid names listed, so that a typo does not silently run nothing.
11. As a maintainer, I want the planner, merger and reconciler models to stay
    where they are for now, so that this change stays about pipelines.

Work list, planner and guard

12. As a maintainer, I want only released tickets worked, so that the label
    is the single gate.
13. As a maintainer, I want tickets of pipelines I did not select left alone,
    so that the selection means what it says.
14. As a maintainer, I want a ticket with an open explicit blocker never
    planned, so that blocking does not depend on the planner's reading.
15. As a maintainer, I want the planner to keep inferring dependencies
    between work-list tickets (overlapping files, needed code), so that
    parallel work does not collide.
16. As a maintainer, I want the planner to see the other open tickets as
    read-only context, so that it can infer a dependency on work that is not
    released yet.
17. As a maintainer, I want closed tickets no longer fed to the planner, so
    that its prompt stops growing with history.
18. As a maintainer, I want the orchestrator to refuse a cycle whose plan
    names a ticket outside the work list, naming that ticket, so that a
    planner mistake cannot start unreleased work.
19. As a maintainer, I want the run to end cleanly without starting the
    planner when the work list is empty, so that an idle run costs nothing.
20. As a maintainer, I want the work list, the context and the guard to come
    from one snapshot per cycle, so that they cannot disagree.
21. As a maintainer, I want the planner's all-blocked fallback limited to
    work-list tickets and to inferred dependencies, so that it can never
    override an explicit blocker or the gate.
22. As a maintainer, I want the plan prompt to stop listing tickets with its
    own shell command, so that there is one source for what is plannable.
23. As a maintainer, I want branch names to stay deterministic per ticket for
    `task` tickets, so that progress from an earlier cycle is picked up.

The `task` pipeline

24. As a maintainer, I want `task` tickets worked exactly as today
    (implement with escalation, review, Documenter, in parallel, one branch
    each), so that this change does not alter existing behaviour.
25. As a maintainer, I want an untyped ticket routed to the `task` pipeline,
    so that stock tickets work without a `Type:` line.

The `documentation` pipeline

26. As a maintainer, I want to hand the loop a hand-written documentation
    ticket (`Type: documentation`), so that doc work runs AFK.
27. As a maintainer, I want all documentation tickets of a cycle worked one
    after another on one shared branch, each seeing the previous ones'
    commits, so that they never conflict with each other.
28. As a maintainer, I want documentation work to run alongside the `task`
    pipelines of the same cycle, so that it does not slow code work.
29. As a maintainer, I want one cheap review over the shared branch with a
    documentation-specific prompt, so that wrong claims are caught before
    merge.
30. As a maintainer, I want that review to check claims against the code, the
    tickets' acceptance criteria and the doc conventions, so that it reviews
    what matters for prose.
31. As a maintainer, I want no escalation to a stronger model, so that
    "nothing to change" does not buy an expensive retry.
32. As a maintainer, I want a ticket whose docs are already correct to end
    with a recorded finding committed in the ticket, so that it is closed and
    not planned again every cycle.
33. As a maintainer, I want an attempt that commits nothing treated as a
    failure, marked failed, with the ticket left open, so that a real failure
    is visible.
34. As a maintainer, I want a failed documentation ticket not to stop the
    tickets after it, so that one bad ticket does not block the rest.
35. As a maintainer, I want only the documentation tickets that committed
    closed at merge, so that a failed one stays open.
36. As a maintainer, I want the implement leg capped at an iteration budget
    set in the table, 20 in this repo, so that a runaway ticket cannot hold
    the shared branch.
37. As a maintainer, I want no Documenter leg on the documentation branch, so
    that docs are not re-documented.
38. As a maintainer, I want the reconciler to run when the documentation
    branch and a `task` branch touched the same doc file in one cycle, so
    that their edits are made coherent.
39. As a dashboard user, I want documentation runs shown under the existing
    implementer and reviewer roles, so that the dashboard and the audit log
    need no change.
40. As a reader of the audit log, I want each documentation implement leg
    recorded with its ticket, and the review with the shared branch, so that
    I can trace what ran.

Release path in this repo

41. As a maintainer, I want `/to-sandcastle <effort or ticket>` to run
    `kastellan tracker release`, relay its report and commit the released
    tickets, so that the skill holds no release rules of its own.
42. As a maintainer, I want `/to-sandcastle` with no argument to relay the
    CLI's list of what is releasable and ask which to release, so that the
    no-argument behaviour is kept.
43. As a maintainer, I want the commit scoped to the tickets the report
    marks released, and skipped when there are none, so that a release that
    changed nothing leaves no commit.
44. As a maintainer, I want tickets published at stock `ready-for-agent`, so
    that this repo's tickets look like any other project's.
45. As a maintainer, I want to stop adding `Type: task` to tickets, so that
    `Type:` lines appear only where the type differs.
46. As a maintainer, I want the Documenter's and Reconciler's doc-upkeep
    tickets published under the same rule and still not worked until I
    release them, so that their gate is the label too.
47. As a maintainer, I want the orchestrator, the plan prompt, the skill and
    the docs to switch together, so that there is never a state where the
    loop finds nothing or the docs describe the old gate.
48. As a reader of the agent docs, I want the loop's flow described as
    publish, release with the label, work by pipeline, close, so that the
    docs match the code.
49. As a reader of the agent docs, I want the terms pipeline, documentation
    ticket, path and work list defined there, so that later work uses one
    vocabulary.

## Implementation Decisions

Pipeline table

- The table is a YAML file in the orchestrator's directory. Its root is an
  object with a required `pipelines` key; other top-level keys are allowed
  and ignored (homes for anchors, a possible orchestrator section later).
- The `pipelines` subtree is validated for structure only: a record from
  pipeline name to a record from item name to any JSON value. Meaning is
  never validated at this level.
- Each pipeline name is a namespace handled by code: a registry maps the name
  to a handler with an optional schema for its bag and a run function. Both
  shipped handlers declare a schema.
- Start-up refuses, before any agent runs, on: envelope failure; a bag that
  fails its handler's schema; a table key without a handler; a handler
  without a table key. Each refusal names what is wrong.
- Models are configuration, shared between bags with YAML anchors. The
  planner, merger and reconciler models stay code constants.
- `documentation` bag: `implement: { model, maxIterations }` and
  `review: { model }`, both required; this repo sets 20 iterations. Prompt
  file paths are constants in the handler.
- `task` bag: the same leg-object convention for today's constants (see
  Further Notes).

Selection

- `--pipelines` is a flag only, read with the standard argument parser, flat
  and comma-separated; the `--` before it on the npm command line is
  required and documented. Omitted means every table key. An unknown name
  refuses to start, naming it and listing the valid names. No environment
  variable.
- The selected set is computed once at start-up and is the `types` argument
  of every `listReady` call of the run.

Cycle

- Each cycle takes one snapshot through the kastellan library: the work list
  (`listReady` for the selected set) and the open-ticket set. The context
  set is the open tickets minus the work list.
- Empty work list: the run ends cleanly and the planner is not started.
- The planner receives the work list and the context set as prompt
  arguments, each ticket rendered as its path followed by its content, plus
  the selected pipeline names for information. The prompt's own shell
  listing is removed, along with its status and type rules.
- The plan prompt is rewritten around this: plan only work-list tickets;
  explicit blockers are already applied; infer further edges among work-list
  tickets and from context tickets; the all-blocked fallback may override
  inferred edges only and only picks from the work list.
- The plan's shape is unchanged (id, title, branch). The orchestrator takes
  each planned ticket's type from the work-list entry with that id.
- Guard: every id in the plan must be in the snapshot's work list; otherwise
  the cycle is refused, the offending id is named, and the run stops with a
  non-zero exit.
- Planned tickets are grouped by type and handed to their handlers; all
  handlers run concurrently, and one failing does not cancel the others.
  Each handler returns the branches it completed and the tickets to close on
  each, plus any doc-failure flags.
- Merge and reconcile are unchanged apart from their inputs: the merger gets
  every completed branch and the tickets to close; the reconciler gate gets
  every completed branch.

`task` handler

- Today's execute-and-review body, moved behind the handler interface with
  its models and iteration budget read from its bag. No behaviour change:
  one sandbox and branch per ticket, tickets in parallel, fast attempt then
  escalation when nothing was committed and the branch is not ahead, review
  when the branch is ahead, then the Documenter leg, doc-failure flags
  raised as today.

`documentation` handler

- One sandbox on one shared branch per cycle, with a fixed, deterministic
  branch name owned by the handler; the planner's per-ticket branch names
  are ignored for these tickets. Only one sandbox is ever open on that
  branch.
- Tickets run serially in plan order. Each implement leg uses the
  documentation implement prompt, the bag's model and iteration budget, and
  reports under the `implementer` role with its ticket id.
- A leg that adds commits completes its ticket. A leg that throws or adds no
  commit is marked failed, its ticket is left open, and the next ticket
  runs.
- No escalation and no Documenter leg; the handler raises no doc-failure
  flag.
- When the branch is ahead of the current branch, one review leg runs (one
  iteration, the bag's review model, the documentation review prompt),
  reporting under the `reviewer` role with the branch and no ticket.
- The handler returns the shared branch with the completed tickets, so the
  merger closes only those.

Documentation prompts (requirements; wording is the implementation's)

- Implement prompt: work exactly one ticket on the shared branch; earlier
  commits on the branch are other tickets' finished work and stay; follow
  the doc conventions and vocabulary; when the docs already satisfy the
  ticket, record that finding in the ticket file and commit it; never close
  the ticket (the merger does); signal completion as the other prompts do.
- Review prompt: review the whole branch diff; check every claim against the
  code, each ticket's acceptance criteria, and the doc conventions; fix what
  is wrong in place and commit; no test or coding-standard checks.
- Both adapt the existing implement and review prompts.

Orchestrator structure

- The table loading and validation, the selection, the guard and the two
  handlers live in a module beside the orchestrator entry, with the agent
  runs injected as callbacks, following the doc-maintenance module. The
  entry script keeps the wiring: argument parsing, start-up checks, the
  cycle loop, merge and reconcile.

Release path cutover

- `/to-sandcastle` is rewritten as a thin wrapper: it passes its arguments to
  `kastellan tracker release`, relays the report, and invokes the commit
  skill scoped to the tickets the report marks `released`; with none
  released it skips the commit. With no argument it relays the CLI's
  releasable listing and asks which to release. It edits no ticket itself.
  The report's one remaining next step stays `npm run sandcastle`.
- The skill source and its installed copy change together, in the same
  commit, as the repo's skill-authoring rule requires.
- Publishing status reverts to stock: tickets are published at
  `ready-for-agent`, meaning fully specified, and wait for the label. The
  repo's hand-written publishing-status rule and the tracker doc's
  publishing and AFK-loop sections are rewritten to say so. The
  release-commit rule stays.
- The `Type: task` requirement is removed from the tracker doc. `Type:`
  lines are written only for documentation tickets and wayfinder tickets.
- The Documenter and Reconciler keep filing doc-upkeep tickets, now
  published under the stock status and without the label; their prompts and
  the doc-maintenance doc are updated. They stay `task` work.
- The merger keeps closing tickets by setting `Status: done`; it does not
  remove the label.
- The cutover (orchestrator on the work list, plan prompt, skill, docs)
  lands as one change. No ticket is in flight under the old gate; anything
  published before the cutover is released afterwards with the release
  command.

Vocabulary

- **Pipeline**, **documentation ticket**, **path** and **work list** are
  defined in the agent docs, not in the root glossary. **Documenter** stays
  the per-branch doc leg.

## Testing Decisions

A good test here asserts on what the orchestrator does as seen from outside:
which agent runs were started, in what order, on which branch and with which
role, model and prompt arguments; which tickets are reported for closing;
and for the entry script, its exit code and messages. No test asserts on
internal helper structure.

Two seams (confirmed with the user):

1. **The pipelines module through a driver script**, with the scripted fake
   Sandcastle and a temporary git repo — prior art: the doc-maintenance
   module's tests. Covers table validation and each refusal, selection and
   unknown names, the guard, the `task` handler's unchanged behaviour
   (escalation, review gating, Documenter, flags), and the `documentation`
   handler (serial order, shared branch, one review, no escalation, failed
   leg does not stop the rest, completed tickets only, iteration budget and
   models taken from the bag).
2. **The real orchestrator entry run in a fixture repo**, only for paths
   that start no agent: each start-up refusal (malformed table, bag schema
   failure, drift in both directions, unknown `--pipelines` name, dirty
   tree) and the clean exit on an empty work list. This seam is new; it
   exists to catch wiring mistakes the module tests cannot see.

The `/to-sandcastle` skill is a prompt and is covered by the existing skill
lint only. The repo's strict typecheck covers the orchestrator files.

## Out of Scope

- Everything in the kastellan half.
- Moving the planner, merger and reconciler models into the table.
- A generic concurrency setting; staged or sequential pipeline runs; any
  richer `--pipelines` grammar.
- Path selection by an agent inside a pipeline.
- An autonomous research pipeline.
- Automated sources of documentation tickets: `/to-tickets` emitting typed
  tickets, and migrating doc-upkeep to `Type: documentation`.
- The dogfooding structure that isolates a running loop from its own merges
  (see Further Notes).

## Further Notes

Points this spec settles that the decision tickets did not grill; each is a
small inference and the first place to look if review disagrees:

- The `task` bag's exact items. The table contract says both handlers
  declare a bag; this spec gives `task` leg objects for implement (model,
  iteration budget), escalation (model), review (model) and document
  (model), mirroring the `documentation` bag.
- The shared documentation branch has one fixed name, reused cycle after
  cycle once merged and deleted.
- The planner does not emit a type; the orchestrator reads it from the
  work-list entry.
- A guard refusal stops the whole run, not only the cycle.
- A documentation ticket is "completed" by its leg adding commits. If a
  cycle dies after such a commit and before the merge, the ticket is planned
  again next cycle on a branch that already holds its work; the implement
  prompt's "already satisfied" rule then produces the closing commit.
- The merger leaves the label on closed tickets.
- Doc-upkeep tickets keep their `Type: task` line or lose it, at the
  implementer's choice: both mean `task`.

Dogfooding hazard: this half rewrites files a running loop reads. The
orchestrator entry is loaded once per run, but prompt files are read on
every cycle, so a run that merges the new plan prompt would pair it with the
old orchestrator still in memory. The tickets of this half should not be
released to the loop until the loop runs from a copy its own merges cannot
touch (a separate effort, agreed 2026-12-13), or the cutover ticket is
applied by hand.
