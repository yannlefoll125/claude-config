---
status: accepted
---

# The loop runs a pinned kastellan release, not the sources

This repo builds kastellan with its own AFK loop, and the loop merges tickets into the
checkout it runs from. While kastellan was an npm workspace, `node_modules/@ylefoll/kastellan`
was a link to `kastellan/`, so the loop ran whatever had just been merged: a bad merge could
leave the loop unable to start and unable to fix itself.

We separate sources from runtime. `kastellan/src/` is the source tickets edit. The runtime is
a packed release: tarballs are committed under `releases/`, and the root `package.json` pins
one with a `file:` dependency. The loop's entry is the only code that imports the package by
name, so it is the only code that runs the release. Advancing the pin is one manual commit
between runs (pack, install, commit); reverting it falls back.

## Consequences

- `kastellan/` is no longer an npm workspace. With a workspace of the same name, npm keeps
  linking the source whatever the dependency says, with no warning (`--install-links` does
  not help; an `overrides` entry fails with `EOVERRIDE`). The root carries `typescript` and
  `@types/node`, which the workspace used to hoist.
- Tests import the source by path, so a ticket's change is what gets tested. Fixtures that
  model consumer code keep the by-name import and map it to the source for the typecheck.
- A merge into `kastellan/src/` reaches the loop only when a release is cut and pinned.
- This repo consumes kastellan the way any other project does, which is also the shape it
  needs once kastellan moves to its own repository.

## Not covered yet

`.sandcastle/main.mts` and its prompt files are still read from the checkout, the prompts on
every cycle. They move into the kastellan package (loop, pipeline handlers and prompts
shipped in the release, a thin project-owned entry) in a later effort; the decisions are in
`.scratch/dogfooding/decisions.md`.

## Considered and rejected

- **A second git worktree at a known-good tag, with the loop run from it.** The line between
  pinned and live then depends on how each path in the entry happens to be written, and it
  uses git refs as release management.
- **Publishing to a registry.** Adds publishing and credentials for a package with one
  consumer.
