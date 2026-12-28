# Release notes

Below 1.0 a release may break the entry's imports, the pipeline table format or the handler interface. Each release says here what to change.

## Unreleased
### Changed

- **Breaking: a hold list keeps tickets at a held status out of the loop**: before, any open status was releasable and plannable. Now `tracker release` skips a ticket whose `Status:` is on `tracker.hold` (default `ready-for-human`, `needs-triage`, `needs-info`) with the note `held: <status>`, and `tracker list` leaves it off the work list even when it carries the gate label, so a released ticket moved to a held status stops being planned. Change the status back to make it plannable again. To keep the old behaviour set `tracker.hold` to `[]` in `.sandcastle/kastellan.json`. New setting `tracker.hold` (env `KASTELLAN_TRACKER_HOLD`, comma-separated).

## 0.11.0
### Added

- **`maxParallelSandboxes` loop option**: caps how many ticket sandboxes are open at once, across all handlers; a handler's one-shot run through `ctx.run` also holds a slot. Waiting tickets stay in the same cycle and get slots in the order they asked. The loop prints the cap, and a line when a request waits and when it gets its slot. A value that is not a positive integer refuses the start. Without it nothing changes. Not a breaking change.
- **`--max-parallel` flag and `KASTELLAN_MAX_PARALLEL` variable**: set the cap per run or per machine. Order: flag, variable, option; the start line names the winner and only it is validated. A `KASTELLAN_MAX_PARALLEL=` line in `.sandcastle/.kastellan.env` works through the run-elsewhere launcher. Not a breaking change.

## 0.10.0
### Added

- **`tsx` is a dependency of the package**: installing `@ylefoll/kastellan` now brings `tsx`, which runs the command line and the entry file, so a consumer project no longer installs it separately. The README's set-up and the steps `kastellan init` prints no longer ask for it. Not a breaking change.

## 0.9.0
### Added

- **`kastellan run dir` and `kastellan run exec -- <command...>`**: `run dir` prints the resolved run directory (flag, environment, settings file) and exits non-zero, printing nothing, when none is set. `run exec` runs any command in the run copy at the source branch's tip, sharing the launcher's start of a run (lock, rescue of stranded commits, refresh, `.sandcastle/.env` copy when present, dependency install). It pushes nothing, lands nothing, writes no outcome report, and ignores a waiting result. The exit status is the command's own; **125** means the command was not run (no run directory, detached HEAD, run directory inside the main repo, foreign directory, held lock, failed refresh or install), with the reason on standard error. Not a breaking change.

## 0.8.0
### Added

- **The `runElsewhere` launcher**: wrap the loop's start in the thin entry, `await runElsewhere(() => startLoop({...}))`. With `--run-dir <dir>` or `KASTELLAN_RUN_DIR` set, the loop runs in a clone of the main repo at that directory, and its commits land in the source branch through `kastellan/run/<source branch>`. With neither set, the loop runs in place as before. Not a breaking change.
- **The settings file** `.sandcastle/.kastellan.env` in the main repo (git-ignored): `KASTELLAN_RUN_DIR` there sets the run directory (precedence: flag, environment, file), and its other `KASTELLAN_*` lines are loaded into the environment without overriding set variables. `resolveRunDir` is exported. Not a breaking change.
- **The dashboard follows the run directory**: with a run directory set (environment or settings file), it reads the status and audit files from the run copy; the tracker stays the main repo's. Not a breaking change.
- **One run at a time, stranded commits rescued**: the launcher holds `.kastellan-run.lock` (holder pid) in the run directory from before the refresh to after the landing; a live holder refuses the run, a dead one is taken over, and `kastellan run land|discard` refuse while it is held. Commits a killed launcher left in the run copy are pushed to the result branch before the reset, and the run then stops at the waiting-result refusal. Not a breaking change.
- **Run copy preparation**: a run elsewhere stops when the main repo has no `.sandcastle/.env`, copies that file over the run copy's at every run, runs a clean install (`npm ci`, or the pnpm/yarn/bun equivalent from the lockfile) when the copy has no `node_modules` or its lockfile changed since the last install (record: `kastellan-installed-lockfile` in the copy's git dir), and lists uncommitted main-repo changes. Not a breaking change, but a run elsewhere now needs `.sandcastle/.env`.
- **Outcome report and failed runs**: a run elsewhere pushes and lands its commits whether the loop returned, threw or was interrupted (SIGINT/SIGTERM), then prints an outcome report (`complete`/`failed`/`interrupted`, run directory, commits added, tickets set to `done`, logs path) and writes it to `.sandcastle/outcome-report.txt` in the run copy (git-ignored, replaced each run). A failed push or incomplete landing ends the process non-zero and names the step; the loop's error is rethrown. In-place runs print no report. Not a breaking change.
- **Results that could not land**: a landing that conflicts (merge left in progress), is refused by git (tree untouched) or finds the main repo off the source branch leaves the result on `kastellan/run/<branch>`, says so, names `kastellan run land` and ends non-zero. New commands `kastellan run land` (prints the stored report, then lands) and `kastellan run discard` (deletes the result branch); both do nothing when nothing waits. A run is refused while the result branch holds commits not in the source branch. Not a breaking change.

## 0.7.0

Nothing was recorded for this release.

## 0.6.0

Nothing was recorded for this release.

## 0.5.0
### Changed

- **Legs run focused tests**: the shipped `task` implement, review and document prompts and the `documentation` implement prompt tell the agent to run only the tests that cover what it changed, never the whole suite (unless the ticket's own text asks for a full run). A project that relied on the loop for full runs must gate elsewhere. Not a breaking change.

### Added

- **The `kastellan/loop` init template**: `kastellan init` writes the thin entry, the pipeline table, a coding standards stub, an env example, ignore rules and `kastellan.json` into `.sandcastle/`. It is the default; `--template` is now optional. The five upstream templates behave as before.
- **Worktree set-up follows the project**: the loop template picks the install command from the lockfile at the project root (`npm`, `pnpm`, `yarn`, `bun`), or writes no worktree block without a `package.json`.

## 0.4.0

### Breaking changes

| before | now | what to change |
| --- | --- | --- |
| `kastellan tracker list` printed every open ticket | prints the work list: open, released (carries `tracker.label`), unblocked, of a pipeline type | scripts that wanted every open ticket: use `listOpen()` or read the tracker files; `--types a,b` narrows the list |
| `kastellan board` | `kastellan dashboard` | rename the command; there is no alias |
| `board.port` in `.sandcastle/kastellan.json` | `dashboard.port` | rename the key |
| `KASTELLAN_BOARD_PORT` | `KASTELLAN_DASHBOARD_PORT` | rename the variable |
| `KASTELLAN_BOARD_PAGE` | `KASTELLAN_DASHBOARD_PAGE` | rename the variable |
| `kastellan init --board-port` | `kastellan init --dashboard-port` | rename the flag |
| `/api/board` | `/api/dashboard` | update clients |
| `kastellan/src/board/` | `kastellan/src/dashboard/` | update any path import |

There are no aliases for the old names.

### Added

- **The loop** (`startLoop`): plan, work by pipeline, merge, reconcile. A project's orchestrator becomes a thin entry that passes handlers, sandbox, worktree set-up, models and cycle cap.
- **Handlers**: `taskHandler` and `documentationHandler`, plus the `Handler` type for your own. Their prompts ship in the package.
- **The pipeline table** (`.sandcastle/pipelines.yaml`): per-pipeline models and iteration budgets, YAML anchors, per-leg `prompt` overrides. `--pipelines a,b` (after `--` on the npm line) runs a subset.
- **The release gate**: `kastellan tracker release` / `unrelease` and the `tracker.label` gate; the loop plans only released, open, unblocked tickets. `kastellan pipelines` lists pipeline names.
- **Library queries**: `listReady`, `listOpen`, `pipelineNames`, `loadPipelineTable`.
- **Start-up checks**: the loop refuses to start, naming the problem, on a bad table, bad settings, a table and handlers that disagree, a missing prompt file or an unknown `--pipelines` name.
