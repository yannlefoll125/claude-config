# Spec: Sandcastle doc maintenance (Documenter + Reconciler)

Status: ready-for-human

Decisions record: `decisions.md` beside this spec (2026-12-09 grilling).

## Problem Statement

The Sandcastle loop implements, reviews, and merges tickets, but nothing in it
maintains the repo's documentation. Every merged ticket can silently invalidate
claims in `CONTEXT.md` or `docs/`, and the staleness accumulates until a human
notices — the loop produces code faster than its documentation is corrected,
which is exactly backwards for a repo whose docs steer the agents themselves.

## Solution

Documentation upkeep becomes part of the loop. After each ticket's review, a
**Documenter** agent in the same sandbox updates the docs that ticket's diff
invalidated, on the ticket branch, so doc corrections merge with the code that
caused them. After each merge phase, a **Reconciler** agent — run only when
merged branches collided on the same doc file or when a Documenter pass failed —
makes the concurrently written claims coherent. Anything beyond an agent's
mandate (term-level glossary changes, ADR-worthy contradictions) is escalated as
a HITL ticket for the user instead of acted on. Failures never block code: the
branch merges regardless, and the Reconciler picks up the slack.

## User Stories

1. As the repo owner, I want docs updated on the same branch as the code change that invalidated them, so that documentation and code merge atomically.
2. As the repo owner, I want the Documenter to run only when the branch is ahead of HEAD, so that no-op ticket runs don't spend a doc pass.
3. As the repo owner, I want the Documenter to run after the reviewer, so that docs describe the code as it will actually merge.
4. As the repo owner, I want a Documenter with nothing to correct to end successfully with no commits, so that the common case costs one short run and no churn.
5. As the repo owner, I want the Documenter barred from adding, removing, or renaming glossary terms, so that the curated vocabulary never drifts without my judgment.
6. As the repo owner, I want term-level or ADR-worthy findings filed as HITL tickets instead of acted on, so that judgment calls queue for me rather than being guessed at.
7. As the repo owner, I want HITL tickets published at `ready-for-human` in a standing doc-upkeep effort, so that the planner ignores them until I explicitly release one.
8. As the repo owner, I want a failed doc pass to never exclude a reviewed branch from the merge, so that prose problems cannot strand finished code.
9. As the repo owner, I want a thrown Documenter run retried a configurable number of times, so that transient sandbox or network failures self-heal.
10. As the repo owner, I want Incomplete and finally-Errored doc passes handed to the Reconciler with their ticket and branch context, so that the slack is picked up in the same cycle.
11. As the repo owner, I want the Reconciler to run only on doc-file overlap between merged branches or on failure flags, so that quiet cycles don't pay for an extra agent.
12. As the repo owner, I want the merger told to keep both sides' doc claims on conflict, so that no agent silently discards a branch's documentation during merge.
13. As the repo owner, I want a deterministic backstop HITL ticket when the Reconciler leg itself fails, so that no doc failure is ever silent.
14. As the repo owner, I want Documenter commits outside doc scope to raise a warning without failing the run, so that scope drift is visible but never blocks work.
15. As a board viewer, I want Documenter and Reconciler runs on the kastellan board with role, ticket, and outcome, so that doc work is as observable as code work.
16. As an auditor of the loop, I want doc-pass outcomes derived mechanically from commits, paths, and completion signals, so that no outcome depends on agent self-reporting.
17. As a future loop operator, I want doc maintenance to cost one FAST_MODEL run per merged ticket plus an occasional gated Reconciler, so that the extension respects the loop's accepted cost posture.
18. As the author of the agent docs, I want Documenter and Reconciler defined beside the existing tracker conventions, so that the loop's vocabulary stays in one place.

## Implementation Decisions

- **Doc scope** is `CONTEXT.md` plus `docs/` prose (including the agent docs).
  ADRs are never agent-written; skills are Payload and out of scope.
- **Documenter**: a third run in the per-ticket pipeline, in the same sandbox as
  implementer and reviewer, after the reviewer, inside the existing
  ahead-of-HEAD gate. FAST_MODEL, single iteration, no escalation tier (a
  no-commit run is success, so there is no "produced nothing" signal). Its
  commits are folded into the pipeline result alongside the implementer's and
  reviewer's. Kastellan judgment bag: role `documenter`, the ticket id, the
  model.
- **Outcome model**, derived mechanically, never self-reported:
  - *No doc impact*: completion signal emitted, zero commits → success.
  - *Docs updated*: completion signal, ≥1 commit, all paths in doc scope → success.
  - *Escalated*: commits add a file under the doc-upkeep HITL directory →
    success plus flag; may coexist with doc updates.
  - *Incomplete*: iteration budget exhausted without completion signal → soft
    failure.
  - *Errored*: the run threw → retried up to a configurable count (a constant
    beside the existing loop configuration, default 1 retry); still throwing →
    hard failure.
  - Overlay: any commit path outside doc scope and outside the HITL directory →
    console warning only; the outcome stands (kastellan's outcome vocabulary is
    binary, no warning state, no priority concept).
  - The branch merges whatever the doc-pass outcome; the Documenter leg is
    isolated so its rejection cannot reject the ticket pipeline.
- **Glossary policy**: the Documenter may correct a `CONTEXT.md` claim its own
  diff invalidated, never term-level changes; those become HITL tickets.
  Enforced by prompt discipline (not mechanically checkable).
- **Reconciler**: one post-merge run per gated cycle, on the host checkout like
  the merger (bind mount, no install hooks), FAST_MODEL, single iteration.
  Gate, computed in the orchestration main from the pre-merge HEAD captured
  before the merge phase: (a) two or more merged branches touched the same
  doc-scope file (file-level `git diff --name-only` intersection), or (b) any
  doc-pass failure flag from this cycle. Zero overlap and zero flags → the
  phase is skipped. Its prompt receives the cycle's doc diff scope and the
  failed passes' tickets and branches; it fixes trivial incoherence itself,
  commits, and files HITL tickets for judgment calls.
- **Backstop**: if the Reconciler leg fails, the orchestration main itself
  writes one HITL ticket deterministically (plain file write + commit, no
  agent), so no failure path is silent.
- **Merger**: unchanged except one prompt line — on doc-file conflicts, keep
  both sides' claims; the Reconciler reconciles the prose.
- **HITL tickets**: standing effort `doc-upkeep` in the tracker,
  `Status: ready-for-human`, `Type: task`, conventional `NN-` numbering.
  Writers: parallel Documenters (on their branches), the serialized Reconciler,
  the backstop. Duplicate-number races between parallel Documenters are
  accepted — ids are paths — and resolved at the user's review.
- **Vocabulary**: *Documenter* and *Reconciler* are defined in the agent docs
  beside the tracker conventions; the `CONTEXT.md` glossary stays
  distribution-domain only.
- **New prompts**: one Documenter prompt (templated with ticket id, title,
  branch) and one Reconciler prompt (templated with diff scope and failure
  flags), alongside the existing four.
- **Logic placement**: the mechanically testable parts — outcome
  classification, overlap-gate computation, backstop ticket writing, retry
  wrapper — live in a repo-local doc-maintenance module beside the
  orchestration main, which stays thin glue. This is the feature's single new
  seam.
- **Dogfooding**: no dark-launch flag. The feature is built in a single
  Sandcastle execution instance (the loaded main cannot self-activate mid-run;
  prompt-file edits do go live mid-run, which is harmless here). Tickets are
  chained with `Blocked by:` because every ticket edits the orchestration main.

## Testing Decisions

- Good tests here assert external behavior at the orchestration surface: which
  runs were invoked with which prompts and roles, what outcome was recorded,
  which branches merged, which files/tickets exist afterwards — never the
  internal phrasing of prompts or intermediate state.
- The doc-maintenance module is tested directly: outcome classification over
  scripted run results and fixture git repos (commits in/out of scope, HITL
  files, exhausted iterations), gate computation over fixture branch diffs,
  backstop ticket writing into a temp tracker.
- Pipeline behavior is tested through the existing scripted stand-in for the
  sandcastle module (prior art: the kastellan seam-2 tests with their scripted
  run results and failure injection): Documenter throws then retry succeeds;
  retry exhausts and the branch still merges; Incomplete flags reach the
  Reconciler; the Reconciler is skipped when the gate is cold.
- The orchestration main itself follows the existing pattern: a typecheck-only
  ported target under strict tsc, never executed in tests (prior art: the
  ported main files in the kastellan test suite).
- Shell-suite prior art exists for git-fixture and board assertions if an
  end-to-end slice is wanted, but the module + scripted-stand-in layers are the
  primary coverage.

## Out of Scope

- Exporting the result as a kastellan/sandcastle template, and any
  partial-template/extension mechanism (future feature; this bespoke tree is
  its basis).
- Feature-level acceptance gating in the orchestrator, and the AFK
  spec/ticket flow (both filed separately in the inbox).
- A priority concept for tickets, a warning state for the kastellan board, or
  any board UI changes.
- Hunk-level overlap detection for the Reconciler gate.
- Doc upkeep for skills (Payload) or ADR authorship by agents.
- Upstream sandcastle changes of any kind.

## Further Notes

- ADR 0011 accepts the loop's cost posture at current scale; this feature adds
  at most one FAST_MODEL single-iteration run per merged ticket plus a gated
  post-merge run, consistent with that posture.
- The Reconciler's file-level gate deliberately over-triggers (same file,
  different sections); that errs toward coherence and was chosen over hunk
  arithmetic.
- Mid-run behavior fact worth preserving: tsx loads the orchestration main
  once per execution, so merged code changes never affect a running loop, but
  prompt files are re-read per run and merged prompt edits take effect in the
  next cycle of the same execution.
