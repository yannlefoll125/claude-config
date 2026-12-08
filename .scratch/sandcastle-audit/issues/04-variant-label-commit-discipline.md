# 04: Variant label and audit-log commit discipline

**What to build:** Deliberate experiments get a name, and the committed log
coexists with the dirty-tree guard. An optional environment variable (e.g.
`SANDCASTLE_VARIANT=opus-reviewer`) is read once by the entrypoint at launch
and passed to the audit writer as a value; every record of the session
carries it verbatim, and unlabeled sessions omit the field. The base commit
stays the authoritative fingerprint. At session end the orchestrator commits
the audit log. The pre-run dirty-tree guard gains one carve-out: when the
only dirty path is the audit log (a crashed session's leftovers), commit it
and proceed; any other dirt refuses as today. The writer itself still never
reads the environment.

Spec: `.scratch/sandcastle-audit/spec.md`.

**Blocked by:** 01 (Audit log walking skeleton).

**Status:** done

- [ ] A session launched with the variant env var records the label verbatim
      in every record; without it the field is absent.
- [ ] The audit log is committed at session end by the orchestrator.
- [ ] A leftover dirty audit log (and nothing else dirty) is committed at
      the next launch instead of refusing; any other dirty path still
      refuses.
- [ ] Seam test covers label pass-through and absence; the guard carve-out
      is tested at the highest seam its helper allows (real scratch git repo
      acceptable for this one).

## Comments

Completed by Sandcastle.
