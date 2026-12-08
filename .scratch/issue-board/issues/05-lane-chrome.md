# 05: Lane chrome

**What to build:** The at-a-glance cockpit reading. Lanes are collapsible;
efforts whose every ticket is in Done/Wontfix statuses are auto-collapsed.
Each lane header shows per-column card counts (so a collapsed lane still tells
its state) and links to the effort's spec or map when one exists. Lane order:
active efforts first, then all-done efforts, alphabetical within each group —
stable across polls.

**Blocked by:** 02 (status columns — all-done detection), 04 (sub-effort
lanes — ordering and chrome apply to them too).

**Status:** done

- [ ] Any lane can be collapsed/expanded; all-done lanes start collapsed.
- [ ] Lane headers show per-column counts and a spec/map link when the effort
      has one.
- [ ] Lanes order active-first, alphabetical within group, and the order
      doesn't jump between polls.
- [ ] Bash-harness tests at the JSON seam cover the all-done flag, per-column
      counts, spec/map reference presence, and lane ordering.

## Comments

Completed by Sandcastle.
