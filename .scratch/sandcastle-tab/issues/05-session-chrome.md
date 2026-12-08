# 05: Session chrome and empty states

**What to build:** The Sandcastle tab carries a session header: when the
session started and which orchestrator cycle it is on (e.g. "cycle 2/10"),
so the depth of the loop's iteration is visible at a glance. After the loop
ends, the tab still reads sensibly as a record of the most recent session —
finished and failed runs with their outcomes, nothing implying live activity.
The "no session recorded yet" state (from the walking skeleton) gets its final
wording and look.

The recorder records the cycle number as the orchestrator advances; the
endpoint serves it with the session start time.

**Blocked by:** 01 (walking skeleton)

**Status:** done

- [ ] Recorder records cycle advances; seam test asserts session start and cycle number in the JSON
- [ ] Session header shows started-at and cycle
- [ ] A completed session (no running agents) reads as a record, not as live activity
- [ ] Polished no-session empty state

## Comments

Completed by Sandcastle.
