# one-by-one: remove the Checkpoint — grilling decisions (2026-12-11)

Grilled via /grilling and walked with /one-by-one. Trigger: the user only ever picks
"Stay in the same context" at the Checkpoint that ends a walk, so the final question is
pure friction. The opening request was an Intent flag (default off); the walk settled on
plain removal instead.

Scope: `skills/one-by-one/SKILL.md`, section "Finish" (plus its installed copy, synced at
commit). No Intent key, no Setup or Apply change, no ADR.

## Decisions

- **Q1 — Remove outright, no Intent flag.** The Checkpoint step is deleted from the skill.
  First answered "Intent flag, default off", then reopened by the user and changed to
  removal. A flag would have been an Intent key only a skill reads, which
  [ADR-0012](../../docs/adr/0012-migration-reads-residue-and-the-intent-holds-only-what-apply-converges.md)
  says the Intent does not hold. Git history is the way back (commits `866d80b`,
  `b5b3fae`, `85d6cdf`).
- **Q2 — Moot.** With the step removed, the final question, its four options and the
  context measurement all go. Recap and Persist stay exactly as they are.
- **Q3 — A standalone walk ends by naming the next step.** After Recap and Persist: name
  the next step the decisions unblock (usually a command the user invokes, like
  `/to-spec`), end the turn, never start that step. This keeps the hard stop the
  Checkpoint was introduced for (`866d80b`: no auto-continuing into the work).
- **Q4 — A walk another skill drives returns to that skill.** One sentence in Finish: a
  walk driven by another skill (`review-fix`, `doc-review-fix`) hands back to the calling
  skill's next step; only a standalone walk ends the turn. The callers need no edit.
- **Q5 — The context-fill measurement goes entirely.** No transcript read, no
  "Context ~132k" line, no nudge past ~100k. It existed only because the question UI
  hides the statusline (`b5b3fae`); with no final question the statusline is visible.
- **Q6 — One sentence on reopening, nothing on handoff.** Finish keeps the re-entry rule:
  a request after the recap to reopen or add points folds them into the working list per
  "Adapt", presents the next one with the usual marker, and ends through Finish again.
  No mention of `/self-handoff` or `/clear` beyond what Persist already says.
