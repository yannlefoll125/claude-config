# 03: Pipeline table and `--pipelines` selection

**What to build:** The loop reads a **pipeline table**: a YAML file whose
`pipelines` section names the pipelines a project runs and carries each
one's settings. The table and the registered handlers must agree, each
handler's settings are checked against its own schema before anything runs,
and the validated settings are handed to the handler's run function. A
`--pipelines a,b` flag narrows a run to the named pipelines; with no flag
every pipeline in the table runs. The selected set is what every work-list
query of the run asks for. See the spec's "Pipeline table", "Start-up" and
"Selection" decisions and user stories 9, 24 to 33 and 35.

**Blocked by:** 02

**Status:** done

**Type:** task

- [ ] The start function takes the pipeline table location, defaulting to
      the standard location the package already defines.
- [ ] The table's root is an object with a required `pipelines` key; other
      top-level keys are allowed and ignored. The `pipelines` subtree is
      checked for structure only: pipeline name to item name to any JSON
      value.
- [ ] Values shared through YAML anchors reach the handlers resolved.
- [ ] Start-up refuses, with a non-zero exit and before any agent runs, on:
      a missing table; an unparseable table; a table failing the envelope;
      settings that fail their handler's schema (naming the pipeline and the
      item); a table key without a registered handler; a registered handler
      without a table key. Each refusal names what is wrong.
- [ ] A handler without a settings schema receives its table settings
      unvalidated; a handler with one receives the validated result.
- [ ] `--pipelines` is read with the standard argument parser, flat and
      comma-separated, from the process arguments by default (replaceable by
      a caller, for tests). No environment variable.
- [ ] With the flag, only the named pipelines are worked for the whole run:
      tickets of other pipelines are neither in the work list nor handed to
      a handler. Without it, every table key is selected.
- [ ] An unknown name in `--pipelines` refuses to start, naming it and
      listing the valid names.
- [ ] The selected names are the type set of every work-list query and are
      what the planner receives as the selected pipelines.
- [ ] Tests at the loop's start function cover each refusal, anchors,
      settings reaching a stub handler, selection with and without the flag,
      a ticket of an unselected pipeline left alone, and the unknown name.
- [ ] Nothing in the project's sandcastle directory (`.sandcastle/`), the
      `/to-sandcastle` skill or the agent docs (`docs/agents/`) is added,
      edited or removed. The test tables are fixtures.
- [ ] The package typechecks strict and the full test suite passes.

## Comments

Completed by Sandcastle.
