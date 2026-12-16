# Spec: Run the suite elsewhere

Status: ready-for-agent

Written 2026-12-16 from the grilling session of the same day. The ten
decisions, the measurement they rest on and four derived consequences are in
`.scratch/suite-elsewhere/decisions.md`; this spec references them as Q1 to
Q10 and does not restate their reasoning. It builds on the run-elsewhere
launcher (`.scratch/run-elsewhere/spec.md`, kastellan 0.8.0) and uses its
terms: main repo, run directory, run copy, source branch, result branch.

Two more terms:

- **Report line**: the record the suite runner appends to the test report
  history after every completed run.
- **Import**: appending to the main repo's history a report line that a suite
  run wrote in the run copy.

## Problem Statement

On the Windows machine the full test suite takes about twelve and a half
minutes, because the checkout is on a Windows drive that WSL reaches through a
slow mount. Measured on that machine, the same suite takes a little over three
minutes on the WSL native filesystem.

The full suite now runs in two situations only: by hand, and as the gate of
every kastellan release. So every release costs twelve minutes of waiting, and
a full run by hand is slow enough to be skipped.

The loop already runs in a run copy on the native filesystem. The suite cannot:
it runs where it is started, and the release gate only trusts a report found in
the main repo's own history.

## Solution

With a run directory set, the full suite can be run in the run copy, and the
report of that run counts in the main repo.

- A new command runs the suite elsewhere by hand: it tests the last commit in
  the run copy, shows the output as usual, and records the result in the main
  repo's history, marked with where it ran.
- The release gate does the same by itself when it has no report to reuse: it
  runs the suite in the run copy, not in the main repo, and then proceeds as
  for any reused report.
- Underneath, kastellan gains one generic command that runs any command in the
  run copy.

With no run directory set, everything behaves exactly as today.

## User Stories

1. As a user on a slow checkout, I want to run the full suite in the run copy
   with one command typed in the main repo, so that a full run takes three
   minutes, not twelve.
2. As a user, I want that command to show the suite's output live, as an
   in-place run does, so that I watch progress the same way.
3. As a user, I want that command to accept the suite runner's name filter, so
   that I can run part of the suite elsewhere too.
4. As a user, I want that command's exit status to be the suite's, so that
   scripts can tell green from red.
5. As a user with uncommitted changes, I want that command to refuse and tell
   me to commit or to run the suite in place, so that I never take a green
   result for the previous commit as a verdict on my changes.
6. As a user on a machine with no run directory set, I want that command to
   run the suite in place, so that one habit works on both machines.
7. As a user, I want `npm test` itself to keep running in place on the working
   tree, so that testing uncommitted work is unchanged.
8. As a user, I want the report line of a suite run elsewhere appended to the
   main repo's history, so that the main repo records every full run wherever
   it happened.
9. As a user, I want an imported line to say which run directory it ran in, so
   that the history stays honest about where each run happened.
10. As a user, I want red and filtered runs imported as well as green ones, so
    that the history shows a commit that failed elsewhere.
11. As a user, I want nothing imported when I interrupt the run, so that the
    history only holds completed runs, as today.
12. As a user, I want lines written before this feature to stay valid, so that
    old reports can still be reused.
13. As a maintainer cutting a release with a run directory set, I want the gate
    to run the suite in the run copy when it has no report to reuse, so that
    the release no longer waits twelve minutes.
14. As a maintainer, I want the release to stay one command, so that I have no
    step to remember before it.
15. As a maintainer, I want the gate to skip the dependency install in the main
    repo when the suite runs elsewhere, so that the other slow step on the
    mount is gone too.
16. As a maintainer, I want the suite elsewhere to run on dependencies
    installed from the lockfile, so that the gate still tests exactly what the
    lockfile says.
17. As a maintainer, I want the gate to say that it runs the suite elsewhere
    and where, so that I know which path the release took.
18. As a maintainer, I want the gate to reuse a report I produced earlier with
    the standalone command for the same commit, so that a suite run before the
    release is not repeated.
19. As a maintainer, I want the gate's "reused" message to say when the report
    was produced elsewhere, so that the release output is truthful.
20. As a maintainer, I want the release refused with the reason when the run
    copy cannot be used, so that it never silently falls back to twelve
    minutes on the mount.
21. As a maintainer, I want the release refused when the suite fails
    elsewhere, with nothing changed, so that a red gate stops a release as it
    does today.
22. As a maintainer, I want to run the gate in place on a machine that has a
    run directory by taking the setting away for that run, so that I can still
    test on the mount when I choose to.
23. As a maintainer, I want the release's checks after the gate unchanged, so
    that a commit or a dirty tree appearing during the gate still refuses.
24. As a maintainer on a machine with no run directory, I want the release to
    behave exactly as today, so that the Linux machine is unaffected.
25. As a user, I want a suite run elsewhere refused while the loop is running
    in the run copy, so that resetting the copy cannot wipe a working loop.
26. As a user, I want the loop refused while a suite run elsewhere holds the
    run copy, so that the two never share it.
27. As a user, I want commits a killed loop launcher left in the run copy
    pushed to the result branch before the copy is reset for a suite run, so
    that a test run never destroys committed work.
28. As a user, I want to run the suite elsewhere while a loop result is waiting
    to be landed, so that an unrelated pending merge does not block testing.
29. As a user, I want a line on standard output saying the command runs
    elsewhere and where, so that the mode is never a surprise.
30. As a user of kastellan in another project, I want a generic command that
    runs any command in the run copy at my current commit, so that I can run
    my own slow checks there.
31. As a user of kastellan, I want that command's exit status to be my
    command's, and a distinct status when it could not run my command at all,
    so that scripts can tell the two apart.
32. As a user of kastellan, I want a command that prints the resolved run
    directory, or reports that none is set, so that scripts can branch on it.
33. As a user of kastellan, I want the generic command refused with a clear
    message when no run directory is set, so that it never runs my command
    somewhere I did not expect.
34. As a user, I want the uncommitted files in the run copy that the loop
    relies on (logs, status, installed dependencies) to survive a suite run
    elsewhere, so that the two uses of the copy do not disturb each other.

## Implementation Decisions

### Kastellan: run a command in the run copy (Q6, Q7)

- Two commands are added beside the existing `run land` and `run discard`,
  working names `kastellan run exec -- <command...>` and `kastellan run dir`.
  Both are typed in the main repo and take the `--run-dir` flag.
- `run dir` prints the resolved run directory as an absolute path and exits
  zero; with none set it prints nothing and exits non-zero. It resolves through
  the function the launcher and the dashboard already share.
- `run exec` reuses the launcher's start of a run, with these differences:
  - No run directory set: refused. It never runs the command in place.
  - The waiting-result guard does not apply.
  - After a rescue of stranded commits it continues.
  - The loop environment file is copied into the run copy when the main repo
    has one; its absence does not stop the command.
  - Uncommitted changes in the main repo are listed, as the launcher does. A
    stricter policy is the caller's.
- Unchanged from the launcher: the run-location line on standard output, the
  refusals (detached HEAD, run directory inside the main repo, foreign
  directory), the lock held for the whole command and released on every way
  out, the refresh by hard reset to the source branch's tip that leaves
  untracked and ignored files alone, and the dependency install when the
  lockfile changed.
- The command runs with the run copy as working directory, attached to the
  terminal, with the caller's environment minus the run-directory variable. An
  interrupt is passed on to it.
- Nothing is pushed, nothing is landed and no outcome report is written.
- Exit status: the command's own. One reserved status, documented in the usage
  text and the release notes, means the command was not run (a refusal, a held
  lock, a failed refresh or install); the reason is on standard error.
- `run land` and `run discard` refuse while an exec holds the lock, as they do
  for a loop.
- The loop launcher's behaviour is not changed.

### This repo: the standalone suite-elsewhere command (Q1, Q2, Q3, Q8, Q9)

- A new npm script, working name `test:elsewhere`, takes the suite runner's
  optional name filter.
- No run directory set: it runs the suite in place, exactly as `npm test`.
- Run directory set:
  1. Refuse when the main repo has uncommitted changes. The message says the
     suite elsewhere only tests commits: commit first, or run the suite in
     place.
  2. Run the suite in the run copy through `run exec`.
  3. Import: every report line this run appended to the run copy's history is
     appended to the main repo's history, with one added field holding the
     absolute run directory. Lines already in the run copy's history before
     the run are not imported again.
  4. Exit with the suite's status. When `run exec` did not run the suite, pass
     on its message and its reserved status, and import nothing.
- `npm test` is not changed: it runs in place on the working tree.
- The report line keeps its schema version. The added field is optional; lines
  without it mean "ran where the history is".

### This repo: the release gate (Q3, Q4, Q5, Q10)

- The reuse rule is unchanged and stays the only way a release passes the
  gate: a full, unfiltered, green line of exactly the current commit, clean at
  start and end, in the main repo's history.
- When such a line exists, the gate reuses it as today. Its message adds where
  the run happened when the line carries the run-directory field.
- When none exists and no run directory is set, the gate runs the dependency
  install and the suite in the main repo, as today.
- When none exists and a run directory is set, the gate:
  1. says it runs the suite elsewhere, and where;
  2. runs no dependency install in the main repo;
  3. runs the standalone command with no filter;
  4. refuses the release, with nothing changed, when that command fails: the
     message distinguishes a suite that failed from a run copy that could not
     be used, and for the latter names the reason and says the setting can be
     taken away to run the gate in place;
  5. applies the reuse rule again and refuses when it still finds no line.
- The checks after the gate (commit moved, tree dirty) are unchanged.
- There is no flag to force either path.

### Source, not pinned release

- This repo's scripts reach the two kastellan commands through the source, as
  the dashboard script and the release script itself already do, not through
  the pinned release. The loop is the only thing ADR 0013 requires to run the
  pin. This replaces the fourth derived consequence in the decisions file: no
  release has to be cut and pinned before the scripts can use the commands.
- Other projects get the two commands with the next kastellan release. The
  release notes mention them under "Unreleased", not as a breaking change.

### Documentation

- The pin how-to in the project instruction file describes the gate as always
  installing and running the suite at the root. It is updated: what the gate
  does with a run directory set, the standalone command, the added field, and
  how to run the gate in place.

## Testing Decisions

- A good test here runs a command from the command line in a throwaway fixture
  and asserts on what a user can observe afterwards: exit status, output, the
  lines of a history file, where a command ran, the state of the run copy. It
  does not inspect how the result was reached.
- Three existing seams, agreed at the spec check; no new one.
  1. **`run exec` and `run dir`**, in the run-elsewhere fixture (a small git
     repository as main repo and a temporary run directory). Covered: the
     command runs in the run copy at the source tip; its exit status and
     arguments pass through; the reserved status on each refusal; the run
     location line; the lock, held by a loop, held by another exec, and stale;
     rescue then continue; no refusal on a waiting result; untracked files
     surviving; install only on lockfile change; no push, no landing; `run dir`
     set and unset, with flag, environment and settings file.
  2. **The standalone command and the import**, where the suite runner's
     reports are tested today (a fixture repository with a copy of the runner
     and a tiny test file). Covered: in place with no run directory; refusal
     on uncommitted changes; a green, a red and a filtered run each imported
     once with the added field; nothing imported after an interrupt or when
     `run exec` refused; older lines of the run copy's history not imported
     again; exit status.
  3. **The gate**, in the release script's fixture project. Covered: with a run
     directory and no report, the suite runs elsewhere, no install runs in the
     main repo and the release completes; a report imported earlier is reused
     and the message says where it ran; a red suite elsewhere refuses with the
     tree unchanged; an unusable run copy refuses with the reason; with no run
     directory every existing gate test still passes unchanged.
- No test touches this repo's real report history, runs a release against this
  repo, or needs the network: installs stay offline on dependency-free fixture
  packages, as the release tests do.
- Prior art: the run-elsewhere tests, the test-report tests and the release
  script tests.

## Out of Scope

- Running the whole release elsewhere (packing, installing the tarball,
  verification). They stay in the main repo.
- Making `npm test` run elsewhere, or testing uncommitted changes elsewhere.
- Running the loop's agents' focused tests elsewhere: they already run in the
  run copy's worktrees when the loop runs there.
- Speeding the suite up itself (fewer process start-ups, parallel tests).
- A periodic forced run of the suite on the mount.
- CI and remote machines.

## Further Notes

- **Measurement.** Same machine, same 344 tests: 10 min 48 s on the mount,
  3 min 13 s on the WSL native filesystem. Details in the decisions file.
- **The lock is the only coupling with the loop.** A suite run elsewhere and a
  loop cannot share the run copy at the same time; each is refused while the
  other holds it.
- **What "exactly the lockfile" means elsewhere.** The run copy's install is
  refreshed when its lockfile differs from the one recorded at its previous
  install, not on every run. That is the launcher's existing rule, accepted at
  Q5 as equivalent to the gate's reinstall.
- **Glossary and ADR candidates.** "Report line" and "import" are new terms.
  Accepting a gate run on another filesystem (Q4) and dropping the main repo's
  reinstall there (Q5) are ADR-worthy. Both go through the doc-upkeep route,
  not this spec.
- **Related note.** `.scratch/inbox/suite-speed.md` suspected the mount; the
  measurement confirms it.
