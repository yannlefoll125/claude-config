# 07: Lanes ordered by recency

**What to build:** Lanes on the board appear most-recently-touched first instead of alphabetically. "Touched" means the newest file modification time among the lane's ticket files and its spec/map. The existing grouping stays: active lanes come before all-done lanes, and recency orders lanes within each group. Touching a ticket file moves its lane to the top of its group on the next poll. (Decisions 11–12: mtime-based on purpose — no git subprocesses; a fresh checkout degrading the order until work resumes is accepted.)

**Blocked by:** None (can start immediately)

**Status:** done

- [ ] Lane order in the board JSON is: active lanes before all-done lanes, newest activity first within each group
- [ ] A lane's activity is the max mtime over its ticket files and spec/map file; no git calls are made during a scan
- [ ] Touching a ticket file reorders the lanes on the next rescan (visible in the browser within one poll cycle)
- [ ] The board test script covers the new ordering

## Comments

Completed by Sandcastle.
