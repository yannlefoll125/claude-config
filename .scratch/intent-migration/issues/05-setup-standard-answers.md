# 05: Setup's standard answers — suite-default model, no mattpocock answers

**What to build:** Setup decides exactly the keys Apply converges. Its standard
answer for `model` becomes the `suite-default` policy, so the skill names no
model anywhere — not in its description, its decision table or its examples. It
stops deciding and writing the mattpocock answers: the row leaves the decision
table and the `mattpocock` key is no longer written. Setup still chains into the
mattpocock install when the plugin set lists that plugin, still passes through
arguments meant for it, and still keeps keys it does not know verbatim — so a
leftover `mattpocock` key survives Setup and is removed by the install it chains
into. See "Model policy" and "What the Intent holds" in the spec (`../spec.md`)
and decisions 1, 9 and 10 in `../decisions.md`.

Overrides: a model argument still pins a concrete model; "no model" still drops
the key; an argument naming the policy sets it (this is the one-time switch for a
Target whose Intent names a concrete model). Nothing rewrites a concrete model in
an existing Intent unasked.

This ticket leaves the first-run flow as it is; the Migration branch is ticket 06.

This is skill prose with no behavioural test: the rules must be precise. Use the
`mattpocock-skills:writing-for-agents` skill for the edit if it is available.
Authoring convention: change the Payload sources at the repo root and sync the
installed copies in the same commit (two-copy rule in CLAUDE.md).

**Blocked by:** 01 (Suite-default model policy in Apply), 04 (The mattpocock install owns its answers)

**Type:** task

**Status:** done

- [ ] The decision table's standard answer for `model` is `"suite-default"`; no concrete model name appears in the skill
- [ ] The arguments section covers pinning a concrete model, dropping the key, and setting the policy
- [ ] The decision table has no mattpocock row and the skill never writes a `mattpocock` key
- [ ] The rule that unknown keys in an existing Intent are kept verbatim still stands, and the skill says a leftover `mattpocock` key is left for the mattpocock install to remove
- [ ] Chaining into the mattpocock install, and passing its arguments through, is unchanged
- [ ] A re-run on an Intent naming a concrete model proposes no change to it
- [ ] The skills lint and the full suite pass
- [ ] Source and installed copies land in one commit

## Comments

Completed by Sandcastle.
