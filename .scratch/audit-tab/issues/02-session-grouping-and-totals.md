# 02: Session grouping and header totals

**What to build:** The Audit Records tab stops being a flat list: cards
group by session, newest session first, records chronological within each
session. Every session gets a header showing when it started, its base
commit (short), its variant label when present, and how many cycles it ran
— plus the tab's only computed figures: summed estimated cost, summed
input/output tokens, and wall-clock span (first start to last end). The
newest session is expanded; older sessions are collapsed by default, and
the operator's expand/collapse toggles survive the polling refresh (the
Board tab's lane-collapse pattern). No other aggregation anywhere: no
per-ticket, per-model, or cross-session rollups.

**Blocked by:** 01 (endpoint and tab skeleton).

**Status:** done

- [ ] Cards are grouped by session id, sessions ordered newest first by
      session start, records chronological within a session.
- [ ] Each session header shows start time, short base commit, variant
      label when present, and cycle count.
- [ ] Each session header shows summed cost, summed in/out tokens, and
      wall-clock span for that session; no other computed figures exist on
      the tab.
- [ ] The newest session renders expanded, older sessions collapsed by
      default; user toggles persist across the 3-second polls.
- [ ] The endpoint is unchanged: grouping and totals are computed
      client-side from verbatim records.

## Comments

Completed by Sandcastle.
