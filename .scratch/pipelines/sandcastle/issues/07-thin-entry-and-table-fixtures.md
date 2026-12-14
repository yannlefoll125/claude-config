# 07: Thin entry and this repo's pipeline table, as fixtures

**What to build:** Everything the switch will copy into place exists
beforehand and is checked. The package exports the loop's start function,
the handler type and the two shipped handlers by name. A consumer fixture
holds the **thin entry** this repo will run: it registers the `task` and
`documentation` handlers, leaves the pipeline table at its standard
location, and supplies this repo's sandbox provider, worktree set-up,
planner, merger and reconciler models and cycle cap, with no logic of its
own. A second fixture holds this repo's pipeline table. Neither is put in
the project's sandcastle directory by this ticket: that is the switch. See
the spec's "The entry", "Pipeline table" and "Building it through the loop"
decisions, the second Testing seam, and user stories 7 to 9, 11 to 13 and
68.

**Blocked by:** 05, 06

**Status:** done

**Type:** task

- [ ] The loop's start function, the handler type and the `task` and
      `documentation` handlers can be imported from the package by its
      scoped name. Which export path they sit under is the implementation's
      choice.
- [ ] The thin-entry fixture imports the package by name, registers the two
      shipped handlers, and passes this repo's present values: the sandbox
      provider, the install hook and the copy of the installed dependencies
      into each worktree, the three loop-role models and the cycle cap.
- [ ] The fixture contains no logic: no argument parsing, no checks, no
      loop.
- [ ] The fixture typechecks strict with the package name mapped to the
      source, alongside the existing consumer fixtures.
- [ ] The table fixture defines each model name once and reuses it through
      anchors. `task` carries the present fast model, escalation model and
      100 iterations; `documentation` carries the fast model on both legs
      and 20 iterations.
- [ ] A test starts the loop with the two shipped handlers and the table
      fixture on an empty work list and gets a clean exit with no refusal
      and no planner run.
- [ ] Nothing in the project's sandcastle directory (`.sandcastle/`), the
      `/to-sandcastle` skill or the agent docs (`docs/agents/`) is added,
      edited or removed.
- [ ] The package typechecks strict and the full test suite passes.

## Comments

Completed by Sandcastle.
