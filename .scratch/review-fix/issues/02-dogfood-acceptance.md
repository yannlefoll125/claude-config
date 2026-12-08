# 02: Dogfood acceptance in the Config Repo

**What to build:** Nothing new — the spec's acceptance evidence. Run a real
code review in this repo, then invoke `/review-fix` against its findings and
confirm the skill behaves as specified. Interactive by nature: the walk needs
the user answering, so this cannot run AFK.

**Blocked by:** 01 (Author the review-fix skill)

**Status:** done

- [x] A real review's findings were worked through `/review-fix` in this repo
- [x] The auto/walk split matched the rubric, with borderline findings walked
- [x] Each auto-fixed finding's evidence was re-verified first; a gone defect
      (if any) was reported obsolete, not fixed
- [x] Project checks ran after the auto pass and the result was reported
- [x] The walk ran through `one-by-one` with the spec's decision mapping
- [ ] A deferred ("not now") finding produced a ticket in the feature's
      issue-tracker directory — waived at close: the 2026-12-03 run deferred
      nothing, so this path was never exercised
- [x] Nothing was committed by the skill itself

## Comments

2026-12-03 — First dogfood run (`/review-fix`, no arguments) worked this
session's two-axis review of the skill itself: 9 findings. Auto pass: 3
obsolete (already resolved pre-commit: installed copy, README duplication,
step-5 portability), 1 closed by the reviewer (sibling wording drift);
checks after the pass: `tests/run` 101 passed, 0 failed. Walk decisions:

1. Std-3 + Spec-1 (CLAUDE.md hook possible no-op / scoped too narrowly) —
   **fixed**: sentence moved to the intro, now "Instructions for this skill in
   the project's CLAUDE.md override any default below."
2. Spec-2 (no walk-side evidence re-verify, story 6 vs Implementation
   Decisions) — **wontfix**: the walk's evidence presentation is the fresh
   look; the spec scopes the formal re-verify to the auto pass deliberately.
3. Spec-3 ("Announce the count" unasked-for) — **wontfix**: sibling
   doc-review-fix convention; lets the user verify the gather instantly.
4. Spec-4 (Adapt-rule claim says more than one-by-one's Adapt text) —
   **wontfix**: reopening the decision is the mechanism; the revert follows
   from re-deciding. Wording inherited from the spec, kept.

No finding was deferred, so the "deferred finding produced a ticket" box has
no evidence from this run. The skill committed nothing; the intro-hook fix is
uncommitted in the working tree.

2026-12-08 — Closed by the user, accepting the 2026-12-03 run as acceptance
evidence. The deferral criterion is waived, not met: no run has exercised the
"not now" → ticket path yet.
