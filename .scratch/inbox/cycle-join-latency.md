# Draft: fast tickets wait for the slowest pipeline in their cycle

Status: needs-triage
Date: 2026-12-11
Author: Claude (session: intent-migration release)

Deferred on purpose (user, 2026-12-11): a potential optimisation to consider,
not to act on now — the orchestrator is not mature enough yet for this to be
worth looking at.

## Idea

The Sandcastle loop works in cycles: plan, run every planned ticket's pipeline
in parallel, then one merger merges all finished branches, then plan again. The
pipelines of a cycle are joined before anything merges, so a cycle lasts as long
as its slowest pipeline.

Observed on 2026-12-11 with two efforts released side by side, one complex
(`intent-migration`) and one simple. The simple effort is paced by the complex
one, twice over:

- A simple ticket that finishes early sits unmerged until the long ticket
  beside it has finished its implement, review and documenter legs.
- The planner runs only at the start of a cycle, so the simple effort's next
  ticket cannot be picked until that whole cycle has merged. A short chain of
  simple tickets advances one ticket per cycle, at the complex effort's pace.

The planner's overlap inference lengthens the effect: it serialised four
`intent-migration` tickets that all edit Apply, so that effort contributes one
long ticket to each of several consecutive cycles.

The alternative shape is to merge each branch when its own pipeline finishes
and re-plan at that point, instead of at a cycle boundary.

## Open questions for triage

- Is the wait large enough in practice to matter? Measure from the audit trail
  (per-ticket pipeline end versus merge time) before designing anything.
- Merges still have to be serialised against each other, and the reconciler
  works on a cycle's merged set today. What replaces the cycle as its unit?
- Re-planning per finished branch runs the planner more often, and the planner
  is already the loop's largest cost (ADR-0011). Can it be re-run only when a
  merge could unblock something?
- A branch that merges while others are still running changes their base. Do
  running pipelines need to pick that up, or is the merger's conflict handling
  enough?
- Does this belong with the `pipelines` effort's out-of-scope "staged or
  sequential pipeline runs", or is it a separate effort?
