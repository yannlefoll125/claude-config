# 04: The gate reuses a full green test report

**What to build:** When the test report history proves a full, unfiltered,
green run of exactly the current commit, the release command does not run
the suite again: it says so, naming the commit and the time of that run,
and goes on. Without such proof it runs the suite as before. Reuse is never
weaker than running the suite now. See the spec's "Sequence" (step 3) and
"Test report" decisions and user stories 13, 15, 28, 29 and 33
(`../spec.md`).

**Blocked by:** 01, 02

**Status:** done
**Labels:** Sandcastle

- [ ] The gate accepts a record only when all of this holds: the filter is
      empty; no test failed and at least one passed; the start commit and
      the end commit are both the current commit; the tree was clean at the
      start and at the end.
- [ ] The commit match is exact. A commit that touches only tracker files
      or the audit log still invalidates earlier reports; there is no list
      of exempt paths.
- [ ] With a qualifying record the suite is not run, and the output says
      the gate is reused, with the commit and the time of the run. When
      several records qualify, the newest is named.
- [ ] Without one the suite runs as in ticket 02, and the output says so.
      The script trusts the exit code of that run and does not read back
      the record it leaves.
- [ ] A history file that is missing, empty or has unreadable lines gives
      no proof: unreadable lines are skipped, never fatal, and a good
      record beside them still counts.
- [ ] There is still no option that skips the gate, and none that forces a
      fresh run.
- [ ] The pin how-to in the project instruction file says that every suite
      run leaves a report and that the release reuses a full green one of
      the current commit.
- [ ] Tests, in the fixture project of ticket 02, place records in the
      fixture's history file and tell a reused gate from a rerun by a mark
      the fixture's test script leaves: a qualifying record (suite not run,
      release succeeds); and one case for each way of not qualifying, each
      of which must make the suite run: another commit, a filter, a
      failure, zero passed, a dirty tree at the start, a dirty tree at the
      end, start and end commits that differ, a missing file, an unreadable
      line with no good record.
- [ ] The record format and the history location are the ones ticket 01
      delivered; this ticket changes neither.
- [ ] This ticket cuts and pins no release and does not change the package
      version.
- [ ] The full suite passes.

## Comments

Completed by Sandcastle.
