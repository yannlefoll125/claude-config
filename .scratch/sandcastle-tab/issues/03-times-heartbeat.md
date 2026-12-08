# 03: Times and heartbeat

**What to build:** Each agent row shows when it started, how long it has been
running (or ran), and a last-activity age — "updated 3s ago" — fed by a real
heartbeat, so a live agent's age stays near zero and a wedged one's visibly
grows. The tab never declares an agent dead; the human judges from the age.

The recorder updates the agent's last-activity timestamp from the sandcastle
library's per-agent stream-event hook. Writes may be throttled, but the
timestamp must keep moving while the agent produces events. The endpoint
serves raw timestamps only; elapsed time and ages are computed client-side at
render time.

**Blocked by:** 01 (walking skeleton)

**Status:** done

- [ ] Recorder updates last-activity from stream events; seam test asserts a synthetic event moves the timestamp
- [ ] Rows show start time, elapsed (live-updating while running), and last-activity age
- [ ] No "possibly dead" flagging anywhere; ages only

## Comments

Completed by Sandcastle.
