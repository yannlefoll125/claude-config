# review-fix skill — design decisions

Grilled and walked one-by-one, 2026-12-03. The skill follows a code review:
auto-apply the findings that need no decision, walk the rest with /one-by-one.
Closest existing analog: doc-review-fix.

1. **Source** — default: work the findings list already in the conversation,
   format-agnostic (any review's output). Optional argument (file, PR, commit)
   loads findings from there first, mirroring one-by-one's argument convention.
2. **Split rubric** — layered:
   - Shipped guidelines as *indicators* a finding needs no decision: defect
     confirmed at the quoted location, one obvious repair, repair changes no
     public API, documented behavior, spec intent, or test expectations.
   - Model judgment weighs the indicators per finding (not a checklist gate).
   - One hard rule: when in doubt, walk it.
   - A project's CLAUDE.md may carry instructions for this skill (e.g. "never
     auto-fix anything touching api/", "always run make check after the auto
     pass"); those override the shipped guidelines. Absent instructions cost
     nothing.
3. **Pass order** — auto-fix pass first, then the one-by-one walk. The walk's
   Adapt rule covers a decision that invalidates an applied fix.
4. **Invocation** — user-only slash command, `disable-model-invocation: true`
   (the user's cursory look at the findings is the gate).
5. **Verification** — both layers:
   - Pre-fix: re-verify each finding's evidence at the quoted location; a gone
     defect is reported obsolete, not fixed.
   - Post-fix: run the project's tests/build after the auto pass when a known
     cheap check exists; report the result either way.
6. **Persistence** — deferred ("not now") findings are filed as tickets per the
   issue-tracker convention; applied fixes need no record beyond the diff and
   the walk's recap. Wontfix decisions live in the walk's recorded decisions,
   not tickets.
7. **Name** — `review-fix` (parallels doc-review-fix; no redundant qualifiers).
8. **Walk mapping** — each walked finding presents its evidence with the
   proposed fix as the recommended option; a chosen fix is applied immediately
   (that turn); "fine as is" → wontfix with recorded reason; "not now" →
   defer to a ticket.
9. **Ticket home** — deferred-finding tickets go into the reviewed feature's
   existing `.scratch/<slug>/`; a review with no feature gets a review-named
   slug as fallback.

Noted assumption (not asked): the skill never commits — committing stays with
/commit, per repo convention.
