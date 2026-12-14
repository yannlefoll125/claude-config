# @ylefoll/kastellan

AFK orchestrator pieces layered on `@ai-hero/sandcastle`: status recorder, audit trail, Kastellan Dashboard, release gate for a local-markdown tracker.

## Vocabulary

- **Kastellan Dashboard**: the web app, started with `kastellan dashboard`. It holds several boards.
- **board**: one view inside the Kastellan Dashboard.
- **tracker board**: the board that shows tracker tickets in columns by `Status:`. Each card shows the ticket's normalized type and one chip per label.
- **work list**: the tickets the loop may plan: open, released, unblocked, and of a wanted type. `listReady` returns it; `kastellan tracker list` prints it.

## Tickets, types and the release gate

Tickets are markdown files under an `issues/` directory of an effort, below the tracker root (config `tracker.root`, default `.scratch`).

- `Status:`, `Type:`, `Labels:` and `Blocked by:` lines are read with bold markers and surrounding whitespace ignored. `Type:` is lowercased; `Labels:` is comma-separated and keeps its case.
- **Closed** means `Status:` is `done`, `resolved` or `wontfix`. Anything else, including no `Status:`, is open.
- **Effective type**: the `Type:` value; with no `Type:` line, `tracker.untyped` (default `task`). No alias map.
- **Unblocked**: every ticket on `Blocked by:` (same `issues/` directory) is closed. A blocker that matches no file keeps the ticket blocked.
- **Released**: the ticket carries the gate label (`tracker.label`, default `Sandcastle`, matched case-insensitively) on its `Labels:` line.

### `kastellan tracker release [targets...] [--json]`

Labels tickets so the loop may plan them. A target is an effort slug (relative to the tracker root), an effort directory path, or a ticket file path; give several if you like. An effort covers only its own `issues/` directory, not its sub-efforts.

A ticket gets the label when it is open and its effective type is a pipeline name (see `kastellan pipelines`). Blocked tickets are labelled too. Any `Status:` value counts as open unless closed. Other labels are kept. If there is no `Labels:` line, one is inserted right after `Status:` (same bold or plain style), else after the title.

Outcomes, one per ticket: `released`, `already-released`, `closed`, `skipped` (note: `no type`, or `type <t> not handled by any pipeline`). A path to a ticket of an unhandled type is refused the same way (`skipped`).

Text report: one line per ticket, `outcome  path  status  note`. The note says `blocked` and, if some blockers are not released, `blocked; unreleased blockers: 01, 02`. A count line ends the report (`3 ticket(s): 2 released, 1 closed`). `--json` prints the same entries as an array of `{ outcome, id, status, note }`.

With no target it changes nothing and prints each effort with its count of releasable tickets (open, pipeline type, not yet labelled), as `effort  N releasable` lines (or JSON with `--json`).

Exit code 0, except non-zero when a target does not exist.

### `kastellan tracker unrelease <targets...> [--json]`

Same targets and report. Removes the gate label from every ticket carrying it, whatever its type or status. Outcomes: `unreleased`, `not-released`. The `Labels:` line is removed when the gate label was its only label. At least one target is required.

Both commands refuse (non-zero exit, message says the tracker is ungated) when `tracker.label` is empty.

### `kastellan tracker list [--types a,b]`

Prints the work list as a JSON array. Entries: `id` (path relative to the cwd), `title`, `status`, `type` (effective, never null), `blockedBy`, `labels`.

With no flag the type set is the pipeline names. `--types` narrows it to a comma-separated list; a name outside the pipeline names exits non-zero, naming it and listing the valid ones. Ungated (`tracker.label` empty): every open, unblocked ticket of a wanted type.

`tracker view <id>` and `tracker close <id>` are unchanged.

### `kastellan pipelines [file]`

Prints the pipeline names, one per line: the keys under `pipelines:` in the pipeline table (default `.sandcastle/pipelines.yaml`, or `file`). A missing default file prints `task`. A file that exists but cannot be parsed, or has no `pipelines` object, is an error (exit 1). Only key names are read.

### Library queries

Exported from the package entry point:

- `listReady(types: string[], root?)`: the work list, as `Ticket[]`.
- `listOpen(root?)`: every open ticket of any type and effort, released or not, same entry shape.
- `pipelineNames(file?)`: what `kastellan pipelines` prints, as `string[]`.

## Kastellan Dashboard

`kastellan dashboard [trackerRoot] [--port <n>]` serves the Kastellan Dashboard for the cwd project and prints `Dashboard listening on <url>`. The Sandcastle and audit tabs show only when `recorder` / `audit.enabled` are on.

The tracker board keeps plain `Status:` columns. Its JSON is served at `/api/dashboard`; each card has `labels: string[]` and the effective `type`.

`kastellan init` takes `--dashboard-port <n>`.

## Configuration

`.sandcastle/kastellan.json` (plain JSON, partial) over defaults, with env on top. An env name is `KASTELLAN_` plus the key path in upper case; an empty variable counts as not set.

| key | default | env | meaning |
| --- | --- | --- | --- |
| `tracker.root` | `.scratch` | `KASTELLAN_TRACKER_ROOT` | tracker root; the tracker CLI and the dashboard both use it |
| `tracker.label` | `Sandcastle` | `KASTELLAN_TRACKER_LABEL` | gate label; `""` means ungated |
| `tracker.untyped` | `task` | `KASTELLAN_TRACKER_UNTYPED` | type of a ticket with no `Type:` line; `""` means no type, never listed or released |
| `dashboard.port` | `4173` | `KASTELLAN_DASHBOARD_PORT` | dashboard port (the `--port` flag wins) |

Because an empty env var means "not set", set the empty values (ungated, no untyped default) in the config file. `KASTELLAN_DASHBOARD_PAGE` points the dashboard at another page file.

## Breaking changes (0.4.0)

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
