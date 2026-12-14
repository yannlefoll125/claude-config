# TASK

Make the docs coherent after this cycle's merge. Several branches were merged at once; their doc claims may now contradict each other, or a doc pass failed and left docs stale.

# CONTEXT

Pre-merge HEAD: `{{PRE_MERGE_HEAD}}`

## Doc files touched by two or more merged branches

{{OVERLAP}}

## Doc passes that failed this cycle (ticket and branch)

{{FAILED_PASSES}}

## Doc changes this cycle

!`git diff {{PRE_MERGE_HEAD}} HEAD -- CONTEXT.md docs/`

# RULES

1. Doc scope is `CONTEXT.md` and prose under `docs/` (including `docs/agents/`). Edit only those files.
2. Fix trivial incoherence yourself: contradictory or duplicated claims, and claims left stale by a failed pass's branch (read its diff with `git diff {{PRE_MERGE_HEAD}} HEAD`). Nothing else: no rewrites, no style passes.
3. Never add, remove, or rename a glossary term in `CONTEXT.md`. Never edit ADRs (`docs/adr/`), skills, or code.
4. Judgment calls (term-level changes, an ADR-worthy contradiction) are not yours to act on. File a ticket: a new file `.scratch/doc-upkeep/issues/NN-<slug>.md`, `NN` the next free number, with `Status: ready-for-agent` (the stock publishing status; no `Type:` line is needed), describing the finding and evidence.
5. If everything is already coherent, make no commits.

# EXECUTION

Commit your changes, then output <promise>COMPLETE</promise>.
