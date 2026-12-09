# Sandcastle doc maintenance — grilling decisions

Decisions from the 2026-12-09 grilling walk (Documenters + post-merge Reconciler).
Input for `/to-spec`; this file is the record, the chat recap is disposable.

## Feature summary

Keep repo documentation current from inside the Sandcastle loop: a per-ticket
**Documenter** agent updates docs on the ticket branch after the reviewer, and a
post-merge **Reconciler** agent makes concurrently-written doc claims coherent and
escalates judgment calls as HITL tickets.

## Decisions

1. **Doc scope**: `CONTEXT.md` + `docs/` prose (including `docs/agents/`). ADRs are
   never agent-written — an ADR-worthy finding becomes a HITL ticket. Skills are
   Payload, out of scope.
2. **Target**: this repo's bespoke `.sandcastle/` tree only. Exporting as a
   kastellan/sandcastle template (or a partial-template/extension concept) is a
   separate future feature that uses this bespoke work as its basis. (Fact: upstream
   sandcastle 0.19 templates are premade `.sandcastle/` trees in a closed, hard-coded
   registry — no third-party extension point exists.)
3. **Naming**: *Documenter* (per-ticket, runs in the ticket's sandbox after the
   reviewer, gated on `isAheadOfHead`, commits ride the branch) and *Reconciler*
   (post-merge, serialized, on the host checkout like the merger). Both terms get
   defined in `docs/agents/` beside the tracker conventions — `CONTEXT.md ## Language`
   stays distribution-domain only.
4. **Glossary edit policy**: the Documenter may fix a `CONTEXT.md` claim its own
   diff invalidated, but never add, remove, or rename a term; term-level changes
   become HITL tickets. Enforced by prompt discipline.
5. **Documenter outcome model** (all mechanically derivable in `main.mts`):
   - *No doc impact* — promise emitted, zero commits → success (the common case).
   - *Docs updated* — promise emitted, ≥1 commit in doc scope → success.
   - *Escalated* — commits include a new HITL ticket file → success + flag; may
     coexist with doc updates.
   - *Incomplete* — iteration budget exhausted without promise → soft failure.
   - *Errored* — run threw → retried a configurable number of times (const next to
     `MAX_ITERATIONS`, default 1 retry); still throwing → hard failure.
   - Overlay: commits outside doc scope (and outside the HITL dir) → **warning only**
     (console; kastellan board/audit vocabulary is binary finished/failed, no prio).
   - The branch **merges regardless** of doc-pass outcome; orchestration always
     continues. `FAST_MODEL`, no escalation (a no-commit run is success, so there is
     no "produced nothing" signal to escalate on), `maxIterations: 1`.
6. **Slack pickup**: the Reconciler's gate extends to any Incomplete/final-Errored
   doc pass; it receives the affected tickets/branches as prompt args and finishes
   the doc pass post-merge or files the HITL ticket. If the Reconciler leg itself
   fails, `main.mts` deterministically writes one backstop HITL ticket.
7. **Reconciler gate**: run when (a) ≥2 merged branches touched the same doc file —
   file-level `git diff --name-only <pre-merge-HEAD>..<branch> -- CONTEXT.md docs/`
   intersection, pre-merge `HEAD` captured in `main.mts` and also handed to the
   Reconciler as its diff scope — or (b) any doc-pass failure flag (decision 6).
   Zero overlap and zero flags → skip the phase that cycle.
8. **Merger stays mechanical**: one added prompt line — for doc-file conflicts, keep
   both sides' claims; the Reconciler reconciles the prose.
9. **Dogfooding**: no dark-launch flag. The feature is built in a single sandcastle
   execution instance with enough iterations (`tsx` loads `main.mts` once, so merged
   code changes cannot self-activate mid-run; prompt-file edits do go live mid-run —
   known, harmless here). Feature-level acceptance gating is a potential future
   orchestration extension, out of scope. Ticket cut: chain all tickets with
   `Blocked by:` — every ticket edits `main.mts`, so parallel scheduling would
   guarantee merge conflicts.
10. **HITL tickets**: standing effort dir `.scratch/doc-upkeep/issues/NN-<slug>.md`,
    `Status: ready-for-human`, `Type: task` (invisible to the planner until released
    via `/to-sandcastle`). Writers: parallel Documenters (on their branches), the
    serialized Reconciler, the `main.mts` backstop. Duplicate-`NN` races between
    parallel Documenters are accepted — ids are paths, and the user's
    `ready-for-human` review is the dedupe/renumber point.

## Resulting role vocabulary

- **Documenter**: per-ticket doc-maintenance agent; updates docs on the ticket
  branch after review; files HITL tickets for changes beyond its mandate.
- **Reconciler**: post-merge doc-coherence agent; gated (decision 7); fixes trivial
  incoherence itself, escalates judgment calls as HITL tickets; picks up failed
  Documenter passes.
