# 01: Suite-default model policy in Apply

**What to build:** A Target whose Intent says `"model": "suite-default"` gets the
suite's model, and follows it when the suite changes it. The suite's model is one
value in its own small Payload file, shipped beside Apply by Install and covered
by the Manifest stamp; its first value is `claude-fable-5-2`. Apply resolves the
policy from that value: converge writes the resolved model into the project's
local settings exactly as it writes a concrete model, and check compares the
setting against the resolved value, so a changed Payload value shows up as
ordinary model drift that converging cures. A concrete model name and a missing
`model` key behave exactly as they do today. An Intent asking for the policy when
the Payload value is missing or empty is a failure in every mode. See the "Model
policy" decisions in the spec (`../spec.md`) and ADR-0012.

Authoring convention: change the Payload sources at the repo root and sync the
installed copies in the same commit (two-copy rule in CLAUDE.md).

**Blocked by:** None (can start immediately)

**Type:** task

**Status:** done

- [ ] The Payload carries the suite's model as a single value in its own file; an Install ships it and the Manifest stamp covers it; the value is `claude-fable-5-2`
- [ ] Converge with the policy writes that model into the project's local settings; the report line names the model and says it came from the suite default
- [ ] Check is silent when the setting equals the shipped value, and reports model drift naming the resolved model and the policy when it does not; converging cures it
- [ ] Changing the shipped value in an installed Target turns a clean check into model drift, and the next converge writes the new value
- [ ] The policy with a missing or empty shipped value fails in converge and in check, with an error that names a re-Install as the cure
- [ ] A concrete model and a missing `model` key behave as before; the existing model tests pass unchanged
- [ ] Apply's usage text documents the reserved value
- [ ] New behaviour is covered at Apply's CLI seam, in the style of the existing settings tests; the full suite and the skills lint pass
- [ ] Source and installed copies land in one commit

## Comments

Completed by Sandcastle.
