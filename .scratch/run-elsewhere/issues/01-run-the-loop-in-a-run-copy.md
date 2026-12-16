# 01: Run the loop in a run copy and land the result

**What to build:** A project wraps its loop's start in the new launcher
function in its thin entry. With no run directory set, the wrapped loop runs
in place exactly as today. With a run directory given by the `--run-dir` flag
or the `KASTELLAN_RUN_DIR` process environment variable, the launcher creates
or refreshes a clone of the main repo there, runs the wrapped loop with that
clone as working directory, pushes the loop's commits to the result branch
`kastellan/run/<source branch>` in the main repo and lands it into the source
branch. This is the tracer: the happy path end to end, for a loop that
returns normally. See the spec's "Shape", "Start of a run" steps 1, 2, 8 and
11, "End of a run" steps 1 and 3, and user stories 1 to 4, 6, 12, 13, 16, 17,
34 to 36, 41 and 44 (`../spec.md`). Terms are defined at the top of the spec.

**Blocked by:** None (can start immediately)

**Status:** done
**Labels:** Sandcastle

- [ ] The kastellan package exports the launcher function. It takes the
      function that starts the loop and returns what that function returns.
- [ ] With no run directory set, the wrapped function is called in the main
      repo, nothing is printed that is not printed today, and no branch is
      created or pushed.
- [ ] With a run directory set, one clearly visible line on standard output,
      printed before anything else the launcher does, says the loop runs
      elsewhere and gives the absolute path of the run directory and the
      source branch.
- [ ] The flag takes precedence over the process environment variable. A
      relative run directory resolves against the main repo root.
- [ ] A missing run copy is created by cloning the main repo. An existing one
      is fetched, put on a local branch named as the source branch and
      hard-reset to the source branch's tip. Untracked and ignored files in
      the run copy survive the refresh.
- [ ] The wrapped function runs with the run copy as the process's working
      directory. It sees neither `--run-dir <dir>` in the process arguments
      nor `KASTELLAN_RUN_DIR` in the environment; every other argument reaches
      it unchanged.
- [ ] After the wrapped function returns, the commits it made in the run copy
      are on the result branch in the main repo, replacing what that branch
      held.
- [ ] The result branch is then merged into the source branch in the main
      repo: by fast-forward when the source branch did not move during the
      run, with a merge commit when it did.
- [ ] When the wrapped function made no commit, nothing is pushed and nothing
      is landed.
- [ ] The run is refused, before the run copy is touched, when the main repo
      is on a detached HEAD, when the run directory is inside the main repo,
      and when the run directory is a non-empty directory that is not a clone
      whose origin is this main repo. Each message names the reason.
- [ ] The loop's start function, the handlers and the prompts are not
      modified.
- [ ] The thin-entry fixture wraps its loop start in the launcher, and the
      check that it has no logic still passes.
- [ ] Tests start a fixture entry from the command line in a throwaway
      fixture: a small git repository as main repo, a temporary run
      directory, and a scripted fake loop wrapped in the launcher. They
      assert on the main repo's branches and commits, the run copy's files
      and the output. No test runs the launcher against this repo.
- [ ] The release notes mention the new launcher under "Unreleased", not as a
      breaking change.

## Comments

Completed by Sandcastle.
