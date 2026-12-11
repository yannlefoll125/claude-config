# 06: Setup migrates a Target that has Residue

**What to build:** Setup's first run on a Target that has Residue but no Intent
is a Migration: it proposes an Intent that preserves what the Target already
does, and the user confirms once. Nothing is written into the Target before the
confirmation. A fresh Target's first run stays as it is today. See "Migration —
Setup" in the spec (`../spec.md`), decisions 3–8, 14 and 15 in `../decisions.md`,
ADR-0012, and the Residue and Migration entries in CONTEXT.md.

Branch selection: on a run with no Intent, Setup asks Apply's check whether the
Target has Residue (the Residue report line). Present → Migration; absent → the
fresh first run. The arguments `migrate` and `fresh` force one or the other. On a
Target that already has an Intent both are noted as not applicable and the re-run
path proceeds.

Candidate: the standard answers, written to a temporary file outside the Target
and checked with Apply's candidate option. Setup never reads settings files
itself — everything it learns about Residue comes from Apply's report. This
replaces the rule that settings already present are never a source of answers.

From report to proposal, one fixed rule per key:

- `model` → `suite-default`, annotated with the Target's current model or "unset"
- `notifications` → off when the Target has them disabled; otherwise on, with the
  standard (off) shown. When the Target names some other channel, the line says
  that converging removes that setting
- `statusline` → on when the Target has one in any form; otherwise off, with the
  standard (on) shown. An older statusline command is the same choice with older
  wiring: no question, Apply rewrites it at converge
- `permissionMode` → the standard policy, annotated with the current setting
- `stalenessHook` → the standard (on)
- `gitHooks` → every suite-owned hook the Target has armed
- `plugins` → the project-scope plugins the Target has enabled; a standard plugin
  the Target lacks is left out, with the standard shown

Proposal: it opens with one line saying Residue was detected and that replying
"fresh" gives the standard answers instead; then one line per key with the
proposed value and its annotation. Arguments are applied on top. One
confirmation: yes, a reply naming lines to change, or "fresh". After it, the run
continues as a first run does today — write the Intent, settle tracked or
excluded, run Apply, place the Managed Block, chain into the mattpocock install.

This is skill prose with no behavioural test: the rules above are the contract
and must be stated precisely. Use the `mattpocock-skills:writing-for-agents`
skill for the edit if it is available. Authoring convention: change the Payload
sources at the repo root and sync the installed copies in the same commit
(two-copy rule in CLAUDE.md).

**Blocked by:** 02 (Apply reports Residue in a Target without an Intent), 03 (Apply checks a candidate Intent), 05 (Setup's standard answers)

**Type:** task

**Status:** done

- [ ] The skill selects the branch from Apply's Residue report, and documents the `migrate` and `fresh` arguments, including what they do on a Target that already has an Intent
- [ ] The candidate is written outside the Target and checked with the candidate option; the skill forbids reading settings files directly and forbids writing anything into the Target before the confirmation
- [ ] Each of the seven per-key rules above is stated, including the annotations
- [ ] The proposal's opening line, its one-line-per-key shape and the three kinds of reply (yes, named changes, "fresh") are stated; there is no question per deviation
- [ ] Overrides given as arguments apply on top of the Migration proposal
- [ ] After confirmation the run continues with the existing first-run steps, unchanged
- [ ] The fresh first run and the re-run paths behave as before
- [ ] The old rule against deriving answers from settings is replaced, not left contradicting the Migration
- [ ] The skill's description mentions the Migration; its argument hint lists `migrate` and `fresh`
- [ ] The skills lint and the full suite pass
- [ ] Source and installed copies land in one commit

## Comments

Completed by Sandcastle.
