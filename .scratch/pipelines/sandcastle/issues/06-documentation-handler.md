# 06: The `documentation` handler

**What to build:** The package ships a `documentation` handler, so a
hand-written documentation ticket (`Type: documentation`) can be worked by
the loop. All documentation tickets of a cycle run one after another in one
sandbox on one shared branch, each seeing the commits of the ones before
it, and the branch then gets one review with a documentation-specific
prompt. There is no escalation and no Documenter leg. A ticket whose docs
are already correct ends with a finding recorded in the ticket file and
committed; a leg that commits nothing is a failure, and the tickets after it
still run. Only tickets whose leg committed are closed at merge. See the
spec's "`documentation` handler", "Pipeline table" and "Prompts shipped in
the release" decisions and user stories 13 and 49 to 63.

**Blocked by:** 04

**Status:** done

**Type:** task

- [ ] The package source holds a `documentation` handler with a settings
      schema: `implement: { model, maxIterations }` and `review: { model }`,
      all required.
- [ ] It declares two legs (implement, review), each with a default prompt
      shipped in the package's packed file set.
- [ ] The implement prompt says: work exactly one ticket on the shared
      branch; earlier commits on the branch are other tickets' finished work
      and stay; follow the doc conventions and vocabulary; when the docs
      already satisfy the ticket, record that finding in the ticket file and
      commit it; never close the ticket; signal completion as the other
      prompts do.
- [ ] The review prompt says: review the whole branch diff; check every
      claim against the code, each ticket's acceptance criteria and the doc
      conventions; fix what is wrong in place and commit; no test or
      coding-standard checks.
- [ ] One sandbox on one shared branch per cycle, with a fixed name owned by
      the handler; the planner's branch names are ignored for these tickets;
      no second sandbox is ever open on that branch.
- [ ] Tickets run serially in plan order. Each implement leg uses the
      configured model and iteration budget and reports under the
      `implementer` role with its ticket.
- [ ] A leg that adds commits completes its ticket. A leg that throws or
      adds no commit is marked failed, its ticket is left open, and the next
      ticket runs.
- [ ] No escalated attempt and no Documenter run are ever started, and the
      handler raises no doc-failure flag.
- [ ] When the shared branch is ahead of the current branch, one review run
      follows (one iteration, the review model), reporting under the
      `reviewer` role with the branch and no ticket.
- [ ] The handler returns the shared branch with only the completed tickets
      to close.
- [ ] Tests at the loop's start function, with the fake Sandcastle, cover:
      serial order on the shared branch; one review after all tickets; a
      no-commit leg and a throwing leg each failing their ticket without
      stopping the rest; only completed tickets reaching the merger; no
      review when nothing was committed; models and budget taken from the
      table; the documentation branch running in the same cycle as another
      pipeline's branch, and the reconciler gate opening when both touched
      the same doc file.
- [ ] Nothing in the project's sandcastle directory (`.sandcastle/`), the
      `/to-sandcastle` skill or the agent docs (`docs/agents/`) is added,
      edited or removed.
- [ ] The package typechecks strict and the full test suite passes.

## Comments

Completed by Sandcastle.
