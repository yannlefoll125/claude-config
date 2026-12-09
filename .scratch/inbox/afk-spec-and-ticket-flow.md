# Draft: AFK spec + ticket flow — grilling as the only HITL gate

Status: needs-triage
Date: 2026-12-09
Author: Claude (session: doc-maintenance grilling)

## Idea

Next orchestrator extension after doc maintenance: collapse the manual
middle of the main flow. Today the flow is

    grilling (HITL) → /to-spec (HITL) → /to-tickets (HITL) → review → /to-sandcastle → AFK loop

In practice the user accepts `/to-spec`'s recommendations (including test
seams) and agrees with `/to-tickets`' ticket cut nearly every time. The only
step where their judgment actually changes the outcome is the grilling.

Target flow:

    grilling (HITL) → everything else AFK → user reviews tickets before release (or not even that)

i.e. once a grilling's decisions are persisted (e.g. a `decisions.md`), the
spec and ticket cut are produced autonomously with recommendations
auto-accepted, leaving at most a final look before `/to-sandcastle`.

## Open questions for triage

- `/to-spec` and `/to-tickets` are `disable-model-invocation` by design
  (main-flow handback rule in CLAUDE.md). Automating them means either
  relaxing that gate behind an explicit opt-in, or giving the orchestrator
  its own spec/ticket phases that reuse the skills' bodies — decide which,
  and what the opt-in looks like.
- Where does the automation live: a new Sandcastle phase upstream of the
  planner, or a separate command the user fires once per feature
  ("grill-to-release")?
- Does the ticket-review gate stay (`ready-for-human` then manual
  `/to-sandcastle`), or does the user's acceptance of the grilling recap
  authorize publishing straight to `ready-for-agent`?
- Relation to the "feature-level acceptance gating" extension noted in
  `.scratch/doc-maintenance/decisions.md` (decision 9) — same family of
  orchestrator extensions, possibly one effort.
