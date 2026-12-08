# 04: Escalation linkage

**What to build:** When the fast implementer produces nothing and the
orchestrator escalates, the Sandcastle tab tells that as one story: the failed
fast attempt and its escalated successor appear as a linked chain on the same
work (same ticket, same branch), each leg with its own model, status, and
times — not as two unrelated rows.

The recorder records an escalated run as a new agent entry carrying a linkage
to the entry it replaces. The tab renders linked entries together, visibly
marked as an escalation.

**Blocked by:** 01 (walking skeleton), 02 (ticket, model, branch)

**Status:** done

- [ ] Recorder links an escalated entry to its failed predecessor; seam test asserts the chain with correct models on each leg
- [ ] The tab renders the chain as one visibly-escalated story, both legs' statuses and models readable
- [ ] A non-escalated run renders exactly as before

## Comments

Completed by Sandcastle.
