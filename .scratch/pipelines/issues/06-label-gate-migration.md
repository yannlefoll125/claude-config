# This repo's migration to the label gate

Type: grilling
Status: resolved

## Question

This repo releases tickets by flipping `Status:` to `ready-for-agent` through
`/to-sandcastle`; kastellan will gate on `Labels: Sandcastle` instead (planner
pre-filtering answer, items 8 to 12). Decide how this repo moves over:

- Does `/to-sandcastle` add the label instead of flipping `Status:`, do both,
  become a thin wrapper over `kastellan tracker release`, or go away?
- Does `/to-tickets` here keep publishing at `ready-for-human`, or revert to
  the stock `ready-for-agent` now that the label is the gate?
- What happens to tickets already at `ready-for-agent` without the label?
- Which docs change (`docs/agents/issue-tracker.md`, the AFK-loop section,
  CLAUDE.md blocks), and which half carries the work, or is it its own
  follow-up outside the two specs?

Constraint: kastellan works on top of the stock local-markdown tracker and
needs no cooperation from any skill; nothing decided here may reintroduce
that dependency.

## Answer

Resolved 2026-12-13 via a one-by-one grilling walk. Direction: this repo stops
being a special case and runs the same out-of-the-box path as any consuming
project.

1. **`/to-sandcastle`** becomes a thin wrapper over the CLI: it runs
   `kastellan tracker release`, relays the CLI's report, then does the commit
   step. It no longer edits tickets; all release rules live in kastellan. The
   skill depends on kastellan, never the reverse.
2. **Publishing status** reverts to stock: tickets are born
   `ready-for-agent` (meaning fully specified) and wait for the label. The
   hand-written "Ticket publishing status" rule in `CLAUDE.md` and the
   AFK-loop section of `docs/agents/issue-tracker.md` are rewritten to match.
3. **`Type: task` requirement dropped**: this repo sets no opt-out, so
   untyped tickets count as `task`. `Type:` lines are written only where they
   differ (documentation, and wayfinder research/prototype/grilling). The
   tracker doc's "add `Type: task`" rule goes. This reverses the assumption in
   the planner pre-filtering answer (item 12) that this repo would opt out.
4. **Carried by the sandcastle half**, as one cutover with `main.mts` moving
   to `listReady`: skill, docs and orchestrator must switch together or the
   loop finds nothing to work.

Facts found: no ticket is at `ready-for-agent` or `ready-for-human` today, so
there is no in-flight ticket to migrate; anything published before the
cutover is released afterwards with the release command. The "Release commit"
rule in `CLAUDE.md` stays (the wrapper keeps the commit step).

Consequences for the spec (inferences, not separately grilled): the
Documenter and Reconciler, which file doc-upkeep tickets at
`ready-for-human` with `Type: task`, follow the new publishing rule; the
map's Destination still says tickets land at `ready-for-human`, which holds
until this cutover ships.

Spun off: what the release command itself checks is a kastellan-half
decision, ticketed as "Release command rules".
