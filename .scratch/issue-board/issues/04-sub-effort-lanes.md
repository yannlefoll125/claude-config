# 04: Sub-effort lanes

**What to build:** Umbrella efforts show their buildable chunks. The scan
looks one level below each effort directory; any nested directory with its own
`issues/` dir becomes its own lane, labeled with its parent (e.g.
"effort / sub-effort"). Sub-effort cards, blocking edges, and numbering stay
scoped to the sub-effort's own `issues/` directory, matching the tracker
conventions. Nesting does not recurse further.

**Blocked by:** 01 (walking skeleton).

**Status:** done

- [ ] A fixture with an umbrella effort holding two sub-efforts renders three
      potential lanes: the parent (if it has its own `issues/`) and one per
      sub-effort, each labeled with the parent.
- [ ] Sub-effort tickets never mix into the parent's lane; directories
      without an `issues/` dir produce no lane.
- [ ] Bash-harness tests at the JSON seam cover sub-effort discovery, lane
      labeling, and scoping.

## Comments

Completed by Sandcastle.
