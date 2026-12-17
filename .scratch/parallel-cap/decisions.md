# Parallel cap: decisions

Grilling of 2026-12-17 on limiting how many implementations the loop runs at once. Nothing is built yet.

## Starting point

The loop has no limit today. Every ticket the planner returns for a cycle starts at once (`kastellan/src/task-handler.mts`, `Promise.allSettled` over the tickets), each with its own sandbox, worktree, `node_modules` copy and `npm install`. The documentation handler runs its tickets one at a time in one sandbox, alongside the task handler.

## Decisions

1. **Purpose.** The cap protects machine load and account usage together: never more than N sandboxes alive at once. Merge conflicts stay the planner's job, through its blocking rules.
2. **Mechanism.** Tickets over the cap queue inside the same cycle and wait for a free slot. The plan is not cut, so there is still one planner run and one merge per cycle. Waiting tickets start from the same base commit as the first ones.
3. **Scope.** One global cap, enforced in the loop's `createSandbox`, which every handler goes through. A slot is taken when a sandbox is created and freed when it closes. The documentation sandbox counts as one. Handler code does not change. The handler interface doc must say that a handler opening a second sandbox while holding its first can stall at a cap of 1.
4. **Default.** With no cap set, the loop stays unlimited, as today. The release is non-breaking.
5. **Setting.** An optional `LoopOptions` field, `maxParallelSandboxes`, set in `.sandcastle/main.mts` next to `maxCycles`. The pipeline table format is untouched.
6. **Per-machine override.** Same chain as the run directory, first match wins: the `--max-parallel` flag, then `KASTELLAN_MAX_PARALLEL` in the environment, then a `KASTELLAN_MAX_PARALLEL=` line in `.sandcastle/.kastellan.env`, then the `main.mts` value. `runElsewhere` already loads the other `KASTELLAN_*` lines of that file into the environment and runs the loop in the same process, so the loop only reads the flag and the environment variable.
7. **Visibility.** Console only: a line when a sandbox request waits for a slot and when it gets one, with the running count and the cap. The dashboard is unchanged; waiting tickets stay invisible there until they start.
8. **Edge rules.** A cap that is not a positive integer (`0`, `-1`, `2.5`, `abc`), from any source, makes the loop refuse to start, before the planner runs, with a message naming the source. Slots are granted first-come, which for task tickets is the planner's order. There is no value meaning "unlimited": a machine cannot lift a cap set in `main.mts`, only replace it with another number.
9. **Values.** No file sets a cap. This repo's `main.mts` stays without one; each machine sets `KASTELLAN_MAX_PARALLEL` in its own `.sandcastle/.kastellan.env`. The `kastellan init` template shows the option as a commented line.

## Left out on purpose

- Showing waiting tickets on the dashboard as queued (recorder, `status.json` and the page): a possible follow-up.
- Per-handler caps.
- Deferring tickets over the cap to the next cycle.
