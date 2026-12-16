# Run the suite elsewhere: decisions

Grilling session of 2026-12-16, following the run-elsewhere launcher
(`.scratch/run-elsewhere/`, released in kastellan 0.8.0). Goal: run the full
test suite in the run copy and let the release gate reuse its report, so a
release no longer pays for the suite on the slow mount.

Terms (main repo, run directory, run copy) are those of
`.scratch/run-elsewhere/spec.md`.

## Premise, measured

Same Windows machine, WSL, same 344 tests at commit `c115721`:

- on the mount (`/mnt/d`): 10 min 48 s (report line of the 0.7.0 gate);
- on the WSL native filesystem: 3 min 13 s (user's run in a native clone).

A 3.4x gain. The 0.8.0 gate took 12 min 37 s on the mount for 390 tests. A
sandbox run on a native filesystem took 4 min 07 s for those 390 tests (other
machine). No single test is slow (max 3.7 s): the cost is many small process
start-ups.

## Decisions

- **Q1 Report path**: the command that ran the suite in the run copy appends
  the resulting report line to the main repo's history. The gate keeps one
  source and its reuse rule is unchanged.
- **Q2 Provenance**: the appended line carries an extra field naming the run
  directory. The gate ignores it for selection; its "reused" message says where
  the run happened.
- **Q3 Trigger**: both. A standalone command runs the full suite elsewhere and
  imports the report; the release gate calls the same thing when a run
  directory is set and no reusable report exists.
- **Q4 Gate validity**: a full green run on the native filesystem is an
  accepted gate for a release packed, installed and verified in the main repo.
- **Q5 `npm ci`**: when the gate runs the suite elsewhere it does not run
  `npm ci` in the main repo. The run copy's own clean install on lockfile
  change gives the "suite tests exactly the lockfile" guarantee.
- **Q6 Placement**: kastellan gains one generic command, working name
  `kastellan run exec -- <command>`: refresh the run copy to the current commit
  under the lock, install dependencies when the lockfile changed, run the
  command there, return its status. This repo's standalone script and release
  gate call it with the suite and import the report themselves. Kastellan
  learns nothing about tests.
- **Q7 Guards of the generic command**: the lock is kept (refused while a loop
  or another exec runs there). Rescue of stranded commits is kept, and exec
  continues after a rescue. A waiting result does not block: exec neither
  pushes nor lands.
- **Q8 Dirty main repo, standalone command**: refuse. The message says the
  suite elsewhere only tests commits: commit first, or run the suite in place.
- **Q9 Import rule**: every completed run's line is imported, green, red or
  filtered. An interrupted run writes no line, so nothing is imported.
- **Q10 Gate cannot use the run copy** (lock held, refresh or install fails):
  the release refuses before changing anything and names the reason. No silent
  fallback to the in-place gate.

## Consequences not put to the user as questions

These follow from the decisions as the assistant reads them; correct them at
the spec if wrong.

- The dirty-tree refusal of Q8 belongs to this repo's standalone script. The
  generic `exec` leaves that policy to its caller.
- With no run directory set, the standalone command and the gate behave as
  today: the suite runs in place.
- Running the gate in place on a machine that has a run directory set is done
  by taking the setting away for that run. No dedicated flag.
- Order of delivery (revised at the spec): this repo's scripts reach the
  generic command through the kastellan source, as the dashboard script and
  the release script already do, so no release has to be pinned first.
- The project instruction file's description of the gate (always `npm ci` then
  the suite at the root; "no way to force a fresh run") needs updating with
  this change.
