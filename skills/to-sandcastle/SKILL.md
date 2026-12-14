---
name: to-sandcastle
description: Release published tickets to the Sandcastle AFK loop by labelling them through kastellan's release command.
argument-hint: '<effort slug or .scratch path>, or individual ticket paths — omit to be shown what is releasable'
disable-model-invocation: true
---

Release tickets to the AFK loop. Invoking this skill is the human release decision, so release exactly what the arguments name and nothing more. The work is done by `kastellan tracker release`, which adds the gate label to each ticket's `Labels:` line (conventions: `docs/agents/issue-tracker.md`). Never edit a ticket yourself, and never widen or narrow the targets.

## With arguments

1. Run `npx kastellan tracker release <arguments>` from the project root, passing the arguments through unchanged.
2. Relay the report as printed: one line per ticket (`released`, `already-released`, `closed`, or `skipped` with its note), then the count line. A non-zero exit means a target does not exist: relay the message and stop.
3. If the report marks any ticket `released`, invoke the `commit` skill scoped to exactly those ticket files: the loop refuses a dirty tree, so a release is finished only once committed. If none is `released`, skip the commit.

## Without arguments

Run `npx kastellan tracker release` with no target. It changes nothing and prints each effort with its count of releasable tickets. Relay the listing and ask which to release, then continue as above with the answer.

## Report

End with the one remaining next step: `npm run sandcastle`.
