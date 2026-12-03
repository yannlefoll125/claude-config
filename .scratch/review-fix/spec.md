# Spec: review-fix skill

Status: ready-for-agent

## Problem Statement

After a code review, the user is left with a findings list that mixes two kinds
of work: mechanical fixes any session can apply unattended, and judgment calls
that genuinely need the user. Today the user gives the findings only a cursory
look and types the same ad-hoc prompt every time — "fix the findings that don't
need decisions, /one-by-one the rest". The split between "mechanical" and
"needs me" lives in that prompt's wording and the session's mood, so it is not
reproducible; nothing verifies a finding before fixing it; nothing checks the
tree afterwards; and findings deferred during the walk evaporate with the
context.

## Solution

A new Artifact in the Payload: a `review-fix` skill, invoked by the user as a
slash command right after a review. It takes the findings already in the
conversation (or loads them from an argument when the context holds none),
applies the ones that need no decision — verifying each finding's evidence
first and running the project's cheap checks after — then drives the remaining
judgment calls through the existing `one-by-one` skill. Deferred findings are
filed as tickets in the issue tracker so they resurface; the split rubric ships
as guidelines that model judgment applies and a project's CLAUDE.md can
override.

## User Stories

1. As a developer who just ran a code review, I want one command that works the
   findings, so that I don't retype the same ad-hoc prompt after every review.
2. As a developer, I want mechanical fixes applied without my involvement, so
   that my attention is spent only on findings that need a decision.
3. As a developer, I want the judgment-call findings presented one at a time
   with a recommended fix, so that I can decide each without wading through a
   dumped list.
4. As a developer, I want the auto/walk split written down as guidelines, so
   that the behavior is reproducible across sessions instead of depending on
   prompt wording.
5. As a developer, I want borderline findings to default to the walk, so that
   a wrong unattended fix never costs me more than one extra question.
6. As a developer, I want each finding's evidence re-verified before it is
   fixed, so that a stale or wrong finding doesn't produce a bogus change.
7. As a developer, I want a finding whose defect is already gone reported as
   obsolete rather than silently "fixed", so that the report reflects reality.
8. As a developer, I want the project's cheap checks run after the auto pass,
   so that the walk doesn't start on top of a broken tree.
9. As a developer, I want the skill to work with whatever produced the findings
   — any review skill, an ultra review, a pasted PR review — so that I'm not
   locked into one review flow.
10. As a developer returning to a cold session, I want to point the skill at a
    findings source (a file, a PR, a commit) via an argument, so that I can
    work findings the context no longer holds.
11. As a developer, I want a "fine as is" answer recorded as wontfix with my
    reason, so that the decision survives and isn't re-litigated next review.
12. As a developer, I want a "not now" answer filed as a ticket in the feature's
    issue-tracker directory, so that deferred findings resurface instead of
    vanishing with the context.
13. As a developer, I want chosen fixes applied immediately during the walk, so
    that each later point is decided against the current state of the tree.
14. As a project maintainer, I want to steer the skill from the project's
    CLAUDE.md (e.g. "never auto-fix anything touching api/"), so that project
    policy overrides the shipped defaults without forking the skill.
15. As a project maintainer with no such instructions, I want the skill to run
    on its defaults, so that the CLAUDE.md hook costs nothing when unused.
16. As the user, I want the skill to be invocable only by me, so that my
    cursory look at the findings stays as the gate before anything is changed.
17. As the user, I want the skill to leave committing to the commit flow, so
    that no review fix lands in history without my commit step.
18. As a developer, I want the walk's decisions persisted per the one-by-one
    skill's own finish step, so that a later session can pick up where the walk
    ended.
19. As a developer, I want the auto pass summarized in chat but not separately
    recorded, so that the diff remains the single record of applied fixes.

## Implementation Decisions

- The skill is a new Artifact in the Payload, named `review-fix`, following the
  Authoring convention (source and installed copy synced in the same commit).
- User-invoked only: `disable-model-invocation: true`, like `doc-review-fix`,
  which is the structural template for this skill (auto pass, then judgment
  walk).
- Findings source: by default, the findings list already in the conversation,
  format-agnostic — a finding is anything with a location, a claim, and usually
  a proposed fix. An optional argument (file, PR, commit) loads findings from
  there first, mirroring `one-by-one`'s argument convention.
- Split rubric, layered:
  - Shipped guidelines as indicators that a finding needs no decision: defect
    confirmed at the quoted location; one obvious repair; the repair changes no
    public API, documented behavior, spec intent, or test expectations.
  - Model judgment weighs the indicators per finding; they are not a checklist
    gate.
  - One hard rule: when in doubt, walk it.
  - A project's CLAUDE.md may carry instructions for this skill that override
    the shipped guidelines; absent instructions, defaults apply.
- Pass order: auto-fix pass first, then the walk. The walk's Adapt rule covers
  a decision that invalidates an already-applied fix.
- Auto-pass verification, both layers: before each fix, re-verify the finding's
  evidence at its quoted location (defect gone → report obsolete, don't fix);
  after the pass, run the project's known cheap checks (tests/build) and report
  the result either way.
- Judgment walk: delegate to the `one-by-one` skill. Each point presents the
  finding's evidence with its proposed fix as the recommended option. Decision
  mapping: chosen fix → apply immediately, that turn; "fine as is" → record
  wontfix with the reason; "not now" → defer to a ticket.
- Deferred-finding tickets go into the reviewed feature's existing issue-tracker
  directory; a review with no feature directory gets a review-named slug as
  fallback. Ticket files follow the issue-tracker conventions.
- Applied fixes get no record beyond the diff and the walk's recap; wontfix
  decisions live in the walk's persisted decisions, not tickets.
- The skill never commits; committing stays with the commit flow.

## Testing Decisions

- Static lint only: the `tests/` suite lints every Payload skill (and this
  repo's installed copies) with `claude plugin validate --strict`, so
  `review-fix`'s frontmatter is covered the moment the file exists. No
  behavioral harness: adding one for a single skill would be a new seam with
  little return (decided with the user).
- Acceptance is dogfooding in the Config Repo: run a real code review here,
  invoke `/review-fix` against its findings, and confirm the auto/walk split,
  the verification steps, and the deferral tickets behave as specified.
- Prior art: `doc-review-fix` was validated the same way.

## Out of Scope

- Running the review itself: the skill starts from findings, it never produces
  them.
- Model-triggered invocation after a review.
- A behavioral eval harness (`claude plugin eval`) for Payload skills.
- Committing or pushing the applied fixes.
- Changes to `one-by-one` or `doc-review-fix`; `review-fix` composes with them
  as they are.
- A findings-format contract with any particular review skill.

## Further Notes

- Design decisions were settled in a grilling walked via `one-by-one`; the
  record is `decisions.md` in this directory. The spec restates them; the
  decisions file stays as the provenance.
- Precedent for deferral tickets: the `declarative-deploy` effort filed its
  code review's open findings as follow-up tickets.
