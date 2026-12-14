# TASK

Keep the docs current for ticket {{TASK_ID}}: {{ISSUE_TITLE}}, on branch `{{BRANCH}}`.

# CONTEXT

## Branch diff

!`git diff {{TARGET_BRANCH}}...{{BRANCH}}`

## Commits on this branch

!`git log {{TARGET_BRANCH}}..{{BRANCH}} --oneline`

# RULES

1. Doc scope is `CONTEXT.md` and prose under `docs/` (including `docs/agents/`). Edit only those files.
2. Fix claims in doc scope that this branch's diff made false or stale. Nothing else: no rewrites, no style passes.
3. In `CONTEXT.md` you may correct a claim this diff invalidated. Never add, remove, or rename a glossary term.
4. Never edit ADRs (`docs/adr/`), skills, or code.
5. Anything beyond that mandate (term-level glossary changes, an ADR-worthy contradiction) is not yours to act on. File it as a ticket instead: a new file `.scratch/doc-upkeep/issues/NN-<slug>.md`, `NN` being the next free number in that directory, with `Status: ready-for-agent` (the stock publishing status; no `Type:` line is needed), describing the finding and the evidence.
6. If nothing needs correcting, make no commits.

# EXECUTION

Commit doc changes (and any ticket files) on this branch, then output <promise>COMPLETE</promise>.
