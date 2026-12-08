---
name: to-sandcastle
description: Release published tickets to the Sandcastle AFK loop by setting their Status to ready-for-agent.
argument-hint: '<effort slug or .scratch path>, or individual ticket paths — omit to be shown what is releasable'
disable-model-invocation: true
---

Release tickets to the AFK loop: flip their `Status:` to `ready-for-agent`, the one status `npm run sandcastle` works from (conventions: `docs/agents/issue-tracker.md`). Publishing (`/to-tickets`) and releasing are separate on purpose — invoking this skill is the human release decision, so release exactly what the arguments name and nothing more.

## Resolve the targets

- An effort slug or `.scratch/...` directory → every implementation ticket (`Type: task`) in that effort's own `issues/` directory. Any other type, or a missing `Type:` line, is never a release target — wayfinder tickets (`Type: research`/`prototype`/`grilling`) stay with the map. A sub-effort path scopes to the sub-effort; an umbrella path leaves its sub-efforts untouched.
- Ticket file paths → exactly those files.
- No arguments → list the efforts holding `ready-for-human` tickets with their counts, and ask which to release.

## Release

For each target ticket, act on its current `Status:`:

- `ready-for-human` → set it to `ready-for-agent`, keeping the line's markdown formatting.
- `ready-for-agent` / `done` → leave it; count it as already released / already closed.
- `needs-triage` / `needs-info` / `wontfix` → leave it and flag it: it hasn't cleared triage, and the release gate is the wrong place to overrule that.
- Whatever the status: a missing `Type:` line or a `Type:` other than `task` (named as an explicit path) → leave it and flag it; only `Type: task` tickets go to the loop.

Release a ticket even when its `Blocked by:` blockers stay unreleased — the Sandcastle planner enforces blocking edges; the gate only decides scope.

## Report

Every target accounted for — released, already-released, closed, or flagged — then name the next steps: `/commit` (Sandcastle refuses a dirty tree), then `npm run sandcastle`.
