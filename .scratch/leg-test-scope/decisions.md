# Test scope per leg in the loop — decisions

Grilling of 2026-12-15. Trigger: the loop run of `test-progress` ticket 01. The implementer
had the change written and its 12 focused tests green 24 seconds after starting, then spent
9 min 24 s on one full suite run (340 tests) before committing. Reviewer, documenter and merger
took about 10 seconds each. The implementers of the four `kastellan-init-loop` tickets did the
same. Nothing asks for it: the shipped implement prompt says only "Make commits and run tests".

1. **Implement leg scope**: the implement leg runs only the tests that cover what the ticket
   changed. It is told not to run the whole suite.
2. **Who picks the focused tests**: the agent's own judgment (the test files it touched or that
   exercise the code it touched). No computed mapping from source files to tests.
3. **Where the full run lives**: not in the loop. The release gate is the safety net for now.
   The user's reasoning: with a long suite you never rerun everything per commit; you rerun
   per feature.
   - Accepted consequence: a change that never goes through a kastellan release (installer,
     skills, hooks, the suite runner) reaches `master` with only its focused tests run. A
     broken distant test shows up at the next release gate or the next hand-run `npm test`.
4. **Who runs the full run in the loop**: dropped; moot after decision 3.
5. **How legs learn what to run**: generic wording in the shipped prompts only. No test
   command setting, no new placeholder. A project can add specifics in its own instruction
   file.
6. **Review leg**: same rule as implement. When it changes something, it runs type checking
   and only the tests covering that change, never the whole suite.
7. **Documentation legs**: the two doc-writing legs (`documentation` implement and the `task`
   pipeline's document leg) get the same focused rule: run only tests that check the docs they
   changed, if any exist; never the whole suite. The `documentation` review prompt keeps its
   existing "Do not run tests".
8. **Exceptions**: the rule is flat, with exactly one exception: a ticket whose own text asks
   for a full run. The agent never decides on its own to run everything.
9. **Reporting**: the implement and review prompts require the commit message to name the
   tests that were run (the filter or the test files), so "tests pass" is never read as a
   full-suite result.
10. **Shipping**: the four shipped prompts are edited (`task` implement, `task` review, `task`
    document, `documentation` implement); a "Changed" entry goes under "Unreleased" in the
    release notes, not as a breaking change; the README gets one sentence saying legs run
    focused tests and the full suite is the project's own gate; one test asserts that each of
    the four prompts carries the rule and that the `documentation` review prompt still says
    "Do not run tests".

Not decided here, noted for later: making the suite itself faster (parallel runner, worktrees
off `/mnt/d`). The change reaches the loop only when the kastellan pin advances.
