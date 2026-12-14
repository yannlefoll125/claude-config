# 05: The `task` handler

**What to build:** The package ships a `task` handler: the recipe the
present orchestrator runs for every ticket, behind the handler interface,
with its models and iteration budget read from the pipeline table and its
three prompts (implement, review, document) shipped in the package. Worked
through the package's loop, a `task` ticket gets exactly what it gets today:
its own sandbox and branch, a fast implement attempt, an escalated attempt
when the first produced nothing and the branch is not ahead, a review when
the branch is ahead, then the Documenter leg. Tickets run in parallel.
Escalation is a path inside the implement leg, not a leg of its own, so it
uses the implement prompt. See the spec's "`task` handler", "Pipeline
table" and "Prompts shipped in the release" decisions and user stories 13,
23 and 45 to 48.

**Blocked by:** 04

**Status:** done

**Type:** task

- [ ] The package source holds a `task` handler with a settings schema:
      `implement: { model, escalationModel, maxIterations }`,
      `review: { model }`, `document: { model }`, all required.
- [ ] It declares three legs (implement, review, document), each with a
      default prompt shipped in the package's packed file set. The prompts
      are carried over from the present ones; the review prompt keeps
      pointing at the project's coding standards file in the project's
      sandcastle directory; the document prompt files doc-upkeep tickets at
      the stock publishing status with no `Type:` line requirement.
- [ ] One sandbox and one branch per ticket, the branch being the planner's;
      tickets run in parallel; each sandbox is closed whatever happens.
- [ ] The implement leg runs with the configured model and iteration budget
      and reports under the `implementer` role with its ticket.
- [ ] When the fast attempt throws or commits nothing and the branch is not
      ahead of the current branch, the fast leg is marked failed and an
      escalated attempt runs with the escalation model and the same prompt,
      linked to the leg it replaces. When the branch is already ahead, no
      escalation happens.
- [ ] When the branch is ahead, one review run (one iteration, the review
      model, `reviewer` role) and then the Documenter leg (one iteration,
      the document model, `documenter` role, the package's doc-maintenance
      logic) run in the same sandbox. A failed doc pass raises a
      doc-failure flag and never blocks the branch.
- [ ] The handler returns each branch with its ticket to close, and the
      flags. An untyped ticket reaches it as `task` through the work list.
- [ ] Tests at the loop's start function, with the fake Sandcastle, cover:
      the plain path; escalation after no commit; escalation after a throw;
      no escalation when the branch is already ahead; review and Documenter
      only when ahead; a doc-pass failure flag reaching the reconciler gate;
      two tickets on two branches; models, iteration budget and prompts
      taken from the table.
- [ ] Nothing in the project's sandcastle directory (`.sandcastle/`), the
      `/to-sandcastle` skill or the agent docs (`docs/agents/`) is added,
      edited or removed.
- [ ] The package typechecks strict and the full test suite passes.

## Comments

Completed by Sandcastle.
