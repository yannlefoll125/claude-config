# 15: Payload instrumentation skill for custom main files

Type: task
Status: done

Spec: `../spec.md` (Implementation Decisions: Payload skill scope). This
repo's rules apply: author under the root skills directory, sync the
installed copy in the same commit (two-copy rule in CLAUDE.md); lint via the
suite's existing skill lint.

**What to build:** A skill in the Config Repo's Payload (not bundled in the
npm package) that instruments a hand-written sandcastle main file: swap the
import to the drop-in module, place `kastellan` judgment bags where code
context reveals them — roles, tickets, branches, escalation links
(`escalatesFrom` from the prior result's tag plus `markFailed`), assess
policies — and verify by typecheck. Nothing more: no runtime validation, no
board contract beyond using the drop-in module with the shared config
(`setCycle` optional). The skill references the package's documented API, so
the package must document the drop-in, the bag fields, and the tag/escalation
idiom well enough for the skill to cite.

**Blocked by:** 11 (drop-in module + `instrument()` API).

- [ ] The skill instructs: import swap, bag placement from code context,
      `tsc --strict` as the only verification
- [ ] It covers the escalation idiom (tag, `escalatesFrom`, `markFailed`) and
      the assess-override pattern, and notes that bagless runs are already
      instrumented (the skill upgrades metadata quality only)
- [ ] Package API documentation exists for everything the skill references
- [ ] Both copies (source and installed) land in one commit; skill lint is
      green

## Comments

Completed by Sandcastle.
