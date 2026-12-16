# Run the loop elsewhere: decisions

Grilling session of 2026-12-16. Goal: let the AFK loop run in a directory other
than the main repo, first to get it off the slow `/mnt/d` mount onto the WSL
native filesystem. Remote and CI runs are out of scope.

## Decisions

- **Q1 Shape**: the loop runs in a second full git clone (the "run copy"). Not
  relocated worktrees (Sandcastle 0.19.0 hard-codes `<repo>/.sandcastle/worktrees`),
  not a `--target` option threaded through kastellan.
- **Q2 Deliverable**: a single command automates the whole run (prepare the copy,
  `.env`, `npm ci`, run, bring results back).
- **Q3 Source of truth**: the main repo, wherever it lives, is the single source
  of truth. The run copy is disposable. Nothing here is specific to Windows.
- **Q4 Scope**: a generic kastellan capability, shipped through a kastellan
  release. Content travels by git only (clone in, push out).
- **Q5 Coverage**: the loop only. Releasing from elsewhere is a later CI topic.
- **Q6 Sync out**: the run copy pushes its result to a branch in the main repo.
  Amended by Q15: the launcher then lands it automatically.
- **Q7 Divergence**: landing fast-forwards when it can, otherwise makes a merge
  commit, and stops only on a conflict, which is left to the user.
- **Q8 Run copy lifetime**: kept between runs. Each start fetches and hard-resets
  it to the source ref; `npm ci` runs only when `package-lock.json` changed. A
  missing copy is recreated.
- **Q9 Invocation**: from the main repo only. Source is that repo and its current
  branch. Scope is another directory on the same machine. CI is out of scope: it
  looked like a similar shape during the session but is different enough. A
  run-location entry point is not planned.
- **Q10 `.sandcastle/.env`**: plain file copy from the main repo into the run
  copy at each refresh, overwriting. A missing source file stops the run before
  anything starts.
- **Q11 Dirty main repo**: warn (list the uncommitted files, say the run uses the
  last commit of the current branch) and proceed.
- **Q12 Failed or interrupted run**: the result is always pushed, whatever the
  outcome, with an outcome report (complete, failed or interrupted, and the
  tickets merged). If the launcher was killed before pushing, the next refresh
  pushes the unpushed commits before resetting. Landing shows the report.
- **Q13 Artefacts**: `status.json` and `logs/` stay in the run copy. The
  dashboard started in the main repo reads the same run-directory setting and
  shows the run copy's state. The launcher prints the log path at the end.
- **Q14 Run directory setting**: `KASTELLAN_RUN_DIR`, from a gitignored
  `.sandcastle/.kastellan.env` in the main repo. Precedence: `--run-dir` flag,
  process environment, file. Absent everywhere: the loop runs in place as today.
  The file is read only by the launcher, is never copied to the run copy, and may
  hold any `KASTELLAN_*` override. The launcher warns when the file is tracked.
- **Q15 Result branch**: one result branch per source branch, named
  `kastellan/run/<source branch>` (`kastellan/run/master` today). A flat
  `kastellan/run` would block per-branch names later, since a ref cannot be both
  a branch and a prefix. At the end of a run the
  launcher pushes it, prints the outcome report, then lands it into the branch
  the run started from (Q7 rule). Same behaviour and same downsides as the
  in-place loop: no review point before the source branch moves. Manual landing
  is the fallback when the automatic one stops. A new run is refused while
  the result branch holds unlanded commits (land or discard first). No opt-out flag
  for now. Branching is to be refined later.
- **Q16 Concurrency**: the launcher holds a lock in the run directory for the
  whole run; a second start is refused. A lock whose process is gone is stale and
  taken over.

## Facts the decisions rest on

- Every path the loop uses derives from the process cwd, so the loop runs
  unmodified in a clone (`kastellan/src/loop.mts`, `tracker.ts:21,38`,
  `dropin.mts:20-25`).
- The loop never pushes; the merger merges into the current branch of its
  checkout (`prompts/merge-prompt.md`).
- `status.json`, `audit.jsonl` and `logs/` paths are configurable through
  `.sandcastle/kastellan.json` or `KASTELLAN_*` variables (`config.mts:20,76`).

## Not verified

- What the reconcile step does with a ticket merged but not yet closed when a
  run was interrupted.

## Related notes

- `.scratch/inbox/wsl-libvirt-sandbox.md:46-57` lists the costs of a mirror clone.
- `.scratch/leg-test-scope/decisions.md:41-42` deferred "worktrees off `/mnt/d`".
- ADR 0013 rejected running the loop from a second git worktree; a clone is a
  different thing.
