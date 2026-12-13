# This repo's migration to the label gate

Type: grilling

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
