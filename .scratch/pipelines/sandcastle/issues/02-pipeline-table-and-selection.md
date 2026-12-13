# 02: Pipeline table, start-up checks and `--pipelines`

**What to build:** A maintainer can read and tune the loop's routes in a
pipeline table: a YAML file in the orchestrator's directory with a required
`pipelines` key, under which each pipeline name holds that pipeline's
settings. Other top-level keys are allowed and ignored, so shared values
(model names as YAML anchors) have a home. The table ships with one
pipeline, `task`, whose bag carries today's constants as leg objects:
implement (model, iteration budget), escalation (model), review (model) and
document (model). The `task` handler reads its models and budget from that
bag; the planner, merger and reconciler models stay code constants.

Before any agent runs, the orchestrator refuses to start, naming what is
wrong, when: the table is malformed or lacks `pipelines`; the `pipelines`
subtree is not a record of records; a bag fails its handler's schema; a
table key has no handler; a handler has no table key.

`npm run sandcastle -- --pipelines a,b` selects the pipelines of the run
(flat, comma-separated, flag only, no environment variable); with no flag,
every table key. An unknown name refuses to start, naming it and listing the
valid names. The selected set is computed once at start-up and kept for the
cycle loop; it starts to filter work in the cutover ticket. See the spec's
"Pipeline table" and "Selection" decisions and user stories 1 to 11; the
contract comes from `../../issues/01-pipeline-table-contract.md`.

**Blocked by:** 01

**Status:** ready-for-human

**Type:** task

- [ ] The pipeline table file exists with a `task` pipeline whose bag
      reproduces today's models and iteration budget, model names defined
      once and reused through anchors.
- [ ] The `task` handler declares a schema for its bag and takes its models
      and budget from it; the loop's behaviour is unchanged.
- [ ] Start-up refuses with a clear message, and a non-zero exit, on each of:
      unparseable table; missing `pipelines`; a pipeline whose value is not
      a record; a bag failing its schema (naming the pipeline and the
      item); a table key without a handler; a handler without a table key.
- [ ] Unknown top-level keys beside `pipelines` are ignored.
- [ ] `--pipelines` accepts a comma-separated subset of the table keys;
      omitted means all keys; an unknown name refuses to start, naming it
      and listing the valid names.
- [ ] The need for `--` before the flag on the npm command line is
      documented where the loop is documented.
- [ ] Tests through the module's driver script cover table validation, each
      refusal and the selection.
- [ ] A new seam runs the real orchestrator entry in a fixture repo and
      asserts exit code and message for each start-up refusal, the unknown
      `--pipelines` name and the dirty tree; none of these paths starts an
      agent.
- [ ] The repo's strict typecheck and the full test suite pass.
