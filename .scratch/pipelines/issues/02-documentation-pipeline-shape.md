# Documentation pipeline shape

Type: grilling
Status: claimed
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
