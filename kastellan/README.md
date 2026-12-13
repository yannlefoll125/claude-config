# @ylefoll/kastellan

AFK orchestrator pieces layered on `@ai-hero/sandcastle`: status recorder, audit trail, dashboard.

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
