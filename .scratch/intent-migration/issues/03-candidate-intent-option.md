# 03: Apply checks a candidate Intent

**What to build:** Apply's check can be pointed at an Intent held outside the
Target: `--intent <path>`, valid only together with `--check`. Apply reads the
Intent from that path instead of the Target's own and runs the check unchanged,
reporting every deviation between the Target and the candidate. Whether the
Target has an Intent of its own is irrelevant. Nothing is ever written. The exit
codes are the check's — clean, drift, or failure; an unreadable path, or the
option used without check mode, is a failure, so Apply can never converge a Target
to a stray file. Setup's Migration will use this to compare a Target against the
standard answers before the user has confirmed anything. See "Migration — Apply"
in the spec (`../spec.md`) and ADR-0012.

Authoring convention: change the Payload sources at the repo root and sync the
installed copies in the same commit (two-copy rule in CLAUDE.md).

**Blocked by:** None (can start immediately)

**Type:** task

**Status:** done

- [ ] In a Target with no Intent, check with a candidate reports each deviation between the Target and the candidate, with the same lines and exit code a check against an in-place Intent would give
- [ ] In a Target that has an Intent, check with a candidate compares against the candidate and ignores the Target's own
- [ ] A candidate the Target already matches gives a clean check
- [ ] The Target is byte-for-byte unchanged afterwards, and no Intent appears in it
- [ ] The option without check mode (converge or refresh) fails with a usage error and writes nothing
- [ ] A missing or unreadable path, or a candidate that is not a JSON object, fails
- [ ] Apply's usage text documents the option
- [ ] Covered at Apply's CLI seam, in the style of the existing check tests; the full suite and the skills lint pass
- [ ] Source and installed copies land in one commit

## Comments

Completed by Sandcastle.
