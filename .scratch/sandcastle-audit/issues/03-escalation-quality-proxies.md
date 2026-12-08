# 03: Escalation linkage and quality proxies

**What to build:** Audit records make run quality countable without touching
any prompt. An escalation shows as two linked records: the fast leg with
outcome failed, and the escalated successor naming the record it replaces.
Every implementer/reviewer record states whether the agent signaled
completion or exhausted its iterations, and how many inner iterations it
used. Records carry the commit SHAs produced (count derivable); reviewer
records also carry lines changed (a findings proxy) — all git-derived facts
passed in by the entrypoint as values, never computed inside the writer.
Retry detection, merge success, and any grading stay derivable at audit
time; nothing is precomputed.

Spec: `.scratch/sandcastle-audit/spec.md`.

**Blocked by:** 01 (Audit log walking skeleton).

**Status:** done

- [ ] An escalated ticket yields a failed fast-leg record and an escalated
      record linked to it, each with its own model, tokens, and timing.
- [ ] Records state completion signal vs iterations exhausted and inner
      iterations used.
- [ ] Records carry produced commit SHAs; reviewer records carry lines
      changed.
- [ ] Seam test covers the escalation pair linkage, both completion
      outcomes, and each proxy field, all from synthetic events and values.

## Comments

- Done: records carry `recordId`, `escalatesFrom` (audit id of fast leg), `completion` (signaled|exhausted), `innerIterations`, `commits`, reviewer `linesChanged`. Fast leg with no commits is written `failed` via entrypoint `assess` callback. Seam tests in tests/audit.sh. Entrypoint wiring untested (by spec); reviewer lines via `git diff --numstat first^ last`.

Completed by Sandcastle.
