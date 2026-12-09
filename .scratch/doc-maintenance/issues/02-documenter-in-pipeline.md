# 02: Documenter in the ticket pipeline

**What to build:** After a ticket's review, a Documenter agent runs in the
same sandbox on the ticket branch and keeps the docs that ticket's diff
invalidated current, so doc corrections merge with the code that caused them.
A new Documenter prompt (templated with ticket id, title, branch) instructs
it: update doc-scope files only; fix `CONTEXT.md` claims its own diff
invalidated but never add, remove, or rename a glossary term; file anything
beyond its mandate (term-level changes, ADR-worthy contradictions) as a HITL
ticket under the standing `doc-upkeep` effort at `Status: ready-for-human`,
`Type: task`, conventional `NN-` numbering. The run is FAST_MODEL, single
iteration, no escalation tier, carrying a kastellan judgment bag (role
`documenter`, ticket, model) so it appears on the board. Its leg is isolated:
a thrown run is retried via the module's wrapper, and whatever the final
doc-pass outcome, the ticket pipeline still succeeds and the branch still
merges — a failed pass is marked failed on the board, recorded for the cycle's
failure flags, and an out-of-scope commit logs a console warning. Documenter
commits are folded into the pipeline result alongside the implementer's and
reviewer's. The merger prompt gains one line: on doc-file conflicts, keep both
sides' claims for later reconciliation.

**Blocked by:** 01 (Doc-maintenance module).

**Type:** task

**Status:** done

- [ ] Scripted-pipeline tests (fake sandcastle module): Documenter throws then retry succeeds; retries exhaust and the branch still merges with the pass marked failed; a no-commit run is recorded as success
- [ ] Documenter runs only inside the ahead-of-HEAD gate, after the reviewer, in the same sandbox
- [ ] Documenter commits appear in the pipeline result passed to the merge phase
- [ ] Failure flags (Incomplete/final-Errored, with ticket and branch) are collected for the cycle
- [ ] Typecheck-only ported main updated and `tsc --strict` clean

## Comments

Completed by Sandcastle.
