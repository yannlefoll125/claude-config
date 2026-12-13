# Documentation pipeline shape

Type: grilling
Status: resolved
Blocked by: 01

## Question

Fix the documentation pipeline's route, expressed per ticket 01's contract as
the `documentation` namespace handler in `main.mts` plus its own config bag in
`.sandcastle/pipelines.yaml` (bag shape is this ticket's to define — there is
no global knob set):

- Serial or parallel within a cycle? (Doc tickets collide on the same files;
  serializing them mostly starves the reconciler, which may be the point.)
- Reviewer leg: keep a cheap one with a doc-specific review prompt, or none?
- Opus escalation: keep or drop? (An empty doc attempt is more likely "nothing
  to do" than "too hard".)
- Iteration budget for the implement leg.
- Does a doc-branch merge still arm the reconciler gate?
- Documenter leg: off (the work *is* docs) — confirm.
- Kastellan role/board treatment for the doc-ticket implementer: reuse
  `implementer` or a distinct role?

Context: v1 documentation tickets are hand-authored only (decisions.md item 7);
doc-upkeep stays `Type: task` (item 3).

## Answer

Resolved 2026-12-13 via a one-by-one grilling walk. The `documentation` route:
every documentation ticket of a cycle runs serially on one shared branch,
followed by one doc-specific review; no escalation, no Documenter leg.

1. **Concurrency**: one sandbox and one shared branch per cycle for all
   documentation tickets. They run in plan order, each seeing its
   predecessors' commits, so they never conflict with each other. The shared
   branch runs alongside the `task` pipelines. The handler tracks which
   tickets committed so the merger closes only those.
2. **Reviewer leg**: one run (1 iteration, fast model) over the shared branch
   after all its tickets, with a doc-specific prompt: check every claim
   against the code, the tickets' acceptance criteria and the doc
   conventions.
3. **Escalation**: dropped. The implement prompt tells the agent that when
   the docs already satisfy the ticket it records that finding in the ticket
   file and commits it, so the ticket completes and is closed at merge. An
   attempt with no commit at all is a failure: marked failed, ticket left
   open, the serial run moves on to the next ticket.
4. **Iteration budget**: `maxIterations` is a bag item, 20 in this repo.
5. **Reconciler gate**: the shared branch enters the overlap check like any
   branch; the reconciler runs when it and a `task` branch touched the same
   doc file in the same cycle. No special case.
6. **Documenter leg**: off. The pipeline therefore never raises a
   doc-failure flag.
7. **Kastellan roles**: reused. Each ticket's leg reports as `implementer`
   with its ticket id; the review reports as `reviewer` with the shared
   branch and no ticket. No kastellan change.
8. **Bag shape**: `implement: { model, maxIterations }` and
   `review: { model }`, both required by the bag schema, models shared
   through YAML anchors. Prompt file paths are constants in the handler: a
   prompt is part of the route.
9. **Prompt contents** (map fog, cleared): no further decision ticket. The
   behaviours in items 1 to 3 are the prompts' requirements; the sandcastle
   spec lists them and the implementation ticket writes the wording, adapting
   the existing implement and review prompts.
10. **Spec runs** (map fog, cleared): two `/to-spec` runs on the map, one per
    half, keeping the two-sub-effort structure (decisions.md item 2). A
    single spec for both halves was considered and rejected. Order: kastellan
    half first, since the sandcastle half consumes it (the recommendation;
    the user answered "two runs" without restating the order).

Rejected: one documentation ticket per cycle; parallel branches as in `task`;
reusing the code review prompt or no reviewer; keeping escalation; distinct
kastellan roles; `promptFile` items in the bag; flat bag items.

Consequences for the spec (inferences, not separately grilled): the planner's
per-ticket branch name is ignored for documentation tickets, the handler
names the shared branch itself; a bad early commit is inherited by later
tickets on the branch, which the single review is the check for.
