# Intent migration, scope and model policy — grilling decisions (2026-12-11)

Three changes to how a Target is configured, grilled via /grill-with-docs and walked with
/one-by-one. Trigger: rolling a new model out to every Target meant editing each Intent,
and an existing Subscriber gaining its Intent lost every choice the user did not restate.
Terms adopted into CONTEXT.md (Residue, Migration); recorded in
[ADR-0012](../../docs/adr/0012-migration-reads-residue-and-the-intent-holds-only-what-apply-converges.md),
which amends ADR-0010. One spec covers all three changes (decision 19).

## What the Intent holds

1. **mattpocock answers — owned by install-mattpocock.** Setup stops deciding them and
   the `mattpocock` key leaves the Intent; `plugins` stays. On a fresh Target the skill
   uses its own defaults; on a re-run it reads the existing `docs/agents/` files and the
   instructions file as its starting answers. The Intent is then exactly what Apply
   converges, and the glossary definition ("every choice Setup made") holds unchanged.
12. **Existing `mattpocock` keys — the skill removes them.** On its next run in a Target
    whose Intent still has the key, install-mattpocock uses it once as starting answers
    only if the `docs/agents/` files do not exist yet, then removes the key and says so in
    one line.
16. **install-mattpocock behaviour.** Fresh Target: applies its defaults without
    prompting (local tracker, labels as-is, single-context, both overlays) and lists them
    in its report; arguments or `interactive` change them. Re-run: asks only about an
    answer it cannot read back clearly from the docs — never guesses, never falls back to
    a default.
13. **Pre-Intent mattpocock docs — stay forked.** Unmarked `docs/agents/*.md` and
    `## Agent skills` sections are left untouched by a Migration. Adoption into management
    happens only on request, via `/install-mattpocock interactive`, one file at a time
    with a diff shown first.

## Model as a policy

2. **Suite-default policy.** The Intent's `model` can name a policy that Apply resolves
   from one value shipped in the Payload. Apply still writes an explicit model into
   `.claude/settings.local.json`; an Intent naming a concrete model keeps it as a
   per-Target override.
9. **Spelling — `"model": "suite-default"`.** A reserved value. A missing `model` key
   keeps its current meaning (unmanaged: Apply removes the setting); any other string is
   a concrete model.
10. **Standard answer — the policy.** Setup's standard answer for `model` becomes
    `"suite-default"`; the Setup skill names no model. The one source for the model name
    is the Payload value Apply reads.
11. **Targets that already have an Intent — manual one-time switch.** No automatic
    rewrite, no nudge from the staleness hook: `/setup-claude-config model suite-default`
    or a hand-edit, documented in the README. This repo's own Intent is switched as part
    of the work.

## Migration

3. **A separate branch.** Setup's first run has two paths: the fresh first run as it is
   today, and a Migration for a Target with Residue. (Recommendation was a single path;
   the user chose the branch.)
7. **Trigger — auto-detected, one prompt.** Setup takes the Migration branch when the
   Target has no Intent but has Residue. It runs the read-only check straight away and
   shows the Migration proposal, headed by a line saying Residue was detected and that
   replying "fresh" discards the proposal for the standard answers. Arguments `fresh` and
   `migrate` force a branch up front.
15. **Detection lives in Apply.** Apply's no-Intent report says whether suite-owned state
    exists: any settings key Apply owns, or a git hook link resolving into the Payload's
    hooks. Setup only reads that report. Enabled plugins and `docs/agents/` files are not
    signals — a fresh Target can have either.
6. **Candidate Intent — `--intent <path>`.** Apply gains an option, usable with `--check`
   only, so the candidate stays in a temp file and nothing is written into the Target
   before the user confirms. Setup's "write after the answer" rule holds.
4. **Existing explicit values win.** Where the Target already has a value that differs
   from the standard answer (a suite git hook armed, an extra plugin enabled), the
   proposed Intent records the existing value, with the standard shown alongside.
8. **Exception — `model`.** The proposal says `suite-default`, annotated with the model
   the Target currently has; the user replies to keep a concrete model only where it was
   a deliberate per-Target choice.
14. **Absence is a choice.** The pre-Intent Setup ran end to end and wrote notifications
    off and the statusline by default, so a missing notifications or statusline setting
    counts as an existing choice and wins (notifications on, statusline off). Features
    newer than that Setup (the staleness hook) take the standard. `permissionMode` always
    proposes the standard policy with the current value annotated — a policy cannot be
    read back from an outcome.
5. **One proposal, one confirmation.** One line per key, each annotated with what the
   Target currently has where it differs. No question per deviation: migrating a Target
   is one "yes", or a reply naming the lines to change.

## Records

17. **Glossary.** CONTEXT.md gains **Residue** and **Migration**; the Setup and Apply
    entries each gain one sentence referring to them.
18. **One ADR, written now.** ADR-0012 records the three changes and marks ADR-0010 as
    amended. Apply still never synthesises an Intent.
19. **One spec.** All three changes go into one spec under this effort, tickets grouped
    by change.

## Left to the spec

Not put to the user; the spec settles them.

- Where in the Payload the suite-default model value lives, and its file name.
- The exact wording of Apply's Residue report line and of the Migration proposal.
- A pre-Intent `statusLine` holding an absolute path differs from today's render-time
  command. Assumed: that is rewiring, not a choice — the statusline stays on and Apply
  rewrites the command without a question.
- The effort slug `intent-migration` was picked by the agent.
