# 01: Legs run focused tests, not the whole suite

**What to build:** An agent working a leg of the loop runs only the tests
that cover what it changed, and no longer runs the project's whole suite on
its own initiative. Today the shipped implement prompt says only "Make
commits and run tests", so each implementer plays safe and runs everything:
on this repo that is more than nine minutes per ticket for a change whose
own tests take seconds. The full suite stays the project's own gate, outside
the loop (here: the release gate). The decisions are in `../decisions.md`;
follow them.

While working this ticket, run only the tests that check the shipped
prompts and the package docs, plus any test you add. Do not run the whole
suite.

**Blocked by:** None (can start immediately)

**Status:** done
**Labels:** Sandcastle

- [ ] The shipped prompts of four legs carry the rule: `task` implement,
      `task` review, `task` document and `documentation` implement. The rule
      says: run only the tests that cover what you changed; do not run the
      whole suite.
- [ ] The rule states its one exception: when the ticket's own text asks
      for a full run, the ticket wins. The agent is given no other ground
      for running everything.
- [ ] The wording is generic: it names no test command, runner or path of
      any particular project, and adds no placeholder or setting.
- [ ] In the `task` review prompt, the instruction to run tests and type
      checking after a change is scoped by the same rule. Type checking
      stays.
- [ ] In the two doc-writing prompts (`task` document and `documentation`
      implement), the rule reads: run only tests that check the docs you
      changed, if any exist; never the whole suite.
- [ ] The `documentation` review prompt still says "Do not run tests" and is
      otherwise unchanged.
- [ ] The `task` implement and `task` review prompts require the commit
      message to name the tests that were run (the filter or the test
      files).
- [ ] The plan, merge and reconcile prompts are unchanged.
- [ ] A test asserts that each of the four prompts carries the rule and its
      exception, and that the `documentation` review prompt still says "Do
      not run tests". It reads the prompts as shipped in the package source.
- [ ] The release notes list the change under "Unreleased", "Changed": legs
      run focused tests and no longer the whole suite, so a project that
      relied on the loop for full runs must gate elsewhere. It is not listed
      as a breaking change. The package version is not changed.
- [ ] The package README says, where it describes the legs or their
      prompts, that legs run focused tests and that the full suite is the
      project's own gate.

## Comments

Completed by Sandcastle.
