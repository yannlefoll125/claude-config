# 02: The loop in the package: one cycle with registered handlers

**What to build:** The kastellan package gains the loop as one self-contained
unit with a start function. Given the handlers a project registers and the
options that depend on the project (sandbox provider, worktree set-up, the
planner, merger and reconciler models, the cycle cap), it runs the whole
cycle: start-up guards and housekeeping, one work-list snapshot, the planner,
the guard on the plan, dispatch of the planned tickets to their handlers by
type, the merge and the reconcile. A **handler** is a name, an optional
settings schema and a run function; it receives its planned tickets and the
means to start instrumented runs and sandboxes, and returns the branches it
completed with the tickets to close on each, plus any doc-failure flags.

In this ticket the pipelines are exactly the registered handlers: there is
no pipeline table yet, no settings are handed over and no prompt is resolved
for a handler (tickets 03 and 04). No shipped handler exists yet either
(tickets 05 and 06), so the loop is exercised with stub handlers registered
by the tests. The loop's own three prompts (plan, merge, reconcile) ship
inside the package and are resolved from the package's own location. The
plan prompt is new: it plans only work-list tickets and lists nothing
itself.

Nothing here replaces the present orchestrator, which keeps running the loop
that builds this effort. See the spec's "Where the code lives", "The entry",
"Handler interface", "Start-up", "Cycle" and "Prompts shipped in the release"
decisions, the first Testing seam, and user stories 1 to 6, 10 to 12, 14 to
16, 18, 34, 36 to 45 and 65.

**Blocked by:** 01

**Status:** done

**Type:** task

- [ ] The package source holds a loop start function taking the registered
      handlers, the sandbox provider, the worktree set-up (install hook and
      the list of files copied into a worktree), the planner, merger and
      reconciler models, and the cycle cap (default 100). The Sandcastle
      module it drives can be replaced by a caller, which is how tests pass
      the fake; by default runs are instrumented as the drop-in module does
      today.
- [ ] A handler is a name, an optional settings schema and a run function.
      Registering something without that shape refuses to start, naming it.
- [ ] Start-up refuses on a dirty tree, naming the dirt, with a non-zero
      exit and before any agent runs; a leftover audit log alone is
      committed, not refused.
- [ ] Each cycle removes stale work branches and their worktrees as the
      present orchestrator does, and advances the cycle shown on the
      dashboard; the audit log is committed when the run ends.
- [ ] Each cycle takes one snapshot through the package's own queries: the
      work list for the registered handler names, and the open-ticket set.
      The context set is the open tickets minus the work list.
- [ ] With an empty work list the run ends cleanly and no planner run is
      started.
- [ ] The planner receives the work list and the context set as prompt
      arguments, each ticket rendered as its path followed by its content,
      plus the selected pipeline names.
- [ ] The shipped plan prompt says: plan only work-list tickets; explicit
      blockers are already applied; infer further edges among work-list
      tickets and from context tickets; the all-blocked fallback may override
      inferred edges only and picks only from the work list. It keeps the
      deterministic branch-name rule and the plan's shape (id, title,
      branch), and contains no shell listing of tickets and no status or
      type rules.
- [ ] A plan naming an id outside the snapshot's work list stops the whole
      run with a non-zero exit, naming the id; no handler is started.
- [ ] Planned tickets are grouped by the type on their work-list entry and
      handed to the handler of that name together with the planner's title
      and branch. Handlers run concurrently; one throwing does not cancel
      the others.
- [ ] A handler's run function receives a context giving instrumented `run`
      and `createSandbox`, the sandbox provider, the worktree set-up and the
      branch-ahead check, and returns the branches it completed with the
      tickets to close on each, plus any doc-failure flags.
- [ ] The merger run receives every completed branch that is ahead of the
      current branch and the tickets to close on them, with the shipped
      merge prompt; with no such branch the cycle moves on without a merge.
- [ ] The reconciler gate receives every merged branch and every
      doc-failure flag; the reconciler leg and its backstop come from the
      package's doc-maintenance logic.
- [ ] Planner, merger and reconciler runs are never concurrent with each
      other.
- [ ] The plan, merge and reconcile prompts are files in the package's
      packed file set and reach Sandcastle as absolute paths. The merge
      prompt closes a ticket by setting `Status: done` and leaves its labels
      alone. The reconcile prompt files doc-upkeep tickets at the stock
      publishing status with no `Type:` line requirement.
- [ ] The package declares as its own dependencies whatever the loop
      imports.
- [ ] The scripted fake Sandcastle can make a scripted run commit on its
      branch in the test's temporary git repo, and records the options each
      run was started with.
- [ ] Tests drive the start function, imported from the package source by
      path, through a driver script in a temporary git repo holding a
      fixture tracker tree, with stub handlers. They cover: the dirty-tree
      refusal and the audit-log exception; the malformed-handler refusal;
      the empty work list; what the planner receives; the guard; dispatch by
      type with title and branch; one handler failing while another
      completes; what the merger and the reconciler gate receive; the cycle
      cap.
- [ ] Nothing in the project's sandcastle directory (`.sandcastle/`), the
      `/to-sandcastle` skill or the agent docs (`docs/agents/`) is added,
      edited or removed.
- [ ] The package typechecks strict and the full test suite passes.

## Comments

Completed by Sandcastle.
