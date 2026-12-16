# Spec: Run the loop elsewhere

Status: ready-for-agent

Written 2026-12-16 from the grilling session of the same day. The sixteen
decisions and the facts they rest on are in
`.scratch/run-elsewhere/decisions.md`; this spec references them as Q1 to Q16
and does not restate their reasoning.

Terms used here (none is in the glossary yet, see Further Notes):

- **Main repo**: the checkout the user works in and starts the loop from. The
  single source of truth.
- **Run directory**: a directory on the same machine, outside the main repo,
  named by the run-directory setting.
- **Run copy**: the git clone of the main repo that lives at the run directory.
  Disposable.
- **Source branch**: the branch checked out in the main repo when a run starts.
- **Result branch**: `kastellan/run/<source branch>` in the main repo, where a
  run's commits arrive.
- **Landing**: merging the result branch into the source branch in the main repo.
- **Launcher**: the new kastellan function that wraps the loop's start in the
  thin entry, working name `runElsewhere`.

"Target" is avoided on purpose: the glossary reserves it for an Install's
destination.

## Problem Statement

The AFK loop runs inside the checkout it is started from: its git operations,
its per-ticket worktrees, the `node_modules` copy into each worktree and the
`npm install` there all happen on that checkout's filesystem. On the Windows
machine the checkout is on a Windows drive that WSL reaches through a slow
mount, and the loop has to be started from WSL. Every ticket pays for that
mount many times over.

Moving the checkout is not an option: Claude Code sessions reach it from a
virtual machine over a file share, and that is where the user edits, releases
tickets and commits.

The user wants the loop to do its work on a fast filesystem while the checkout
stays where it is and remains the only place they work in.

## Solution

One command, typed in the main repo as today (`npm run sandcastle`), runs the
loop in a run copy on a fast filesystem and brings the result back. The
project opts in with one wrapping call in its thin entry.

With a run directory set, the launcher:

1. creates the run copy, or refreshes it to the tip of the source branch;
2. gives it the main repo's loop environment file and installs dependencies
   when the lockfile changed;
3. runs the loop there, unmodified;
4. pushes the loop's commits to the result branch in the main repo, whatever
   the outcome, and prints an outcome report;
5. lands the result branch into the source branch.

When the command returns, the source branch holds the work, as it does after an
in-place run today. With no run directory set, the same command runs the loop
in place exactly as before.

## User Stories

1. As a user on a slow checkout, I want the loop to run in a clone on a fast
   filesystem, so that worktrees, dependency copies and git operations stop
   paying for the slow mount.
2. As a user, I want to start that run with the command I already use, from the
   main repo, so that I have nothing new to remember.
3. As a user, I want the first run to create the run copy by itself, so that
   there is no set-up procedure to follow.
4. As a user, I want later runs to refresh the run copy to my source branch's
   last commit, so that the loop always works on what I committed.
5. As a user, I want the run copy's dependencies reinstalled only when the
   lockfile changed, so that a refresh is quick.
6. As a user, I want a deleted run copy to be recreated on the next run, so
   that I can treat it as disposable.
7. As a user, I want the loop's environment file copied from the main repo into
   the run copy at every run, so that I maintain one file.
8. As a user, I want the run to stop before doing anything when the main repo
   has no loop environment file, so that I don't discover it as a "Not logged
   in" failure in the planner.
9. As a user, I want variables left blank in the environment file to still take
   their value from the shell I start the run in, so that no secret is written
   to disk.
10. As a user with uncommitted changes in the main repo, I want a warning that
    lists them and says the run uses the last commit, so that I know what the
    loop will not see.
11. As a user with uncommitted changes, I want the run to proceed anyway, so
    that I can keep work in progress in the main repo while the loop runs.
12. As a user, I want a clearly visible line on the process's standard output
    at the start of a run elsewhere, giving the run location, so that the mode
    is never a surprise and I know where the loop is working.
13. As a user, I want the loop's commits pushed to a result branch in the main
    repo when the loop ends, so that the work leaves the disposable copy.
14. As a user, I want the result pushed when the loop failed or I interrupted
    it, so that tickets already merged are not lost with the run.
15. As a user, I want an outcome report at the end (complete, failed or
    interrupted, the commits produced and the tickets closed), so that I know
    what the run did.
16. As a user, I want the result landed into my source branch automatically, so
    that a run elsewhere ends in the same state as an in-place run.
17. As a user who committed in the main repo during the run, I want landing to
    make a merge commit, so that my commits and the loop's both survive without
    a manual step.
18. As a user, I want landing to stop on a conflict and leave it to me, so that
    nothing is resolved behind my back.
19. As a user whose uncommitted changes overlap the result, I want landing to
    leave my working tree untouched and tell me the result is waiting on its
    branch, so that I lose nothing.
20. As a user who switched branch in the main repo during the run, I want
    landing skipped and reported, so that the result is not merged into the
    wrong branch.
21. As a user, I want a command to land a waiting result by hand, so that I can
    finish what the automatic landing could not.
22. As a user, I want that command to show the outcome report before merging,
    so that I land a partial run knowingly.
23. As a user, I want a command to discard a waiting result, so that I can drop
    a run I don't want.
24. As a user, I want a new run refused while a result is waiting, with the two
    commands named, so that paid agent work is never redone or overwritten
    silently.
25. As a user whose launcher was killed before it could push, I want the next
    run to push the stranded commits to the result branch before it resets the
    run copy, so that a crash never destroys committed work.
26. As a user, I want a second run against the same run directory refused while
    one is running, so that the reset cannot wipe a working loop.
27. As a user, I want a lock left by a dead launcher taken over without my
    help, so that a crash needs no clean-up.
28. As a user, I want to press Ctrl-C once and have the loop stopped, the
    result pushed and the report printed, so that interrupting is a normal way
    to end a run.
29. As a user, I want to set the run directory in an ignored file beside the
    loop's configuration, so that the setting belongs to this checkout on this
    machine and is never committed.
30. As a user, I want a flag to override the run directory for one run, so that
    I can try another location without editing a file.
31. As a user, I want a process environment variable to override the file, so
    that I can set it for a shell session.
32. As a user, I want the same file to accept the other kastellan environment
    overrides, so that per-checkout settings have one home.
33. As a user, I want a warning when that file is tracked by git, so that a
    machine-specific path does not spread to other machines.
34. As a user on a machine with no run directory set, I want the command to
    behave exactly as it does today, so that the Linux machine is unaffected.
35. As a user, I want the run refused when the run directory is inside the main
    repo, so that a clone is never nested in its own source.
36. As a user, I want the run refused when the run directory holds something
    that is not a clone of this main repo, so that a wrong path never gets
    reset.
37. As a user, I want logs and the status file to stay in the run copy, so that
    the loop keeps writing them on the fast filesystem.
38. As a user, I want those files to survive a refresh, so that I can read the
    previous run's logs.
39. As a user, I want the launcher to print where the logs are when the run
    ends, so that I can find them.
40. As a user, I want the dashboard started in the main repo to show the status
    and logs of the run copy when a run directory is set, so that I watch a run
    from the usual place.
41. As a user, I want the arguments I pass to the entry (such as the pipeline
    filter) to reach the loop unchanged, so that the launcher takes nothing
    away.
42. As a user, I want the command to fail when the loop failed, and also when
    pushing or landing could not finish, so that scripts can tell.
43. As a maintainer of another project that uses kastellan, I want the launcher
    shipped in the kastellan release, so that I can wrap my own entry's loop
    with one call.
44. As a maintainer, I want the loop's own code untouched by this feature and
    the thin entry to gain one wrapping call and no logic, so that the in-place
    loop cannot regress from it.
45. As a maintainer, I want the run copy to hold nothing a project must track,
    so that removing the feature is deleting a directory and a setting.

## Implementation Decisions

### Shape

- The launcher is a function exported by the kastellan package, working name
  `runElsewhere`. The thin entry wraps the loop's start in it:
  `await runElsewhere(() => startLoop({...}))`. Decided after the spec check:
  the entry is the project's bootstrap, wrapping is a classic pattern, and the
  launcher must not add lines to the loop script.
- With a run directory resolved, the launcher prepares the run copy, switches
  the process's working directory to it, calls the wrapped function, then does
  the end of the run. The loop derives every path from the working directory,
  so it runs there exactly as it runs in place. There is no second process and
  no restart of the entry.
- With no run directory resolved, the launcher calls the wrapped function and
  does nothing else: no lock, no push, no landing.
- It is a new module with one small interface (run, land, discard). The loop's
  start function, the handlers and the prompts are not modified. The entry
  keeps having no logic.
- The code that runs is the main repo's installed kastellan, working on the run
  copy. Both are at the same commit and pin the same release. The main repo
  therefore still needs its dependencies installed, and the run copy needs its
  own, because each worktree copies them from it.
- `npm run sandcastle` and its npm script do not change.

### Run-directory setting (Q14)

- Name: `KASTELLAN_RUN_DIR`. Precedence: the `--run-dir` flag, then the process
  environment, then the settings file.
- Settings file: `.sandcastle/.kastellan.env` in the main repo, ignored by git,
  in the usual `NAME=value` form. The launcher loads every `KASTELLAN_*` line of
  it into its own environment without overriding variables already set. It is
  never copied to the run copy.
- Before calling the wrapped function, the launcher removes `KASTELLAN_RUN_DIR`
  from the process environment and `--run-dir <dir>` from the process
  arguments, so the loop sees only what it sees today. The other `KASTELLAN_*`
  values stay and reach the loop's configuration.
- The launcher warns when the settings file is tracked.
- The run directory is the root of the run copy. A relative value resolves
  against the main repo root. Refused: a run directory inside the main repo; an
  existing non-empty directory that is not a git clone whose origin is this
  main repo.
- This repo's ignore file gains the settings file.

### Start of a run (Q8, Q10, Q11, Q15, Q16)

In this order:

1. Print one line on standard output saying the loop runs elsewhere, with the
   absolute path of the run directory and the source branch. It is printed
   before anything else the launcher does, set apart so it is not lost among
   the loop's own output, and repeated in the outcome report at the end. An
   in-place run prints nothing new.
2. Refuse when the main repo is on a detached HEAD: there is no source branch.
3. Take the lock in the run directory (created if missing). A lock names the
   process holding it; a lock whose process no longer exists is taken over. A
   live lock refuses the run and names the holder. The lock is released on
   every way out.
4. Rescue: when the run copy exists and holds commits on its checked-out branch
   that are reachable neither from the main repo's source branch nor from its
   result branch, push them to the result branch.
5. Guard: when the result branch exists in the main repo and is not fully
   contained in the source branch, refuse and name the land and discard
   commands. A rescue in step 4 therefore ends in this refusal.
6. Warn about uncommitted changes in the main repo, listing them, and continue.
7. Stop when the main repo has no `.sandcastle/.env`.
8. Create the run copy by cloning the main repo, or fetch into the existing
   one. Check out a local branch of the same name as the source branch and
   hard-reset it to the source branch's tip. Untracked and ignored files (logs,
   status, installed dependencies) are left alone; nothing is cleaned.
9. Copy the main repo's `.sandcastle/.env` over the run copy's.
10. Run a clean dependency install in the run copy when it has none or when the
    lockfile differs from the one recorded at the previous install. The record
    is an untracked file in the run copy.
11. Switch the process's working directory to the run copy.

### The run (Q12)

- The wrapped function runs in the same process, with the run copy as working
  directory.
- Outcome: `complete` when it returns, `failed` when it throws, `interrupted`
  when the process received an interrupt signal.
- The end of the run happens on all three. After an interrupt the launcher
  still pushes and reports before the process ends. How it hooks the signal
  beside the loop's and Sandcastle's own handling is left to the
  implementation; a process killed outright is covered by the rescue at the
  next start.

### End of a run (Q6, Q7, Q12, Q13, Q15)

1. Push the run copy's branch to the result branch in the main repo, replacing
   it. The guard at start makes the replacement safe. When the run produced no
   commit, nothing is pushed and nothing is landed.
2. Write the outcome report into the run copy (untracked) and print it: the
   outcome, the commits the run added over the source tip it started from, the
   tickets whose status the run set to `done`, and the path of the logs.
3. Land, when the main repo is still on the source branch: merge the result
   branch into it, by fast-forward when possible and with a merge commit
   otherwise.
   - A conflict leaves the merge in progress in the main repo for the user.
   - A merge git refuses because of overlapping uncommitted changes leaves the
     working tree as it was.
   - A main repo that is on another branch is not touched.
   In all three cases the launcher says the result is waiting on its branch and
   names the land command.
4. Pass on the wrapped function's result: return when it returned, rethrow
   what it threw. When the push failed or the landing did not complete, the
   process ends with a non-zero status even if the loop succeeded.

### Land and discard by hand

- `kastellan run land` prints the stored outcome report when the run copy has
  one, then performs the same landing as the end of a run.
- `kastellan run discard` deletes the result branch in the main repo.
- Both refuse while a run holds the lock.
- The result branch is not deleted after a landing: once contained in the
  source branch it no longer trips the guard, and the next run replaces it.

### Dashboard (Q13)

- The dashboard resolves the run directory the same way as the launcher
  (process environment, then the settings file). When one is set, it reads the
  status file and the logs from the run copy. The tracker it shows stays the
  main repo's.
- One shared function resolves the run-directory setting for the launcher and
  the dashboard.

### Scope boundaries the code must respect

- Same machine only: the environment-file copy, the dependency install and the
  loop are local operations.
- Content moves between the main repo and the run copy by git only (clone,
  fetch, push). The environment file is the single exception.
- The launcher never pushes anywhere but the main repo, and the loop still
  never pushes.
- A single result branch per source branch. No opt-out of the automatic
  landing.

### Release

- The launcher adds an export and two commands and changes no existing
  interface: no entry under breaking changes in the release notes, a plain
  mention of the addition.
- Tickets do not change the package version or the pin.

## Testing Decisions

- A good test here starts an entry from the command line, as a user does, and
  asserts on what a user can observe afterwards: the branches and commits of the main
  repo, the files of the run copy, the printed report and warnings, the exit
  status. It does not inspect how the launcher got there.
- One seam, agreed at the spec check: the command line of a fixture entry in a
  throwaway fixture. The fixture is a small git repository as main repo, a
  temporary directory as run directory, and an entry file that wraps a scripted
  fake loop in the launcher; the fake commits, throws or waits on demand. The
  land and discard commands are driven the same way. No real agent, no
  Sandcastle, and no test runs the launcher against this repo. The fixture
  entry imports the launcher from the source by path, as the other tests do.
- Behaviours to cover at that seam: in-place pass-through with no setting;
  precedence of flag, environment and settings file; creation, refresh and
  re-creation of the run copy; survival of untracked files across a refresh;
  the environment-file copy and its absence; dependency install only on
  lockfile change; the dirty-tree warning; push and landing by fast-forward and
  by merge commit; the three landing fallbacks (conflict, overlapping
  uncommitted changes, branch switched); the run-location line on standard
  output when running elsewhere and its absence in place; push and report after a failed and
  after an interrupted loop; rescue of stranded commits; the unlanded
  guard; land and discard by hand; the lock, held and stale; the refusals
  (detached HEAD, run directory inside the main repo, foreign directory); the
  tracked-settings-file warning; arguments reaching the wrapped function without
  the run-directory flag, and its result or error passed on.
- The existing check that the thin-entry fixture has no logic keeps passing
  with the wrapping call in it.
- The dashboard following the run directory is tested at the existing dashboard
  test seam.
- Prior art: the release script tests, which drive a script through its command
  line in a fixture project built in a temporary directory with offline npm;
  the loop tests, for the scripted-fake style; the dashboard tests.
- Dependency installs in tests stay offline and on a dependency-free fixture
  package, as the release tests do.

## Out of Scope

- CI and remote machines, and any entry point started from the run location.
- Running the kastellan release gate elsewhere.
- Relocating only the worktrees, and any change to Sandcastle.
- A target option threaded through the loop's start function.
- Per-run result branches, a review step before landing, and any wider
  branching model: to be refined later.
- Copying logs or status back to the main repo.
- Showing the run copy's tracker in the dashboard.
- Editing the glossary or writing an ADR (see Further Notes).

## Further Notes

- **Order of delivery.** Tickets build the launcher in the kastellan sources.
  The thin entry imports the pinned release, so the wrapping call can only be
  added to this repo's entry after the user cuts and pins a release containing
  the launcher, which is a manual step between loop runs. That one-line entry
  edit, the ignore-file entry, the how-to paragraph in the project instruction
  file and the line of ADR 0013 that lists what the entry holds belong after
  that pin, in a ticket kept out of the loop or done by hand.
- **Not verified.** What the reconcile step does with a ticket that was merged
  but not yet closed when a run was interrupted. The feature does not change
  this, and the in-place loop has the same exposure today.
- **Why a clone and not a worktree.** ADR 0013 rejected running the loop from a
  second git worktree as release management. This is a different thing: a full
  clone used for speed, with the pinned release still the runtime in both
  copies.
- **Glossary and ADR candidates.** Main repo, run directory, run copy, source
  branch, result branch and landing are new terms. The decision to land
  automatically with no review point, and the same-machine limit, are
  ADR-worthy. Both go through the doc-upkeep route, not this spec.
- **Prior notes** this supersedes or answers:
  `.scratch/inbox/wsl-libvirt-sandbox.md` (mirror clone alternative, left
  undecided) and `.scratch/leg-test-scope/decisions.md` ("worktrees off the
  slow mount", deferred).
