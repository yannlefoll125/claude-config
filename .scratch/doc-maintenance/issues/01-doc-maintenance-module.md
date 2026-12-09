# 01: Doc-maintenance module: outcome model, retry wrapper, scope warning

**What to build:** The feature's single new seam — a repo-local
doc-maintenance module beside the orchestration main, holding the mechanically
testable logic with no orchestration changes yet. It classifies a Documenter
run into the five-outcome model from the spec using only observable facts
(completion signal, commits, commit paths against doc scope, presence of a new
file under the doc-upkeep HITL directory): *No doc impact*, *Docs updated*,
*Escalated*, *Incomplete*, *Errored*. It provides a retry wrapper that re-runs
a throwing async run up to a configurable count (default 1 retry) and reports
the final state, and a scope check that flags commits outside doc scope and
outside the HITL directory as a warning overlay that never changes the
outcome. Doc scope is `CONTEXT.md` plus `docs/`.

**Blocked by:** None (can start immediately).

**Type:** task

**Status:** done

- [ ] Outcome classification covers all five outcomes plus the Escalated+updated combination, driven by fixture git repos and scripted run results, never agent self-reporting
- [ ] Retry wrapper retries only thrown runs, respects the configurable count, and surfaces the final Errored state after exhaustion
- [ ] Scope check returns warnings for out-of-scope commit paths and stays silent for doc-scope and HITL-directory paths
- [ ] Unit tests pass under the existing test runner; `tsc --strict` clean

## Comments

Completed by Sandcastle.
