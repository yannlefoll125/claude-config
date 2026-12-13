# 01: Move the `task` pipeline behind a handler

**What to build:** Prefactor, no behaviour change. Today the orchestrator
entry holds the whole execute-and-review recipe inline. After this ticket
that recipe is the `task` handler in a pipelines module beside the entry,
following the doc-maintenance module: the handler receives the planned
tickets and its settings, starts its agent runs through injected callbacks,
and returns the branches it completed, the tickets to close on each, and any
doc-failure flags. A registry maps pipeline names to handlers and holds one
entry, `task`. The entry script keeps the wiring: the cycle loop, the
planner, merge and reconcile, now fed from what the handler returns. The
loop behaves exactly as before: one sandbox and branch per ticket, tickets in
parallel, fast attempt then escalation when nothing was committed and the
branch is not ahead, review when the branch is ahead, then the Documenter
leg. See the spec's "Orchestrator structure" and "`task` handler" decisions
and user stories 23 and 24.

**Blocked by:** None (can start immediately)

**Status:** ready-for-human

**Type:** task

- [ ] The execute-and-review recipe lives in a pipelines module as the `task`
      handler, with agent runs injected; the entry script contains no leg
      logic of its own.
- [ ] A registry maps `task` to that handler, shaped so a second handler can
      be added without touching the first.
- [ ] The handler returns completed branches, the tickets to close on each,
      and doc-failure flags; the merger and the reconciler gate receive the
      same inputs as before.
- [ ] Models and the iteration budget are passed to the handler as settings
      (still sourced from the entry's constants in this ticket).
- [ ] New tests drive the module through a driver script with the scripted
      fake Sandcastle and a temporary git repo, asserting on the runs started
      (order, branch, role, model, prompt arguments): fast attempt only;
      escalation after an empty or failed fast attempt; no escalation when
      the branch is already ahead; review and Documenter only when the
      branch is ahead; one ticket failing does not cancel the others;
      doc-failure flags raised as today.
- [ ] The repo's strict typecheck covers the new module and the full test
      suite passes.
