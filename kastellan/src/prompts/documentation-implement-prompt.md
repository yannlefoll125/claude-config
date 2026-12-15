# TASK

Fix documentation ticket {{TASK_ID}}: {{ISSUE_TITLE}}

The ticket is the file at `{{TASK_ID}}` (a repo-relative path). Read it; if a `spec.md` sits beside its `issues/` directory, read that too.

Work exactly one ticket: this one.

Work on branch {{BRANCH}}. This branch is shared: earlier commits on it are other tickets' finished work. They stay. Do not revert, rewrite or redo them.

# CONTEXT

Here are the last 10 commits:

<recent-commits>

!`git log -n 10 --format="%H%n%ad%n%B---" --date=short`

</recent-commits>

# EXPLORATION

Read the docs the ticket names, then the code they describe. Every claim you write or keep must match the code. Follow the doc conventions and vocabulary of the project: read `CONTEXT.md` and the docs around the page you edit, and reuse their terms.

# TEST SCOPE

Run only tests that check the docs you changed, if any exist; never the whole suite. The one exception: the ticket's own text asks for a full run. Then the ticket wins.

# EXECUTION

Make the docs satisfy every acceptance criterion in the ticket. Edit docs only unless the ticket says otherwise.

If the docs already satisfy the ticket, change no doc. Record that finding in the ticket file under its `## Comments` heading (add the heading if missing): say what you checked and why it is already correct. Commit it.

# COMMIT

Make a git commit. The commit message must:

1. Start with `RALPH:` prefix
2. Name the ticket and what changed (or the finding, if the docs were already correct)
3. List the files changed

Keep it concise.

# THE ISSUE

Never close the ticket: leave its `Status:` line unchanged. The merger closes it after merge.

Once complete, output <promise>COMPLETE</promise>.

# FINAL RULES

ONLY WORK ON A SINGLE TICKET.
