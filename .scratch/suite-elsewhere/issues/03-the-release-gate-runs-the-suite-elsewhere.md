# 03: The release gate runs the suite elsewhere

**What to build:** When a maintainer cuts a kastellan release on a machine
with a run directory set, and the gate has no report to reuse, the release
runs the suite in the run copy through the standalone command of ticket 02,
without reinstalling dependencies in the main repo, then passes the gate by
its existing reuse rule on the imported report. The release stays one
command. With no run directory set it behaves exactly as today. See the
spec's "This repo: the release gate" and "Documentation", and user stories 13
to 24 (`../spec.md`).

**Blocked by:** 02

**Status:** done
**Labels:** Sandcastle

- [ ] With a run directory set and no reusable report, the release says it
      runs the suite elsewhere and where, runs no dependency install in the
      main repo, runs the full suite in the run copy, and completes.
- [ ] The release passes the gate only by the existing reuse rule: after the
      run elsewhere it looks again for a full, unfiltered, green line of
      exactly the current commit, clean at start and end, in the main repo's
      history, and is refused when it finds none.
- [ ] A report imported earlier for the same commit is reused without running
      the suite again.
- [ ] When a reused line carries the run-directory field, the "reused" message
      says where the run happened. A line without the field gives today's
      message.
- [ ] When the suite fails elsewhere the release is refused, the message says
      the suite failed, and the tree is unchanged.
- [ ] When the run copy cannot be used (held lock, failed refresh or install)
      the release is refused with the tree unchanged; the message names the
      reason and says the run-directory setting can be taken away to run the
      gate in place. It does not fall back to the in-place gate.
- [ ] With no run directory set, the gate installs and runs the suite in the
      main repo as today, and every existing gate test passes unchanged.
- [ ] The checks after the gate (commit moved, tree dirty) are unchanged.
- [ ] There is no flag to force either path.
- [ ] The pin how-to in the project instruction file describes the gate with
      a run directory set, the standalone command, the added report field and
      how to run the gate in place.
- [ ] Tests run in the release script's fixture project; no test runs a
      release against this repo or needs the network.

Done on branch sandcastle/suite-elsewhere-03: release.mjs runs scripts/test-elsewhere when a run dir is set and no report is reusable, then re-applies the reuse rule; 125 = run copy unusable, other non-zero = suite failed; reuse message names runDir; docs updated in .claude/CLAUDE.md; 5 new tests in tests/release.sh.

## Comments

Completed by Sandcastle.
