# @ylefoll/kastellan

AFK orchestrator pieces layered on `@ai-hero/sandcastle`: status recorder, audit trail, Kastellan Dashboard, release gate for a local-markdown tracker.

## Vocabulary

- **Kastellan Dashboard**: the web app, started with `kastellan dashboard`. It holds several boards.
- **board**: one view inside the Kastellan Dashboard.
- **tracker board**: the board that shows tracker tickets in columns by `Status:`. Each card shows the ticket's normalized type and one chip per label.
- **loop**: the cycle runner shipped in the package and started with `startLoop`: plan, work by pipeline, merge, reconcile, repeated until the work list is empty or the cycle cap is hit.
- **pipeline**: a named route a ticket takes, chosen by its type. It is a key under `pipelines:` in the pipeline table and is run by the handler of the same name.
- **handler**: the code that runs one pipeline: a name (the pipeline name and the ticket type it handles), an optional settings schema, its legs, and a run function.
- **leg**: one agent run inside a handler, such as `implement` or `review`. A leg has a default prompt file; the pipeline table can replace it.
- **work list**: the tickets the loop may plan: open, released, unblocked, and of a wanted type. `listReady` returns it; `kastellan tracker list` prints it.

## Tickets, types and the release gate

Tickets are markdown files under an `issues/` directory of an effort, below the tracker root (config `tracker.root`, default `.scratch`).

- `Status:`, `Type:`, `Labels:` and `Blocked by:` lines are read with bold markers and surrounding whitespace ignored. `Type:` is lowercased; `Labels:` is comma-separated and keeps its case.
- **Closed** means `Status:` is `done`, `resolved` or `wontfix`. Anything else, including no `Status:`, is open.
- **Effective type**: the `Type:` value; with no `Type:` line, `tracker.untyped` (default `task`). No alias map.
- **Unblocked**: every ticket on `Blocked by:` (same `issues/` directory) is closed. A blocker that matches no file keeps the ticket blocked.
- **Held**: an open ticket whose `Status:` is on the hold list (`tracker.hold`, default `ready-for-human`, `needs-triage`, `needs-info`; compared without regard to letter case or bold markers). A ticket with no `Status:` is not held. An empty list switches the hold off.
- **Released**: the ticket carries the gate label (`tracker.label`, default `Sandcastle`, matched case-insensitively) on its `Labels:` line.

### `kastellan tracker release [targets...] [--json]`

Labels tickets so the loop may plan them. A target is an effort slug (relative to the tracker root), an effort directory path, or a ticket file path; give several if you like. An effort covers only its own `issues/` directory, not its sub-efforts.

A ticket gets the label when it is open and its effective type is a pipeline name (see `kastellan pipelines`). Blocked tickets are labelled too. A held ticket is never labelled, whether reached through its effort or named by its path: it is `skipped` with the note `held: <status>` (`held: <status>, already released` when it already carries the label). To release it, change its `Status:` first. A held blocker keeps blocking and shows under the unreleased blockers. Other labels are kept. If there is no `Labels:` line, one is inserted right after `Status:` (same bold or plain style), else after the title.

Outcomes, one per ticket: `released`, `already-released`, `closed`, `skipped` (note: `no type`, `type <t> not handled by any pipeline`, or `held: <status>`). A path to a ticket of an unhandled type is refused the same way (`skipped`).

Text report: one line per ticket, `outcome  path  status  note`. The note says `blocked` and, if some blockers are not released, `blocked; unreleased blockers: 01, 02`. A count line ends the report (`3 ticket(s): 2 released, 1 closed`). `--json` prints the same entries as an array of `{ outcome, id, status, note }`.

With no target it changes nothing and prints each effort with its count of releasable tickets (open, not held, pipeline type, not yet labelled), as `effort  N releasable` lines (or JSON with `--json`).

Exit code 0, except non-zero when a target does not exist.

### `kastellan tracker unrelease <targets...> [--json]`

Same targets and report. Removes the gate label from every ticket carrying it, whatever its type or status. Outcomes: `unreleased`, `not-released`. The `Labels:` line is removed when the gate label was its only label. At least one target is required.

Both commands refuse (non-zero exit, message says the tracker is ungated) when `tracker.label` is empty.

### `kastellan tracker list [--types a,b]`

Prints the work list as a JSON array. Entries: `id` (path relative to the cwd), `title`, `status`, `type` (effective, never null), `blockedBy`, `labels`.

With no flag the type set is the pipeline names. `--types` narrows it to a comma-separated list; a name outside the pipeline names exits non-zero, naming it and listing the valid ones. Held tickets are left off, labelled or not, and so are tickets blocked by a held ticket; changing the status makes a labelled ticket plannable again. Ungated (`tracker.label` empty): every open, unheld, unblocked ticket of a wanted type.

`tracker view <id>` and `tracker close <id>` are unchanged.

### `kastellan pipelines [file]`

Prints the pipeline names, one per line: the keys under `pipelines:` in the pipeline table (default `.sandcastle/pipelines.yaml`, or `file`). A missing default file prints `task`. A file that exists but cannot be parsed, or has no `pipelines` object, is an error (exit 1). Only key names are read.

### Library queries

Exported from the package entry point:

- `listReady(types: string[], root?)`: the work list, as `Ticket[]`.
- `listOpen(root?)`: every open ticket of any type and effort, released or not, same entry shape.
- `pipelineNames(file?)`: what `kastellan pipelines` prints, as `string[]`.

## Set up a project

From nothing to a running loop:

1. Install the package: `npm install --save-dev @ylefoll/kastellan @ai-hero/sandcastle`. The package brings `tsx`, which runs the entry file.
2. Run `npx kastellan init`. It writes `.sandcastle/` with six files:
   - `main.mts`: the thin entry (see below). It starts the loop.
   - `pipelines.yaml`: the pipeline table, with the models and iteration budgets.
   - `CODING_STANDARDS.md`: a stub. The `task` review leg reads it; write your project's standards there.
   - `.env.example`: the variables the loop passes into its sandbox.
   - `.gitignore`: keeps `.env`, `logs`, `worktrees` and `status.json` out of git.
   - `kastellan.json`: the config (see Configuration). It holds only values that differ from the defaults, so it starts as `{}`.
3. Copy `.sandcastle/.env.example` to `.sandcastle/.env`. The sandbox clears its environment and passes in only the variables this file names. A blank value, as in `CLAUDE_CODE_OAUTH_TOKEN=`, takes the token from the shell the loop starts in, so no secret has to sit on disk.
4. Run the entry: `npx tsx .sandcastle/main.mts`. The first run needs a clean working tree and tickets on the work list. `--pipelines a,b` runs a subset.
5. To change models or iteration budgets, edit `.sandcastle/pipelines.yaml`. The planner, merger and reconciler models are in `main.mts`.

`kastellan init` prints these steps when it is done. `kastellan init --dashboard-port <n>` also writes `dashboard.port` into `kastellan.json`; `--recorder`, `--audit` and `--audit-commit` write their `kastellan.json` keys the same way.

### What the `kastellan/loop` template decides

`kastellan/loop` is the default, so `--template` is optional. It decides for the project:

- **Sandbox**: bwrap only. `--sandbox bwrap` is accepted; any other value is refused.
- **Worktree set-up**: the install command comes from the lockfile at the project root (`package-lock.json`: npm; `pnpm-lock.yaml`: pnpm; `yarn.lock`: yarn; `bun.lock` or `bun.lockb`: bun). A `package.json` alone means npm. With no `package.json` the entry has no `worktree` block.
- **Refused flags**: `--agent`, `--model` and `--image-name`. The loop chooses agents and models itself.
- **Existing set-up**: it refuses to run when `.sandcastle/` already exists. Nothing is written in any refusal.

### The upstream templates: the drop-in alternative

`--template` also takes `blank`, `simple-loop`, `sequential-reviewer`, `parallel-planner` and `parallel-planner-with-review`. These are Sandcastle's own loops, with kastellan instrumentation (the drop-in module below) added. They keep the `--agent`, `--model`, `--sandbox` and `--image-name` flags, and need `@ai-hero/sandcastle` 0.19.x installed. They do not use the kastellan loop, pipeline table or handlers.

## The loop

`startLoop(options)` runs the loop. Each cycle:

1. Takes one snapshot: the work list (for the selected pipelines) and the other open tickets (context).
2. Ends the run cleanly, without starting the planner, when the work list is empty.
3. Runs the planner. It orders the work-list tickets and infers extra dependencies; context tickets are read-only. The loop refuses a plan that names a ticket outside the work list, naming it, and stops with a non-zero exit.
4. Groups planned tickets by type and runs each handler concurrently. A failing handler does not cancel the others.
5. Runs the merger on every branch that is still ahead of the current branch, then closes the tickets the handlers returned (`Status: done`, label left in place).
6. Runs the reconciler gate and, when it fires, the reconciler. The Documenter and the reconciler keep the doc upkeep behaviour (outcomes read from git, a failed doc pass never blocks a merge, a backstop ticket).

Planner, merger and reconciler run one at a time, since they write the real checkout. The loop stops at `maxCycles` (default 100). It keeps its housekeeping: a leftover audit log alone is committed, stale `sandcastle/*` branches and worktrees at or behind HEAD are removed, and the audit log is committed at the end.

### The thin entry

A project owns a short entry file with no logic. It imports the loop and the handlers by name:

```ts
import { bwrap } from "@ai-hero/sandcastle/sandboxes/bwrap";
import { startLoop, taskHandler, documentationHandler } from "@ylefoll/kastellan";

await startLoop({
  handlers: [taskHandler, documentationHandler],
  sandbox: bwrap(),
  worktree: {
    hooks: { sandbox: { onSandboxReady: [{ command: "npm install" }] } },
    copyToWorktree: ["node_modules"],
  },
  plannerModel: "claude-fable-5",
  mergerModel: "claude-sonnet-5-5",
  reconcilerModel: "claude-sonnet-5-5",
  maxCycles: 100,
});
```

| option | meaning |
| --- | --- |
| `handlers` | the handlers the project uses: shipped ones by reference, its own beside them. Required. |
| `sandbox` | the Sandcastle sandbox provider. Required. |
| `worktree` | `hooks` run in each worktree sandbox; `copyToWorktree` lists files copied into it. Default none. |
| `plannerModel`, `mergerModel`, `reconcilerModel` | model names for those three runs. Required. |
| `maxCycles` | cycle cap. Default 100. |
| `maxParallelSandboxes` | the most ticket sandboxes open at once, whichever handler opened them; a handler's one-shot run through `ctx.run` also holds a slot while it runs. Tickets beyond the cap wait in the same cycle, served in the order they asked; the loop prints the cap at start, a line when a request waits and a line when it gets its slot. A positive integer, otherwise the loop refuses to start. Default none: no cap, no cap lines. Per machine or per run, the cap comes from the first of: the `--max-parallel <n>` (or `--max-parallel=<n>`) flag, the `KASTELLAN_MAX_PARALLEL` environment variable, this option. A `KASTELLAN_MAX_PARALLEL=<n>` line in `.sandcastle/.kastellan.env` arrives as the variable through the run-elsewhere launcher; the loop does not read that file, so a thin entry that does not wrap the loop in the launcher gets no settings-file support. The start line names the source that won; only that source is validated, and a bad value (`0`, `-1`, `2.5`, `abc`, empty, a flag with no value) refuses the start before the planner, naming the value and its source. |
| `pipelinesFile` | the pipeline table. Default `.sandcastle/pipelines.yaml` under `cwd`. |
| `cwd` | project directory. Default `.`. |
| `argv` | arguments to read `--pipelines` from. Default the process's own. |
| `sandcastle` | the Sandcastle module to drive. Default the real one. |

### The pipeline table

A YAML file (default `.sandcastle/pipelines.yaml`). Its root is an object with a required `pipelines` key: pipeline name to an object of settings items. Other top-level keys are ignored; use them as a home for anchors. Models are defined once with a YAML anchor and reused with an alias:

```yaml
models:
  fast: &fast claude-sonnet-5-5
pipelines:
  task:
    implement: { model: *fast, escalationModel: claude-opus-5-5, maxIterations: 100 }
    review: { model: *fast }
    document: { model: *fast }
  documentation:
    implement: { model: *fast, maxIterations: 20 }
    review: { model: *fast }
```

The loop checks only the structure (names, then items); the handler's own schema checks the meaning. A leg's settings are an object-valued item named after the leg. In it `prompt` is reserved: a path, relative to the project root, of a file that replaces that leg's default prompt.

### Running a subset: `--pipelines`

`npm run sandcastle -- --pipelines documentation` runs only the named pipelines (comma-separated) for the whole run. Without the flag every pipeline in the table runs. The `--` is required: without it npm swallows the flag. There is no environment variable.

### Start-up refusals

The loop prints what is wrong and exits non-zero, before any agent runs, on:

- a dirty working tree (a leftover audit log alone is committed, not refused);
- a missing, unparseable or malformed table, or one with no `pipelines` object;
- settings that fail their handler's schema (the message names the pipeline and the item);
- a table key with no registered handler ("has no registered handler");
- a registered handler with no table key;
- a handler that is malformed (needs a name and a run function; legs must map names to file paths; settings must be a schema; a name registered twice);
- a `prompt` item naming a file that does not exist (names the pipeline, the leg and the path);
- an unknown name in `--pipelines` (lists the valid names).

### Shipped handlers

**`task`** works each ticket in its own sandbox and branch, in parallel. A fast attempt runs first; when it throws or commits nothing and the branch is not ahead, one escalation attempt runs with the stronger model (using the implement prompt). When the branch is ahead, the review leg runs, then the Documenter leg. A failed doc pass raises a flag for the reconciler gate; it never blocks the merge. Untyped tickets go here.

| item | keys |
| --- | --- |
| `implement` | `model`, `escalationModel`, `maxIterations` |
| `review` | `model` |
| `document` | `model` |

**`documentation`** works all `Type: documentation` tickets of a cycle one after another in one sandbox on the fixed branch `sandcastle/documentation`, each seeing the earlier commits. A leg that throws or commits nothing is marked failed, its ticket stays open, and the next ticket runs. One review (one iteration) runs when the branch is ahead. No escalation, no Documenter leg. Only tickets that committed are closed at merge.

| item | keys |
| --- | --- |
| `implement` | `model`, `maxIterations` (all required) |
| `review` | `model` (required) |

### Prompts

Shipped in `src/prompts/` of the package and resolved from there, never from the project's working directory:

| leg | default prompt |
| --- | --- |
| `task` implement | `task-implement-prompt.md` |
| `task` review | `task-review-prompt.md` (reads the project's coding standards file) |
| `task` document | `task-document-prompt.md` |
| `documentation` implement | `documentation-implement-prompt.md` |
| `documentation` review | `documentation-review-prompt.md` |

Legs run focused tests: each prompt tells the agent to run only the tests that cover what it changed. The full suite is the project's own gate, outside the loop.

To replace one, name your own file on the leg's item in the table: `review: { model: *fast, prompt: .sandcastle/my-review.md }`. The loop refuses to start when that file is missing. The loop's own prompts (`plan-prompt.md`, `merge-prompt.md`, `reconcile-prompt.md`) are fixed: no table item overrides them.

### Writing a handler

A handler is an object passed in `handlers`:

```ts
import { z } from "zod";
import { shippedPrompt, type Handler } from "@ylefoll/kastellan";

export const myHandler: Handler = {
  name: "research",                       // pipeline name, table key and ticket type
  settings: z.object({ implement: z.object({ model: z.string() }) }),
  legs: { implement: ".sandcastle/research-prompt.md" },
  run: async (tickets, ctx, settings, prompts) => ({
    completed: [{ branch: "sandcastle/research-1", tickets: [{ id: tickets[0].id, title: tickets[0].plannedTitle }] }],
  }),
};
```

- `settings` is optional: a Standard Schema validator (zod works). It sees the table entry with the loop-owned `prompt` items removed.
- `legs` is optional: leg name to the default prompt file (a path from the project root, or an absolute one such as `shippedPrompt(name)` for a file shipped in the package).
- `run(tickets, ctx, settings, prompts)` gets the planned tickets of its type for the cycle (the work-list entry plus `plannedTitle` and `branch`), the validated settings, and one resolved absolute prompt path per leg. `ctx` has instrumented `run` and `createSandbox`, the `sandbox` provider, the `worktree` set-up, `agent(model)`, `isAheadOfHead(branch)` and `markFailed`.
- With `maxParallelSandboxes` set, `ctx.createSandbox` waits for a free slot and the sandbox holds it until it closes; `ctx.run` holds one while it runs. A handler that holds one ticket sandbox while it opens a second, or makes a one-shot run, can stall at a cap of 1. Neither shipped handler does.
- It returns `{ completed, docFlags? }`: the branches it finished, each with the tickets to close. It never merges or closes.

## Compatibility

Below 1.0 a release may break the entry's imports, the pipeline table format or the handler interface. `RELEASE-NOTES.md` in the package says what to change for each release. The loop refuses to start, naming the mismatch, when the table or a handler does not fit; a removed export fails at import and names itself. The table has no version field.

## Kastellan Dashboard

`kastellan dashboard [trackerRoot] [--port <n>]` serves the Kastellan Dashboard for the cwd project and prints `Dashboard listening on <url>`. The Sandcastle and audit tabs show only when `recorder` / `audit.enabled` are on.

The tracker board keeps plain `Status:` columns. Its JSON is served at `/api/dashboard`; each card has `labels: string[]` and the effective `type`.

`kastellan init --dashboard-port <n>` sets the port in `kastellan.json` (see Set up a project).

## Configuration

`.sandcastle/kastellan.json` (plain JSON, partial) over defaults, with env on top. An env name is `KASTELLAN_` plus the key path in upper case; an empty variable counts as not set.

| key | default | env | meaning |
| --- | --- | --- | --- |
| `tracker.root` | `.scratch` | `KASTELLAN_TRACKER_ROOT` | tracker root; the tracker CLI and the dashboard both use it |
| `tracker.label` | `Sandcastle` | `KASTELLAN_TRACKER_LABEL` | gate label; `""` means ungated |
| `tracker.hold` | `["ready-for-human", "needs-triage", "needs-info"]` | `KASTELLAN_TRACKER_HOLD` | statuses that keep an open ticket out of release and the work list; env is comma-separated; `[]` switches the hold off, set in the config file: an empty variable means "not set", so it cannot switch the hold off |
| `tracker.untyped` | `task` | `KASTELLAN_TRACKER_UNTYPED` | type of a ticket with no `Type:` line; `""` means no type, never listed or released |
| `dashboard.port` | `4173` | `KASTELLAN_DASHBOARD_PORT` | dashboard port (the `--port` flag wins) |

Because an empty env var means "not set", set the empty values (ungated, no untyped default) in the config file. `KASTELLAN_DASHBOARD_PAGE` points the dashboard at another page file.

## Breaking changes (0.4.0)

Also listed, with the loop's additions, in `RELEASE-NOTES.md`.

| before | now |
| --- | --- |
| `kastellan tracker list` printed every open ticket | prints the work list (open, released, unblocked, pipeline type); `--types a,b` narrows it |
| `kastellan board` | `kastellan dashboard` |
| `board.port` | `dashboard.port` |
| `KASTELLAN_BOARD_PORT` | `KASTELLAN_DASHBOARD_PORT` |
| `KASTELLAN_BOARD_PAGE` | `KASTELLAN_DASHBOARD_PAGE` |
| `kastellan init --board-port` | `kastellan init --dashboard-port` |
| `/api/board` | `/api/dashboard` |
| `kastellan/src/board/` | `kastellan/src/dashboard/` |
| `npm run board` (this repo) | `npm run dashboard` |

There are no aliases for the old names.

## Drop-in module

```ts
// before: import { run, createSandbox } from "@ai-hero/sandcastle";
import { run, createSandbox, setCycle, markFailed } from "@ylefoll/kastellan/dropin";
```

Same-shaped `run` / `createSandbox` as sandcastle. Importing it reads
`.sandcastle/kastellan.json` plus `KASTELLAN_*` env, derives session facts, and starts
recording. Also exported: `config` (the loaded config).

- `setCycle(cycle, max?)` — optional; advances the plan cycle on dashboard and audit.
- `markFailed(tag)` — marks a finished run failed on the live dashboard.

Bagless runs are already instrumented (role = run `name`, else `"agent"`). The bag only
improves metadata.

## Judgment bag

Every `run(...)`, `sandbox.run(...)` and `createSandbox(...)` accepts an optional
`kastellan` field (type `Meta`). All fields optional:

| field | meaning |
| --- | --- |
| `role` | any string; `planner`, `implementer`, `reviewer`, `merger` get special dashboard treatment |
| `model` | model name (sandcastle providers do not expose it, so pass it) |
| `ticket` | ticket id the run works on |
| `branch` | branch the run works on (`createSandbox` defaults it to the sandbox branch) |
| `escalatesFrom` | `RunTag` of the run this one replaces |
| `assess` | `(result) => AuditFacts`; outcome-time overrides |

On `createSandbox`, the bag sets defaults for every `run` on that sandbox; a per-run bag wins.

## Result tag and escalation

Every instrumented result carries `result.kastellan: RunTag` (`{ runId, auditId }`).
Escalation idiom:

```ts
const fast = await run({ name: "impl-fast", /* ... */, kastellan: { role: "implementer", model: "haiku", ticket: id } });
if (fast.commits.length === 0) {
  markFailed(fast.kastellan);                    // red on the live dashboard
  await run({ name: "impl-strong", /* ... */,
    kastellan: { role: "implementer", model: "opus", ticket: id, escalatesFrom: fast.kastellan } });
}
```

## Assess

`assess` returns `AuditFacts` (`{ outcome?: "finished" | "failed"; completionSignal?; commits?; linesChanged? }`),
merged over the wrapper's own facts. Returning `outcome: "failed"` marks the audit record failed
and drops completion info. Errors inside `assess` are swallowed.

```ts
kastellan: { role: "implementer", assess: (r) => (r.commits.length === 0 ? { outcome: "failed" } : {}) }
```

## `instrument()`

`instrument(sandcastleModule, config)` is the factory behind the drop-in; use it when you
need explicit session/paths. Returns `{ run, createSandbox, setCycle, markFailed }`.
`createDropin(sc, opts)` does the same with config loading.
