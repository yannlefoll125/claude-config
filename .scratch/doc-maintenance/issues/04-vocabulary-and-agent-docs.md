# 04: Vocabulary and agent docs for Documenter, Reconciler, doc-upkeep

**What to build:** The loop's new vocabulary and conventions, documented where
agents and humans will find them. *Documenter* and *Reconciler* are defined in
the agent docs beside the existing tracker conventions — role, when each runs,
the five-outcome model, the gate, and the failure-handling contract (branch
merges regardless; Reconciler picks up slack; backstop ticket as last resort).
The standing `doc-upkeep` effort is documented in the issue-tracker
conventions: who writes into it (parallel Documenters on their branches, the
serialized Reconciler, the orchestrator backstop), its publishing status
(`ready-for-human`, `Type: task`, invisible to the planner until released),
and the accepted duplicate-number race with the user's review as the dedupe
point. The `CONTEXT.md` glossary stays distribution-domain only and is not
touched.

**Blocked by:** 03 (Reconciler phase).

**Type:** task

**Status:** done

- [ ] Documenter and Reconciler are defined in the agent docs with their outcome model, gates, and failure contract
- [ ] The doc-upkeep standing effort and its conventions are documented in the issue-tracker doc
- [ ] CONTEXT.md is unchanged
- [ ] Doc lint/validation suite passes

## Comments

Completed by Sandcastle.
