# Pipeline table + run selection contract

Type: grilling
Status: resolved

## Question

Define the contract of the pipeline table and run selection for `main.mts`:

- Which knobs a v1 `pipelines.json` entry carries (prompt file, max
  iterations, escalation on/off, review prompt, documenter leg on/off,
  within-pipeline concurrency, ...), applying the routes-not-variations
  principle (map Notes): path logic stays code, route data goes in the table.
- Where the file lives and its name; zod validation at startup.
- The keys-as-authority contract: workable types are exactly the table's keys;
  `/to-sandcastle` reads them via the kastellan CLI with a missing-file
  fallback to `task` only.
- Run selection mechanics: `--pipelines A,B,C` (flat subset, default all keys
  — decided, see decisions.md item 9): flag vs env spelling, unknown-key
  behavior, how the selection reaches the plan prompt and `listReady`.
- Within-pipeline concurrency is an independent knob from run selection —
  state it so nobody conflates the axes.

Leanings already recorded: decisions.md items 8–10.

## Answer

Resolved 2026-12-10 via a one-by-one grilling walk. Core reframe mid-walk: no
global knob schema — the file parameterizes *namespaces*; orchestration shape
lives only in code. "Simple config with in-code knobs AND complex config with
out-of-code knobs" are both expressible; the contract mandates neither.

1. **File**: `.sandcastle/pipelines.yaml` — YAML, chosen over JSON for
   anchors/merge keys as the constants mechanism (model names etc. defined
   once, reused across bags; reuse resolves at parse, invisible to code).
   Root schema: object with a required `pipelines` key; unknown top-level
   sibling keys are permitted and ignored (anchor homes today, a possible
   `orchestrator:` section later — possible, not mandated). Envelope zod on
   the `pipelines` subtree only:
   `Record<PipelineName, Record<ConfigurationItemName, JSONValue>>` —
   structure, never meaning.
2. **Namespace handlers, no global knob set**: each pipeline key is a
   namespace handled by code in `main.mts` — a registry
   `Record<string, { config?: ZodSchema; run(issue, cfg) }>`. Today's phase-2
   body becomes the `task` handler; ticket 02 writes `documentation`. The
   per-namespace bag schema is **optional for handler authors but
   conventional** — both v1 handlers declare one (AI-developed, so cheap).
   Startup refuses on: envelope failure, bag-schema failure, or key/handler
   drift in either direction (file key without handler, handler without file
   key). Below the item names, nesting is the handler's own business (e.g.
   named legs as object-valued items, sharing anchored fragments).
3. **Models**: model-to-use is configuration — bags carry model items as
   their handlers define, deduplicated via anchors. v1 keeps
   `PLAN_MODEL`/`FAST_MODEL`/`ESCALATION_MODEL` as code constants for the
   non-pipeline roles (planner/merger/reconciler); the open root schema makes
   moving them into an `orchestrator:` section a later additive change.
4. **Axes independent**: `--pipelines` selects which namespaces run each
   cycle; within-pipeline concurrency is each handler's own concern (code or
   bag item). No generic concurrency knob.
5. **Selection spelling**: flag-only —
   `npm run sandcastle -- --pipelines a,b` via `node:util` parseArgs (the
   `--` is required, ticket 04); flag omitted → all table keys. No env var.
6. **Unknown selection key**: refuse to start, naming the unknown key and
   listing the valid ones — consistent with every other startup guard.
7. **Plumbing**: the selected set is computed once in `main.mts` and reaches
   both channels: kastellan's `listReady(types)` (open, unblocked,
   `ready-for-agent`, normalized `Type:` ∈ set) and the plan prompt as a
   `PIPELINES` promptArg. Which channel drives ticket choice is ticket 03's
   decision; neither is foreclosed.
   *Superseded in part 2026-12-13*: the `listReady` definition here is
   replaced by the planner pre-filtering answer
   (`03-planner-prefiltering.md`, item 9: label gate, not `ready-for-agent`).
8. **Keys-as-authority CLI**: `kastellan pipelines [file]`, optional
   positional path defaulting to `.sandcastle/pipelines.yaml`, prints the
   `pipelines:` keys one per line. Missing file prints exactly `task`;
   an unparseable file errors rather than falling back (fallback means "no
   table yet", never "table ignored"). This command is where kastellan takes
   its first runtime dependency (`yaml`).
