# 03: Reconciler phase: gated post-merge coherence pass with backstop

**What to build:** After the merge phase, a Reconciler agent makes
concurrently written doc claims coherent — but only when the cycle warrants
it. The orchestration main captures pre-merge HEAD before the merge phase and
computes the gate in the doc-maintenance module: run when two or more merged
branches touched the same doc-scope file (file-level diff-name intersection
against pre-merge HEAD), or when any Documenter pass this cycle ended
Incomplete or finally Errored; otherwise skip the phase entirely. When it
runs, the Reconciler executes on the host checkout like the merger (bind
mount, no install hooks), FAST_MODEL, single iteration, with a kastellan bag
(role `reconciler`). Its prompt receives the cycle's doc diff scope
(pre-merge HEAD) and the failed passes' tickets and branches; it fixes
trivial incoherence itself and commits, and files HITL tickets in the
standing `doc-upkeep` effort for judgment calls. If the Reconciler leg itself
fails, the orchestration main deterministically writes one backstop HITL
ticket (plain file write and commit, no agent), so no doc failure path is
silent.

**Blocked by:** 02 (Documenter in the pipeline).

**Type:** task

**Status:** done

- [ ] Gate unit tests: overlap on a shared doc file triggers; disjoint doc files don't; a failure flag triggers with zero overlap; cold gate skips the phase (asserted via scripted-pipeline test)
- [ ] Reconciler prompt receives diff scope and failure flags; runs only when gated in
- [ ] Backstop ticket is written and committed when the Reconciler run fails, and names the failed passes
- [ ] Scripted-pipeline test: Documenter failure in phase 2 reaches the Reconciler's prompt args in the same cycle
- [ ] Typecheck-only ported main updated and `tsc --strict` clean

## Comments

Completed by Sandcastle.
