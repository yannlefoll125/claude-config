# 03: The run copy gets its environment file and its dependencies

**What to build:** Before the loop starts in the run copy, the launcher makes
the copy able to run it: it copies the main repo's loop environment file into
the copy, installs dependencies there when needed, and tells the user about
uncommitted changes in the main repo that the run will not see. See the
spec's "Start of a run" steps 6, 7, 9 and 10 and user stories 5 and 7 to 11
(`../spec.md`).

**Blocked by:** 01

**Status:** done
**Labels:** Sandcastle

- [ ] At every run elsewhere, the main repo's `.sandcastle/.env` is copied
      over the run copy's, so an edit in the main repo reaches the next run.
- [ ] When the main repo has no `.sandcastle/.env`, the run stops with a
      message naming the missing file, before the run copy is created or
      changed and before the wrapped loop is called.
- [ ] A variable left blank in the environment file is not filled in by the
      launcher: the copy is byte for byte the main repo's file.
- [ ] A clean dependency install runs in the run copy when the copy has no
      installed dependencies, and when its lockfile differs from the one
      recorded at the previous install. Otherwise no install runs.
- [ ] The record of the last installed lockfile is an untracked file in the
      run copy and does not make the copy's tree dirty.
- [ ] A failed install stops the run with the failed command named; the
      wrapped loop is not called.
- [ ] When the main repo has uncommitted changes, the launcher lists them,
      says the run uses the last commit of the source branch, and proceeds.
      With a clean main repo no such warning is printed.
- [ ] Tests keep dependency installs offline, on a dependency-free fixture
      package, as the release script tests do.

## Comments

Completed by Sandcastle.
