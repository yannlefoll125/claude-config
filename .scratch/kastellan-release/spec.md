# Spec: Kastellan release script, gated by tests

Status: ready-for-agent

Written 2026-12-14 and revised the same day (test reports and gate reuse
added), after the switch to the pinned release
(`.scratch/dogfooding/decisions.md`, `docs/adr/0013`). Parent material is
referenced, not restated: the pin how-to in the project instruction file and
ADR 0013.

## Problem Statement

Advancing the kastellan pin is a hand-run sequence: check the tree, run the
suite, bump the version, pack, install the tarball, check the install,
commit. Only the bump and the pack are scripted today. The rest is memory and
care, and the first real use showed where that fails:

- Nothing forces the suite to be green before a release is cut. The rule
  exists only as a sentence in the instructions.
- A ticket had already bumped the source version, so the documented command
  would have skipped a version number. The release was packed by hand
  instead, off the documented path.
- The release notes carried a placeholder heading ("next release") that had
  to be renamed by hand to the version.
- A release was packed, a fault was found in the source, and the tarball was
  packed again under the same number. Nothing stops a tarball from being
  overwritten.
- The main checkout's installed packages were stale, so the first suite run
  before the release failed for reasons unrelated to the source.
- The suite is slow, and it has often just been run: after a loop run the
  maintainer checks the result with a full run. Nothing records that run,
  so a gate would repeat it on the very same commit.

A release pipeline in the loop is the wrong tool: a release needs no agent
judgment, and the loop must never advance its own pin (ADR 0013). CI is the
right home once kastellan lives in its own repository. Until then the
release is a local command.

## Solution

One command, run by the maintainer between loop runs, cuts and pins a
kastellan release, or refuses and leaves the tree as it found it.

It checks that nothing is in flight and the tree is clean, requires a full
green run of the test suite on the current commit as a gate, and only then
bumps the version, names the release in
the release notes, packs the tarball into the tracked releases directory,
installs it so the pin and the lockfile move, and checks that what is
installed is what was packed. It stops there, with the changes uncommitted,
and says what to commit. The commit stays the maintainer's step.

The suite runner leaves a test report for every run: which commit it ran
on, whether the tree was clean, which filter was used, and the result. The
gate reuses a report when it proves a full, unfiltered, green run of exactly
the current commit; otherwise it runs the suite itself. Filtered runs are
recorded too, but never count for the gate.

The script is the only thing that changes the package version. Tickets
never bump it; they record what they break under an "unreleased" heading in
the release notes, and the script turns that heading into the version.

## User Stories

Cutting a release

1. As a maintainer, I want one command that cuts and pins a release, so that
   I do not carry the sequence in my head.
2. As a maintainer, I want to choose the bump level (patch, minor or major)
   as an argument, so that the version reflects what changed.
3. As a maintainer, I want minor to be the default level, so that the common
   case below 1.0 needs no argument.
4. As a maintainer, I want an unknown level refused with the valid ones
   named, so that a typo does not produce a release.
5. As a maintainer, I want the tarball written to the tracked releases
   directory, so that the release is committed with the repo as ADR 0013
   requires.
6. As a maintainer, I want the root pin and the lockfile moved to the new
   tarball by the same command, so that pack and pin cannot drift apart.
7. As a maintainer, I want the command to finish by naming the new version,
   the tarball and the files it changed, so that I know what to commit.
8. As a maintainer, I want the command to print a suggested commit message
   and the way back (revert the commit, reinstall), so that the next step
   and the escape are in front of me.
9. As a maintainer, I want the command never to commit, so that a release I
   do not like is thrown away by discarding changes.
10. As a maintainer, I want the command never to push or publish, so that
    nothing leaves the machine without my own step.
11. As a maintainer, I want earlier tarballs left in place, so that falling
    back by reverting the pin commit still finds its tarball.

The gate

12. As a maintainer, I want proof of a full green suite run on the current
    commit before anything is changed, so that a red or untested source is
    never released.
13. As a maintainer, I want the gate to reuse a test report of the current
    commit when one proves a full green run, so that I do not wait for a
    suite I ran a moment ago.
14. As a maintainer, I want the gate to run the suite itself when no such
    report exists, so that the release never depends on my remembering to
    run it first.
15. As a maintainer, I want the gate to say which it did, naming the commit
    and the time of the reused run, so that I know what the release rests
    on.
16. As a maintainer, I want a failing suite to stop the release with a
    non-zero exit and no file changed, so that a failed attempt costs
    nothing.
17. As a maintainer, I want the suite's own output shown when the gate runs
    it, so that I can see which test failed without re-running.
18. As a maintainer, I want no flag that skips the gate, so that "gated"
    cannot be argued away in a hurry.
19. As a maintainer, I want the suite reachable as the project's standard
    test command, so that the gate, I and later CI all run the same thing.
20. As a maintainer, I want the release refused when the source changed
    while the gate ran, so that the tarball is exactly the tested source.

Test reports

21. As a maintainer, I want every completed suite run to leave a report,
    however it was started, so that the proof exists without a special
    command.
22. As a maintainer, I want the report to record the commit the run started
    on and the commit it ended on, so that a run the loop merged into
    half-way is not taken as proof of either commit.
23. As a maintainer, I want the report to record whether the working tree
    was clean at the start and at the end, so that a run on uncommitted
    work never counts as proof of a commit.
24. As a maintainer, I want the report to record the filter the run was
    started with, so that a partial run is never mistaken for a full one.
25. As a maintainer, I want filtered runs reported as well, so that the
    record of what ran is complete and not only the gate's part of it.
26. As a maintainer, I want the report to record the counts of passed and
    failed tests, the names of the failed ones, and when the run started
    and ended, so that I can read what happened without the terminal
    output.
27. As a maintainer, I want reports kept as a history, one record per run,
    so that a later filtered run does not destroy the proof of an earlier
    full one.
28. As a maintainer, I want the gate to accept only a report that is
    unfiltered, has no failure and at least one passed test, started and
    ended on the current commit, and saw a clean tree at both ends, so that
    reuse is never weaker than running the suite now.
29. As a maintainer, I want the commit match to be exact, so that there is
    no list of "harmless" paths that could let untested source through.
30. As a maintainer, I want the reports kept out of git, so that proof
    about one machine's checkout does not travel to another.
31. As a maintainer, I want an interrupted run to leave no report, so that
    a half-finished run cannot be read as a result.
32. As a maintainer, I want writing the report never to change the suite's
    exit code or its summary line, so that everything that reads those
    today keeps working.
33. As a maintainer, I want a missing or unreadable report history treated
    as "no proof" by the gate, with the suite run instead, so that a
    damaged file can delay a release but never wave one through.

Refusals before the gate

34. As a maintainer, I want a dirty working tree refused, naming the dirty
    paths, so that a release never contains uncommitted work.
35. As a maintainer, I want the release refused while the loop has work in
    flight, so that I never cut a release from a checkout the loop is
    merging into.
36. As a maintainer, I want the release refused when the source version
    differs from the pinned version, naming both, so that a hand-made bump
    cannot make the script skip a number.
37. As a maintainer, I want the release refused when a tarball of the target
    version already exists, so that a committed release is never
    overwritten.
38. As a maintainer, I want the release refused when the installed packages
    do not match the lockfile, with the reinstall command named, so that the
    gate does not fail for a stale install.
39. As a maintainer, I want every refusal to say what is wrong and what to
    do about it, so that I do not have to read the script.
40. As a maintainer, I want all of these checks made before the suite
    starts, so that I do not wait for the whole suite to be refused.

Release notes and version

41. As a maintainer, I want the "unreleased" section of the release notes
    renamed to the new version by the script, so that the notes inside the
    tarball name the release they describe.
42. As a maintainer, I want a release with no "unreleased" section to get a
    section for its version saying that nothing was recorded, and a warning
    printed, so that every release appears in the notes and a missing entry
    is visible.
43. As a consumer of the package, I want the notes in the tarball to carry
    the version heading, so that I can find what a release breaks.
44. As a ticket author, I want one rule: record breaking changes under the
    "unreleased" heading and never touch the version, so that tickets and
    the release script do not fight over the number.
45. As a maintainer, I want the script to be the only thing that changes the
    package version, so that version and pin always move together.

Checking the result

46. As a maintainer, I want the installed package checked against the source
    after the install (same version, same shipped files), so that a pin
    that silently resolved to something else is caught.
47. As a maintainer, I want the installed command line run once as a smoke
    check, so that a release that cannot even start is caught before I
    commit it.
48. As a maintainer, I want the tarball's file list checked for the shipped
    prompts and the release notes, so that a packaging mistake is caught at
    release time.

Failure after the gate

49. As a maintainer, I want any failure after the first change to put back
    the version, the notes, the pin and the lockfile and to remove the new
    tarball, so that a failed release leaves the tree clean.
50. As a maintainer, I want the installed packages brought back in line with
    the restored lockfile after such a failure, so that the checkout still
    runs the previously pinned release.
51. As a maintainer, I want an interrupted run (Ctrl-C) to clean up the same
    way, so that I can abort without repair work.
52. As a maintainer, I want the failure message to say which step failed, so
    that I know whether the source, the packing or the install is at fault.

Where it lives and what it replaces

53. As a maintainer, I want the release command in the root manifest's
    scripts, so that I start it the way I start the loop.
54. As a maintainer, I want the old bump-and-pack script removed, so that
    there is no ungated way to cut a release from the manifest.
55. As a maintainer, I want the snapshot script kept as it is, so that I can
    still pack a throwaway build without touching the version.
56. As a maintainer, I want the script kept out of the packed file set and
    out of the Payload, so that neither kastellan's consumers nor
    subscribed projects receive this repo's release tooling.
57. As a maintainer, I want the script to work on whatever project
    directory it is started in, so that it can be tested on a fixture and
    moved with kastellan to its own repository later.

Documentation

58. As a maintainer, I want the pin how-to in the project instruction file
    rewritten around the one command, so that the documented path is the
    scripted path.
59. As an agent, I want the instruction file to say that tickets never bump
    the version and where breaking changes are recorded, so that I do not
    repeat the bump that derailed the first release.
60. As a maintainer, I want the instruction file to keep the rule that the
    loop and tickets never advance the pin, so that the script is not
    mistaken for something a ticket may run.
61. As a maintainer, I want ADR 0013 left as it is, so that the decision
    record stays a record; its wording (pack, install, commit by hand)
    still holds.

## Implementation Decisions

Shape

- One script with one entry in the root manifest's scripts. It takes one
  optional argument, the bump level; default minor.
- It lives with the package's other maintenance scripts, outside the packed
  file set and outside the Payload directories.
- It works on the project in the current directory. The package directory
  and the releases directory have fixed names relative to that root. The
  package name and the current version are read from the package's
  manifest; the pinned version is read from the root manifest's dependency
  on the package.
- It is plain Node, like the snapshot script, with no new dependency.

Sequence

1. Parse the level; an unknown level stops with usage and a distinct exit
   code.
2. Pre-gate refusals, all checked before the suite starts, each with a
   message that names the problem and the remedy:
   - the working tree is dirty (the paths are listed);
   - the loop has work in flight: the repository has a linked git worktree;
   - the source version differs from the pinned version;
   - a tarball for the target version already exists in the releases
     directory;
   - the installed packages do not match the lockfile.
3. The gate. The script looks in the test report history for a record that
   proves the current commit (rules under "Test report"). With one, it
   prints that the gate is reused, naming the commit and the time of that
   run, and runs nothing. Without one, it runs the project's standard test
   command (`npm test` at the root) with its output passed through;
   non-zero stops the release. Nothing has been changed yet either way.
4. Re-check: the commit the gate started on is still the current commit and
   the tree is still clean. Otherwise refuse.
5. Bump the package version (no git tag).
6. Release notes: the "unreleased" section becomes the section of the new
   version. With no such section, a section for the version is added above
   the previous release, saying nothing was recorded, and a warning is
   printed.
7. Pack into the releases directory.
8. Install the new tarball at the root, which rewrites the pin and the
   lockfile.
9. Verify: the installed package reports the new version; its shipped files
   are identical to the source's; the tarball's file list includes the
   release notes and every shipped prompt; the installed command line runs
   one harmless command successfully.
10. Report: version, tarball path, changed files, suggested commit message,
    and the way back. Exit 0. No commit.

Failure and interruption

- A failure or an interrupt from step 5 on restores every tracked file the
  script changed to its committed state, removes the new tarball, and, when
  the install step had started, reinstalls from the restored lockfile. The
  tree was clean at the start, so "restore" is well defined.
- The message names the step that failed. Exit is non-zero.

The gate command

- The root manifest gains a standard test script that runs the existing
  suite runner. The release script calls that, not the runner directly, so
  that a fixture project can supply its own.
- There is no option to skip or shorten the gate. Reusing a report is not
  skipping: the report is the same proof, made earlier.
- When the script runs the suite itself it trusts the exit code. It does
  not read back the report that run leaves.

Test report

- The suite runner writes one record at the end of every completed run,
  filtered or not, passed or failed. An interrupted run writes nothing.
- Records are appended to one history file, one record per line, in the
  project the runner belongs to. The file is gitignored. Its location is
  fixed and is the contract between the runner and the release script; its
  name is the implementation's choice. Prior art for the format is the
  loop's audit log.
- A record holds: the commit at the start of the run and at its end;
  whether the working tree was clean at the start and at the end; the
  filter the run was started with (empty for a full run); the counts of
  passed and failed tests; the names of the failed tests; start and end
  time.
- Writing the record changes neither the runner's exit code nor its
  summary line. A record that cannot be written is reported on standard
  error and does not fail the run.
- The gate accepts a record only when all of this holds: the filter is
  empty; no test failed and at least one passed; the start commit and the
  end commit are both the current commit; the tree was clean at the start
  and at the end. When several records qualify, the newest is named in the
  message.
- The commit match is exact (user decision). A commit that touches only
  tracker files or the audit log still invalidates earlier reports.
- A history file that is missing, empty or has unreadable lines yields no
  proof. Unreadable lines are skipped, never fatal; the gate then runs the
  suite.
- The history is not pruned by this spec.

Version and notes convention

- The release script is the only writer of the package version.
- The release notes keep their introduction. Changes waiting for a release
  sit under one fixed heading ("Unreleased"). Released sections are headed
  by their version, newest first.
- The existing 0.4.0 section stays as it is.

What it replaces

- The old bump-and-pack manifest script is removed. The snapshot script and
  its manifest entry stay.
- The pin how-to in the project instruction file is rewritten: the one
  command, then commit the tarball, the lockfile and both manifests
  together with the release notes. It also says that every suite run leaves
  a report and that the release reuses a full green one of the current
  commit. The statements that advancing the pin is
  a manual step between loop runs, and never something the loop or a ticket
  does, stay.
- The instruction file gains the ticket rule: never change the package
  version; record breaking changes to the entry's imports, the pipeline
  table format or the handler interface under "Unreleased" in the release
  notes.

Constraint on the tickets of this spec

- No ticket of this spec cuts, packs into the releases directory, or pins a
  release, and none changes the package version. They deliver the runner's
  report, the script, their tests and the documentation. The first run of the script is the
  maintainer's.

## Testing Decisions

- A good test here drives the script's command line and checks what a
  maintainer would see: the exit code, the messages, and the state of the
  project afterwards (version, notes, tarball, pin, lockfile, git status).
  It does not import the script's functions.
- Two seams of the same kind, both confirmed by the user, meeting at the
  report history file. First seam: the release script's command line, run
  inside a fixture project in a temp directory. The fixture is a git repository
  holding a tiny dependency-free package (manifest, a shipped file, release
  notes), a releases directory with the tarball of its current version, and
  a root manifest that pins that tarball and carries a test script.
- Real git, real `npm pack` and real `npm install` run in the fixture, so
  the tests prove a tarball was produced and the pin and lockfile moved.
  Nothing about the pin is faked. The fixture needs no network.
- The gate is steered through the fixture's test script: one that passes,
  one that fails, one that changes the source while it runs. The script
  also leaves a mark when it runs, so a test can tell a reused gate from a
  rerun.
- Gate reuse is steered by report records the test places in the fixture's
  history file: a qualifying record (gate reused, suite not run, release
  succeeds); and one record for each way of not qualifying, each of which
  must make the suite run: another commit, a filter, a failure, zero
  passed, a dirty tree at the start or at the end, start and end commits
  that differ, a missing file, an unreadable line beside a good record.
- Second seam: the suite runner's command line. A copy of the runner is run
  in a small fixture git repository with its own tiny test files, and the
  test reads the record it leaves. Cases: a full green run; a full run with
  a failure (failed names recorded, exit code unchanged); a filtered run
  (filter recorded); a dirty tree; a commit made while the run is under
  way; two runs leaving two records; the summary line and exit code the
  same as before the change.
- The runner's fixture writes its history inside the fixture, never into
  this repo's history file.
- The fixture sets its own git identity; the machine may have no global
  one.
- Release cases to cover: a successful release at each level and at the
  default;
  each pre-gate refusal, with the tree unchanged; a red gate, with the tree
  unchanged; the source moving under the gate; notes with and without an
  "unreleased" section; an existing tarball of the target version; a
  failure after the bump (for example an install that cannot succeed) with
  everything restored and the new tarball gone; that no commit is made.
- Also checked against this repo's own files, without running a release:
  the test script runs the suite runner, the release script entry exists,
  the old bump-and-pack entry is gone, the release script is not in the
  package's packed file list, and the report history file is gitignored.
- The suite never runs the real release against this repo, and the fixture's
  gate never calls this repo's suite.
- Prior art: the installer tests (real executables against a fresh git
  repository in a temp directory, stand-ins on PATH); the package-docs tests
  (packed file list read from a dry-run pack); the loop tests (temp git
  repositories with their own identity).

## Out of Scope

- CI. The command is local. Moving the release into CI waits for kastellan's
  own repository.
- Committing, tagging, pushing, or publishing to a registry.
- Pruning old tarballs from the releases directory.
- A dry-run mode, and any flag that skips or narrows the gate.
- Treating some commits as irrelevant to the tests (tracker-only or
  audit-log-only commits). The match is the exact commit; an exemption list
  can be added later if the reruns prove a burden.
- Pruning or rotating the report history, and showing reports anywhere
  (the dashboard, the loop's prompts).
- A flag that forces a fresh run. Running the suite by hand, or removing
  the history file, does the same.
- Generating release notes from commits or tickets. The script only renames
  the heading.
- The "breaking changes" section in the package README, which repeats the
  release notes for one version.
- Starting the loop as part of the check. The loop refuses a dirty tree, and
  the release leaves the tree dirty on purpose.
- Distribution of kastellan to other projects (dogfooding decisions 9 and
  11) and the mechanical merge gate (decision 2).
- Changing the snapshot script.

## Further Notes

Points inferred while writing, not grilled. Each is cheap to change before
the tickets are cut:

- **Loop-in-flight check.** The spec uses "a linked git worktree exists" as
  the sign of work in flight, because the loop works each ticket in a
  worktree and removes it afterwards. A worktree left behind by a crashed
  run also blocks the release; the refusal says how to clear it. A check on
  the loop's status file was not chosen, because that file has no "ended"
  marker.
- **Missing "unreleased" section.** Chosen: add a section saying nothing
  was recorded and warn. The stricter choice is to refuse. Refusing makes
  every release depend on a clerical edit; warning keeps the gap visible in
  the notes themselves.
- **Removing the old script.** Chosen because it is an ungated way to do
  the same thing. If a bare bump-and-pack is still wanted, it can stay
  under a name that says it is ungated.
- **Reinstall after a failed install.** The script repairs the installed
  packages itself. The lighter choice is to report and name the command.
- **Stale-install check.** "Installed packages match the lockfile" is
  checked with the package manager's own listing, not by reinstalling.
- **Default level minor.** Kept from the existing script.
- **Where the gate runs from.** The gate runs in the checkout itself, not
  in a clean clone. A clean clone would also catch files that exist only
  locally, at the cost of a full install per release.
- **Exact commit match and this repo's habits.** The user chose the exact
  commit. Most commits here never touch tested code: ticket labels, notes,
  and the audit-log commit that ends every loop run. Each of them
  invalidates earlier reports. In practice the reuse fires when the release
  is started right after the suite, with no commit in between.
- **History, not a single latest report.** The user asked for filtered runs
  to be reported too. A single "latest" file would let a filtered run
  erase the proof of a full one, so the spec keeps one record per run.
- **What a report cannot prove.** Files outside git (installed packages,
  the loop's environment file) are not part of the commit. The
  stale-install refusal covers the installed packages at release time; the
  rest is accepted.
- **Reports from a dirty tree are still written.** They are useful as a
  record and never qualify for the gate.
- **Suite duration.** The gate is slow. The suite took over ten minutes on
  the Linux machine at 321 tests; it has not been timed since the duplicate
  dashboard runs were removed (285 tests).
