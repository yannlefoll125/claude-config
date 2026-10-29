# Self-handoff — 2026-10-12, session f445d7cd-2461-4eb9-a9a6-5c2b15fb4250

## Task

`/mattpocock-skills:grill-with-docs` over `.scratch/doc-review-policy/doc-review-policy.md` —
a report filed from the product-configurator repo proposing three changes to the
doc-review skill pair. The report is the input; the user makes the design decisions.
No files have been modified yet.

## State

- Report read in full. Facts verified against this repo:
  - Both insertion anchors exist as written: `## The doc set` and `## Defect taxonomy`
    in `skills/doc-review-gather/SKILL.md`; doc-review-fix's opening paragraph sits
    before its step 1 in `skills/doc-review-fix/SKILL.md`.
  - The new terms (Living doc, Record) belong in the skill text itself, not
    `CONTEXT.md` — the skills are Payload Artifacts shipped to arbitrary Targets;
    `CONTEXT.md` is the config-machinery glossary only.
- Grilling round 1 was posed (7 questions below). The user started a `/one-by-one`
  walk over them, then interrupted on point 1 before answering anything.
  **All 7 points are open; zero decisions recorded.**

## Open points (resume the one-by-one walk here)

Each with the recommendation already given:

1. **Q1 — Record defect scope**: for records, does the whole taxonomy go dark, or
   only stale/wrong? → Rec: marker-only — a record's sole checkable defect is the
   missing status/supersession marker; cross-doc conflicts charge the living side.
2. **Q2 — Classification tie-break + visibility**: default when living/record is
   unclear, and should the sort be visible? → Rec: default to living when unsure;
   gather's closing summary adds one line listing docs treated as records.
3. **Q3 — Missing-marker ticket mapping**: which taxonomy category / Fix level?
   → Rec: file as **incomplete**, no new category; `Fix: auto` when the repo
   evidences closure, else `ask`.
4. **Q4 — Over-specificity Fix level**: noise is defined `Fix: ask`, but dropping a
   line number is mechanical. → Rec: standalone → noise/`ask`; folded into a `wrong`
   ticket → inherits that ticket's `auto`, fix is de-specification not refresh.
5. **Q5 — One home for the principle**: Change 2 and Change 3 duplicate the policy
   with diverging example lists (Change 3 adds "pointer to an example file").
   → Rec: gather holds the canonical unified statement; fix's insertion shrinks to a
   pointer plus the record rule (status line, never a body rewrite).
6. **Q6 — Backlog re-triage**: one-time manual step or durable mechanism in fix's
   staleness gate? → Rec: one-time manual, in the consuming repo after the next Push;
   no policy-version machinery.
7. **Q7 — "Staleness" overload in this repo**: glossary Staleness vs the stale defect
   category vs fix's "Staleness gate" step name. → Rec: accept the overload for the
   defect category (skills ship elsewhere), but rename fix's step-2 "Staleness gate"
   → "freshness gate".

## What's next

1. Resume the walk: `/one-by-one` over the 7 points above (keep Q-numbering).
2. After decisions: edit `skills/doc-review-gather/SKILL.md` and
   `skills/doc-review-fix/SKILL.md` per the rulings (source copies; sync `.claude/`
   copies only at commit time via `./claude-config-install`, per CLAUDE.md).
3. Report's own follow-ups (user-side, not this repo): re-triage open backlogs in
   product-configurator; its `docs-prefer-despecified-references` memory becomes
   redundant once pushed there. Push is the user's step, never the agent's.
4. Per CLAUDE.md main-flow handback: if the walk converges on something spec-shaped,
   end the turn and name `/to-spec` — don't improvise artifacts.

## Doc review

No files were modified this session (reads only: the report, both skill sources,
`CONTEXT.md`). Nothing to sweep.

## Suggested skills

- `one-by-one` — resume the walk over the open points.
- `mattpocock-skills:grilling` + `mattpocock-skills:domain-modeling` — the active
  grill-with-docs pair; reload if the walk reopens design questions.
- `commit` — when the edits are ready (bundle source + `.claude/` copies together).
