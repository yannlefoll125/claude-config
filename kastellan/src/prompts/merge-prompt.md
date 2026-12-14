# TASK

Merge the following branches into the current branch:

{{BRANCHES}}

For each branch:

1. Run `git merge <branch> --no-edit`
2. If there are merge conflicts, resolve them intelligently by reading both sides and choosing the correct resolution
   - On conflicts in doc files (`CONTEXT.md`, `docs/`), keep both sides' claims; a later pass reconciles the prose

After all branches are merged, make a single commit summarizing the merge.

# CLOSE ISSUES

For each branch that was merged, close its ticket. Each issue below is listed as `<path>: <title>`; the path is the ticket file. In that file:

1. Set the `Status:` line to `done` (keep the line's existing markdown formatting); leave the `Labels:` line alone
2. Append `Completed by Sandcastle.` under the `## Comments` heading (add the heading if missing)

Commit the ticket updates once all merged tickets are closed.

Here are all the issues:

{{ISSUES}}

Once you've merged everything you can, output <promise>COMPLETE</promise>.
