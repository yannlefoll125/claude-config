# 05: Results that could not land: fallbacks, land, discard and the guard

**What to build:** When the automatic landing cannot finish, the result waits
on its branch, the user is told, and two commands finish the job by hand: one
lands the waiting result, one discards it. A new run is refused while a
result is waiting, so finished work is never redone or overwritten silently.
See the spec's "End of a run" step 3, "Land and discard by hand", "Start of a
run" step 5 and user stories 18 to 24 (`../spec.md`).

**Blocked by:** 04

**Status:** done
**Labels:** Sandcastle

- [ ] A landing that hits a merge conflict leaves the merge in progress in
      the main repo for the user to resolve.
- [ ] A landing that git refuses because uncommitted changes in the main repo
      overlap the result leaves the main repo's working tree as it was.
- [ ] When the main repo is no longer on the source branch at the end of the
      run, nothing is merged and the main repo is not touched.
- [ ] In each of these three cases the launcher says the result is waiting on
      its branch and names the land command, and the process ends with a
      non-zero status.
- [ ] `kastellan run land`, typed in the main repo, prints the stored outcome
      report when the run copy has one, then lands the result branch of the
      current branch by the same rule as the end of a run: fast-forward, else
      merge commit, stop on conflict.
- [ ] `kastellan run discard` deletes the result branch of the current branch
      in the main repo.
- [ ] Both commands say so and change nothing when there is no waiting
      result.
- [ ] Starting a run while the result branch holds commits that are not in
      the source branch is refused before the run copy is touched; the
      message names the land and discard commands.
- [ ] A result branch that is fully contained in the source branch does not
      trip the guard, and is not deleted after a landing.
- [ ] The command-line usage text lists the two commands.

## Comments

Completed by Sandcastle.
