# 01: Author the review-fix skill

**What to build:** After a code review, the user types `/review-fix` and the
session works the findings for them: it applies the findings that need no
decision and walks the rest through `one-by-one`. Concretely, a new Artifact in
the Payload whose SKILL.md encodes the whole procedure from the spec
(`../spec.md`):

- Findings source: the list already in the conversation by default; an optional
  argument (file, PR, commit) loads findings first. Format-agnostic — a finding
  is a location, a claim, and usually a proposed fix.
- Split rubric, layered: shipped guidelines as indicators a finding needs no
  decision (defect confirmed at the quoted location; one obvious repair; no
  change to public API, documented behavior, spec intent, or test
  expectations); model judgment weighs them; hard rule "when in doubt, walk
  it"; project CLAUDE.md instructions override the defaults and cost nothing
  when absent.
- Pass order: auto-fix pass first, then the walk.
- Verification: re-verify each finding's evidence before fixing (defect gone →
  report obsolete, don't fix); run the project's known cheap checks after the
  pass and report the result either way.
- Walk: delegate to the `one-by-one` skill; each point presents the finding's
  evidence with its proposed fix as the recommended option; chosen fix →
  applied immediately that turn; "fine as is" → wontfix with reason; "not
  now" → ticket in the reviewed feature's issue-tracker directory
  (review-named slug as fallback).
- User-only: `disable-model-invocation: true`. The skill never commits.

Authoring must use the `mattpocock-skills:writing-for-agents` skill (user
instruction). Follow the Authoring convention: the installed copy under
`.claude/skills/` is synced via `claude-config-install` in the same commit as
the source.

**Blocked by:** None (can start immediately)

**Status:** ready-for-human

- [x] `skills/review-fix/SKILL.md` exists with `disable-model-invocation: true`
      and an argument-hint for the optional findings source
- [x] The body covers: source resolution, the layered rubric with CLAUDE.md
      override, fix-then-walk order, both verification layers, the one-by-one
      decision mapping, and deferral tickets
- [x] Authored with the `mattpocock-skills:writing-for-agents` skill loaded
- [x] `tests/run lint` passes (strict validation of Payload and installed
      copies)
- [x] Source and installed copy land in the same commit
