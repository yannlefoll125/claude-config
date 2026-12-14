# 05: Work list: `listReady` and the new `tracker list`

**What to build:** One query answers "what may the loop work now". The
**work list** for a set of types is every ticket that is open, released
(any open ticket when the tracker is ungated), unblocked, and whose effective
type is in the set. The orchestrator calls it as `listReady(types)`, exported
from the package entry point; `kastellan tracker list` prints it as JSON,
which replaces the command's "all open tickets" meaning and gives scaffolded
prompts the release gate without edits. With no flag the CLI's type set is
the pipeline names (the `kastellan pipelines` set); `--types a,b` narrows it,
and a name outside that set is refused. A second exported query returns every
open ticket of any type and effort, released or not, with the same entry
shape, for the orchestrator to use as planner context. See the spec's
"Library queries" and "CLI" decisions and user stories 25 to 28 and 33 to 39.

**Blocked by:** 04

**Status:** done

**Type:** task

- [ ] `kastellan tracker list` prints only tickets that are open, carry the
      gate label, have every blocker closed, and have an effective type
      among the pipeline names.
- [ ] An unreleased ticket, a closed ticket, a ticket with an open blocker
      and a ticket of a type no pipeline handles are each absent from the
      list.
- [ ] With no pipeline table the bare list selects `task`; with a table it
      selects every key; an unparseable table is an error.
- [ ] `--types a,b` narrows the list; a name that is not a pipeline name
      exits non-zero, naming it and listing the valid names.
- [ ] An untyped ticket appears exactly when `task` (or the configured
      untyped default) is selected, and its `type` reads that value, never
      null; with an empty untyped default it never appears.
- [ ] In ungated mode the label is not required.
- [ ] Entries carry `id` (the cwd-relative path), `title`, `status`, `type`,
      `blockedBy` and `labels`.
- [ ] `listReady(types)` is exported from the package entry point and returns
      the same entries the CLI prints for the same types.
- [ ] An open-ticket query is exported and returns every ticket that is not
      closed, whatever its type, effort or label, with the same entry shape.
- [ ] Tests at the CLI seam cover the gate, blocking, types, `--types`, the
      unknown name, table present / missing / unparseable, ungated mode and
      the untyped default; the driver-script seam covers the two library
      queries. Existing tests asserting the old list meaning are updated.
- [ ] The package typechecks strict and the full test suite passes.

## Comments

Completed by Sandcastle.
