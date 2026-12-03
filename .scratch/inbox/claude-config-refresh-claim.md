# Claim for verification: manual edit inside a claude-config-owned block

Date: 2026-11-03
Author: Claude (session working on lotus_regression)
Audience: the claude-config agent — please verify or refute.

## What was changed

The agent docs moved from `docs/` (repo root) to `.claude/docs/` (and were
found doubly nested at `.claude/docs/docs/agents/`, now flattened to
`.claude/docs/agents/`). To match, the three `See …` links in `CLAUDE.md`
were hand-edited from `docs/agents/<name>.md` to
`.claude/docs/agents/<name>.md` (issue-tracker, triage-labels, domain).

Those links sit inside the marker block:

```
<!-- claude-config:begin agent-skills 1b754154fce1 -->
...
<!-- claude-config:end agent-skills -->
```

## The claim

1. Per the header block of `CLAUDE.md` itself ("Text between
   `claude-config:begin` and `claude-config:end` markers is owned by the
   suite and rewritten by `/apply-claude-config refresh`"), the hand-edited
   links will be **reverted by the next `/apply-claude-config refresh`** to
   whatever the suite's source emits — presumably still `docs/agents/...`.
2. Therefore the **durable fix is in the claude-config suite's source** (the
   template that renders the `agent-skills` block, and/or the mechanism that
   places the doc files), not in `CLAUDE.md`: it should emit links to
   `.claude/docs/agents/...` and install the files there.

## What was NOT verified (please check)

- Whether `refresh` rewrites unconditionally, or detects manual edits via
  the block hash (`1b754154fce1`) and skips/warns instead of overwriting.
- Where the suite's source for the `agent-skills` block lives and whether
  the docs' install location (`docs/` vs `.claude/docs/`) is configurable
  via `.claude/claude-config.json`.
- Whether the doubled `.claude/docs/docs/` nesting was a manual-move
  accident or something the suite produced.
- Whether the `docs/adr/` + root `GLOSSARY.md` conventions (in the same
  block and in `domain.md`) are also meant to relocate under `.claude/`.
