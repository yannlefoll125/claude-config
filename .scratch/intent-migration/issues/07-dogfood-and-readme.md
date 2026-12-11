# 07: Dogfood the new Intent shape and document it

**What to build:** The Config Repo, which is a Target of its own Payload, takes
the new shape first, and the README tells a consumer how to use it. The repo's
own tracked Intent takes the `suite-default` policy for `model` and loses its
`mattpocock` key. The README's section on existing Subscribers describes a
Migration as it now works — detected from Residue, one proposal that preserves
what the Target does, one confirmation, "fresh" for the standard answers — in
place of the statement that Setup never reads back existing settings. The README
gains the model bump flow (edit the Payload's one value, Push, the staleness hook
reports the drift, the Apply skill converges it) and the one-time switch for a
Target whose Intent names a concrete model. See "Records and dogfooding" in the
spec (`../spec.md`) and decision 11 in `../decisions.md`.

Use the glossary vocabulary in CONTEXT.md (Residue, Migration, Intent, Apply,
Setup, Push). Do not run a Push: it is the user's own step.

**Blocked by:** 05 (Setup's standard answers), 06 (Setup migrates a Target that has Residue)

**Type:** task

**Status:** done

- [ ] The repo's Intent says `"model": "suite-default"` and has no `mattpocock` key; every other key is unchanged
- [ ] Apply's check in this repo reports no model drift and no Intent error with that Intent
- [ ] The README section on existing Subscribers describes the Migration and no longer says Setup never reads back existing settings
- [ ] The README documents the model bump flow and the one-time switch command
- [ ] No other document in the repo still describes the mattpocock answers as living in the Intent, or a concrete model as Setup's standard answer (the archived ADRs and closed tickets are history and stay as they are)
- [ ] The skills lint and the full suite pass

## Comments

Completed by Sandcastle.
