# TASK

Review the documentation changes on branch `{{BRANCH}}`. Several tickets were worked on this branch, one after another. Review the whole branch diff as one piece of work.

# CONTEXT

## Branch diff

!`git diff {{TARGET_BRANCH}}...{{BRANCH}}`

## Commits on this branch

!`git log {{TARGET_BRANCH}}..{{BRANCH}} --oneline`

# REVIEW PROCESS

1. **Check every claim against the code.** Open the code a changed doc describes. A claim the code does not back is wrong.
2. **Check each ticket's acceptance criteria.** Find the ticket files named in the commits; every criterion must be met by the docs as they now stand.
3. **Check the doc conventions.** Vocabulary, structure and tone follow `CONTEXT.md` and the neighbouring docs. Docs from different tickets must not contradict each other.

Do not run tests. Do not check coding standards. This is a documentation review.

# EXECUTION

Fix what is wrong in place, on this branch, and commit with a short message describing the fixes. Never change a ticket's `Status:` line.

If the docs are already correct, do nothing.

Once complete, output <promise>COMPLETE</promise>.
