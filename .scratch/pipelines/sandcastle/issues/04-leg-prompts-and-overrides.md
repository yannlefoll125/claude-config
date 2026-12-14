# 04: Leg prompts and table overrides

**What to build:** A handler declares its **legs**, each with a default
prompt file, and the loop gives the handler's run function one resolved
prompt per leg. A project can replace the prompt of one leg by naming its
own file in the pipeline table: a leg's settings are the object-valued item
named after the leg, and `prompt` inside it is reserved for a path relative
to the project root. The loop checks every resolved prompt exists before
any agent runs. The loop's own three prompts stay fixed in the package: no
table item overrides them. See the spec's "Handler interface", "Pipeline
table" and "Start-up" decisions and user stories 17 and 19 to 22.

**Blocked by:** 03

**Status:** done

**Type:** task

- [ ] A handler can declare legs, each with a default prompt file. A handler
      that declares none still works.
- [ ] The run function receives, for each declared leg, the prompt to use as
      an absolute path: the default when the table says nothing, the
      project's file when the leg's settings carry a `prompt` item.
- [ ] A `prompt` item is a path relative to the project root. It is the
      loop's to read: a handler's settings schema does not have to declare
      it, and declaring a schema does not make it fail.
- [ ] Start-up refuses, with a non-zero exit and before any agent runs, when
      a `prompt` item names a file that does not exist, naming the pipeline,
      the leg and the path. A missing default prompt refuses in the same
      way.
- [ ] Nothing in the table changes the plan, merge or reconcile prompt.
- [ ] Tests at the loop's start function cover the default, an override, a
      missing override and a leg left alone while another is overridden,
      with a stub handler that declares legs.
- [ ] Nothing in the project's sandcastle directory (`.sandcastle/`), the
      `/to-sandcastle` skill or the agent docs (`docs/agents/`) is added,
      edited or removed.
- [ ] The package typechecks strict and the full test suite passes.

## Comments

Completed by Sandcastle.
