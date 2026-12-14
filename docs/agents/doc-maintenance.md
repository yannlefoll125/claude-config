# Doc maintenance: Documenter and Reconciler

Two agents keep the docs true as the Sandcastle loop merges code. They live here, beside the tracker conventions, not in `CONTEXT.md` (which stays distribution-domain only).

Their logic and their prompts ship in the pinned kastellan release (`task-document-prompt.md` and `reconcile-prompt.md` in the package), not in this repo's `.sandcastle/` directory.

**Doc scope** is `CONTEXT.md` plus `docs/` prose, including these agent docs. ADRs are never agent-written. Skills are Payload and out of scope.

## Documenter

The last leg of the `task` pipeline (`document`), after the review leg, in the same sandbox, on the ticket branch. It runs only when the branch is ahead of HEAD. Its model is `task.document.model` in `.sandcastle/pipelines.yaml`; one iteration, no escalation. The `documentation` pipeline has no Documenter leg. It corrects doc claims the ticket's own diff invalidated, so docs merge with the code that caused them.

It may fix a `CONTEXT.md` claim its diff invalidated. It never adds, removes, or renames glossary terms (enforced by prompt, not mechanically). Term-level findings and ADR-worthy contradictions become tickets in `doc-upkeep`, filed at `Status: ready-for-agent` with no `Type:` line and no label (see `issue-tracker.md`).

## Reconciler

One post-merge run per gated cycle, on the host checkout (like the merger). Its model is `reconcilerModel` in `.sandcastle/main.mts`; one iteration. It makes concurrently written doc claims coherent, fixes trivial incoherence itself, commits, and files `doc-upkeep` tickets for judgment calls.

**Gate** (computed from the pre-merge HEAD captured before the merge phase). It runs only if:

- two or more merged branches touched the same doc-scope file (file-level `git diff --name-only` overlap; deliberately over-triggers), or
- any Documenter failure flag was raised this cycle.

Otherwise the phase is skipped. Its prompt gets the cycle's doc diff scope plus the ticket and branch of each failed pass.

## Outcome model

Doc-pass outcomes are derived from commits, paths, and the completion signal, never from agent self-report.

| Outcome | Condition | Result |
| --- | --- | --- |
| No doc impact | completion signal, zero commits | success |
| Docs updated | completion signal, ≥1 commit, all paths in doc scope | success |
| Escalated | commits add a file under `.scratch/doc-upkeep/issues/` | success plus flag; may coexist with doc updates |
| Incomplete | iteration budget used up, no completion signal | soft failure |
| Errored | the run threw, retried (default 1 retry), still throws | hard failure |

Overlay: a commit path outside doc scope and outside the `doc-upkeep` directory prints a console warning only. The outcome stands.

## Failure contract

- The branch merges whatever the doc-pass outcome. A Documenter failure never blocks code.
- Incomplete and Errored passes are flagged; the Reconciler picks up the slack in the same cycle.
- If the Reconciler leg itself fails, the loop writes one `doc-upkeep` ticket itself (plain file write and commit, no agent), at the same publishing status. No doc failure is silent.
- On a doc-file merge conflict, the merger keeps both sides' claims; the Reconciler reconciles the prose.
