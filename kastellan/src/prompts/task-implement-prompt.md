# TASK

Fix issue {{TASK_ID}}: {{ISSUE_TITLE}}

The ticket is the file at `{{TASK_ID}}` (a repo-relative path). Read it; if a `spec.md` sits beside its `issues/` directory, read that too.

Only work on the issue specified.

Work on branch {{BRANCH}}. Make commits and run tests.

# TEST SCOPE

Run only the tests that cover what you changed; do not run the whole suite. The one exception: the ticket's own text asks for a full run. Then the ticket wins.

Name the tests you ran (the filter or the test files) in the commit message, so "tests pass" is never read as a full-suite result.

# CONTEXT

Here are the last 10 commits:

<recent-commits>

!`git log -n 10 --format="%H%n%ad%n%B---" --date=short`

</recent-commits>

# EXPLORATION

Explore the repo and fill your context window with relevant information that will allow you to complete the task.

Pay extra attention to test files that touch the relevant parts of the code.

# EXECUTION

If applicable, use RGR to complete the task.

1. RED: write one test
2. GREEN: write the implementation to pass that test
3. REPEAT until done
4. REFACTOR the code

# COMMIT

Make a git commit. The commit message must:

1. Start with `RALPH:` prefix
2. Include task completed + PRD reference
3. Key decisions made
4. Files changed
5. Blockers or notes for next iteration

Keep it concise.

# THE ISSUE

If the task is not complete, append what was done and what remains under the ticket file's `## Comments` heading and commit that on this branch.

Leave the ticket's `Status:` line unchanged — closing happens later, after merge.

Once complete, output <promise>COMPLETE</promise>.

# FINAL RULES

ONLY WORK ON A SINGLE TASK.
