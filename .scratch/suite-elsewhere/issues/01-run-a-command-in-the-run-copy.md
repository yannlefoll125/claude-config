# 01: Run a command in the run copy

**What to build:** From the main repo, a user runs any command in the run
copy at the current commit with `kastellan run exec -- <command...>`, and asks
which run directory is set with `kastellan run dir`. The exec reuses the loop
launcher's start of a run (lock, rescue, refresh, dependency install) and
shares that code with the launcher; it does not copy it. It pushes nothing
and lands nothing. The loop launcher's own behaviour does not change. See the
spec's "Kastellan: run a command in the run copy" and user stories 25 to 34
(`../spec.md`); terms come from `../../run-elsewhere/spec.md`.

**Blocked by:** None (can start immediately)

**Status:** done
**Labels:** Sandcastle

- [ ] `kastellan run dir` prints the resolved run directory as an absolute
      path and exits zero. With none set it prints nothing and exits
      non-zero. It honours the `--run-dir` flag, the process environment and
      the settings file, in that order of precedence.
- [ ] `kastellan run exec -- <command...>` runs the command with the run copy
      as working directory, attached to the terminal, after the copy was
      created or refreshed to the source branch's tip. The command does not
      see the run-directory variable in its environment.
- [ ] A line on standard output, printed first, says the command runs
      elsewhere and gives the absolute run directory and the source branch.
- [ ] The exit status is the command's own, and the command's arguments reach
      it unchanged.
- [ ] With no run directory set, exec is refused with a message saying so; the
      command is not run in place.
- [ ] One reserved exit status means the command was not run: no run
      directory, detached HEAD, run directory inside the main repo, foreign
      directory, held lock, failed refresh or failed install. The reason is
      on standard error. The usage text and the release notes name that
      status.
- [ ] Exec holds the run directory's lock for its whole duration and releases
      it on every way out. It is refused while a loop or another exec holds
      it, and takes over a lock whose process is gone. A loop start, `run
      land` and `run discard` are refused while an exec holds it.
- [ ] Commits a killed loop launcher left stranded in the run copy are pushed
      to the result branch before the reset, and exec then continues and runs
      the command.
- [ ] A result waiting to be landed does not refuse exec.
- [ ] Untracked and ignored files of the run copy survive. Dependencies are
      installed only when the copy has none or its lockfile changed since the
      last install.
- [ ] The loop environment file is copied into the run copy when the main
      repo has one; its absence does not stop exec.
- [ ] Uncommitted changes in the main repo are listed and exec proceeds.
- [ ] After exec, the main repo has no new branch and no new commit, and no
      outcome report was written.
- [ ] An interrupt received by exec reaches the command, and the lock is
      released.
- [ ] Every existing run-elsewhere test still passes, unchanged.
- [ ] Tests drive both commands from the command line in the run-elsewhere
      fixture.
- [ ] The release notes mention the two commands under "Unreleased", not as a
      breaking change.

## Comments

Completed by Sandcastle.
