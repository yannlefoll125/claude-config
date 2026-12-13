# Types used by a bare `kastellan tracker list`

Type: grilling
Status: resolved

## Question

`kastellan tracker list` returns the `listReady` set (planner pre-filtering
answer, item 3), but `listReady(types)` needs a type set and the CLI is called
bare by scaffolded upstream prompts. Which types does it use with no argument:
`task` only, or every key in `.sandcastle/pipelines.yaml` (keys-as-authority,
table-contract answer item 8; missing file means `task`)? Is there a flag to
narrow it, and how does that interact with the untyped-ticket default?

## Answer

Resolved 2026-12-13 via a one-by-one grilling walk.

1. **Bare default is the table keys**: with no argument,
   `kastellan tracker list` selects the same set `kastellan pipelines` prints:
   every key under `pipelines:` in `.sandcastle/pipelines.yaml`; missing file
   means `task`; an unparseable file errors instead of falling back
   (table-contract answer, item 8). In a stock project a released ticket whose
   `Type:` has no pipeline is therefore not listed, the same rule `main.mts`
   applies.
2. **Narrowing flag**: `--types a,b`, flat and comma-separated, passes through
   to `listReady(types)`. A name that is not a table key exits non-zero,
   naming it and listing the valid keys, as `--pipelines` does in `main.mts`.
3. **Untyped tickets**: the untyped default (`task`) is applied before the
   type filter, so an untyped ticket is listed exactly when `task` is in the
   selected set, and its `type` field in the output reads `task`, never null.

Rejected: `task` only regardless of the table (a project with a table would
always need the flag); no type filter when no table exists ("missing file"
would mean two different things); an unvalidated flag (a typo would look like
"nothing released"); a null `type` in the output (consumers would have to
apply the default themselves).
