# Draft: run the suite in buckets, one repo copy per bucket

Status: needs-triage
Date: 2026-12-16
Author: Claude (session: suite-elsewhere landing, run-elsewhere tickets 09 to 11)

**Wayfinder candidate.** The user is not sure of the form the idea should
take nor of its scope (2026-12-16). Nothing here is decided; the open
questions at the end are the fog to clear before any spec.

## Idea (the user's)

Since the suite can now run elsewhere (`.scratch/suite-elsewhere/`), make
several copies of the repo and give each copy a bucket of the tests. The
buckets run at the same time; the release gate waits for all of them.

## Why copies rather than parallel jobs in one copy

Separate copies remove the hardest obstacle with no test change: some tests
write into the repo itself (`tests/kastellan.sh` creates
`_kastellan_smoke.mts` at the root and several tests write the same
`tests/kastellan/tsconfig.gen.json`). In one copy they would collide and
make the tree dirty mid-run. The other route, parallel jobs inside a single
run copy, is the idea already noted in `suite-speed.md`; it needs those
tests moved to their scratch directory first.

## Measured

Per-file durations, sandbox clone on a native filesystem, `51bccc9`,
2026-12-16: 390 tests, 247 s in all (this answers "measure per-file
durations first" in `suite-speed.md`).

| File | Tests | Seconds |
| --- | --- | --- |
| run-elsewhere | 43 | 46 |
| release | 32 | 43 |
| kastellan | 66 | 43 |
| loop | 39 | 31 |
| sandcastle | 12 | 15 |
| dashboard | 21 | 12 |
| audit | 14 | 11 |
| every other file | | under 7 each |

The floor of a split by file is the largest file. Four buckets (the three
largest alone, the rest together) would take about 75 s. The suite has
grown since (417 tests on 2026-12-16).

## What exists

- `kastellan run exec` prepares a copy at the source tip, locks it and runs
  a command in it. N copies would be N run directories, each with its lock.
- Each test already has its own scratch directory and `XDG_CONFIG_HOME`; the
  dashboard tests use port 0 or a random port.

## What would have to be built, as far as seen

- A bucket selector in the runner: `tests/run` takes only a name filter.
- One report from N: the gate accepts only a full, unfiltered, green report
  line of exactly the current commit. N bucket lines would have to count as
  one, and only when every bucket is there, on the same commit, clean at
  both ends and green.
- Cheap preparation of N copies: each needs `node_modules` (`npm ci` per
  copy, or hardlinked copies of one install).
- Readable output: per-bucket logs and one summary.

## What copies do not isolate

- Machine-wide process kills: `tests/test-report.sh` has
  `pkill -f 'sleep 31.37'`. Two such kills in `tests/run-elsewhere.sh`
  interrupted the first gate run elsewhere and were fixed in `470256d`.
  Harmless as long as a test file is in exactly one bucket.
- The shared npm cache, used by the release tests. Not checked.
- CPU: more buckets than cores slows every bucket.

## Open questions

- Scope: only the release gate in this repo, or a kastellan feature other
  projects get? Does it need a run directory, or should it also work on the
  Linux machine, which has none?
- Form: N run directories driven by a script, a `kastellan` command, or
  parallel jobs in one copy after all?
- Buckets fixed by file, or balanced from measured durations (which the
  report line does not record today)?
- How the gate's reuse rule reads a bucketed run.
- Whether the gain justifies it: the gate elsewhere is expected to take a
  little over three minutes; this saves two to three per release.
