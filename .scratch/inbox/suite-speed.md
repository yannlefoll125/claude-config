# Draft: the suite takes ten minutes

Status: needs-triage
Date: 2026-12-15
Author: Claude (session: kastellan-init-loop, release 0.5.0)

Left aside on purpose when test scope per leg was decided
(`.scratch/leg-test-scope/decisions.md`): legs no longer run the whole suite,
so the cost is now paid once per release gate, not once per ticket.

## Measured

- Full suite, WSL at `/mnt/d/git/claude-config`, 2026-12-15: 340 tests in
  9 min 24 s inside a loop worktree; 341 tests in 10 min 23 s at the release
  gate. About 1.7 s per test.
- The 12 tests of one file took six seconds, so the cost is spread, not one
  slow test. Per-file durations have not been measured.

## Suspected causes, none measured

- The checkout is on the Windows drive seen through WSL, where file
  operations are slow; each test builds a scratch project and many run `git`,
  `tsx`, `tsc` or `npm pack`.
- `tests/run` runs every test in its own subshell, one after another.
- Cold starts of `tsx` and `tsc` in many tests.

## Ideas

- Measure per-file durations first.
- Run tests in parallel in the runner; they are already isolated per
  subshell with their own scratch directory.
- Compare with the Linux machine, where the checkout is on a native
  filesystem.
