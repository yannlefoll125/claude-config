# 02: Status columns and badges

**What to build:** The board reads as a pipeline. Each lane shows five merged
columns — Inbox, Ready for human, Ready for agent, Done, Wontfix — and every
card lands in the right one: `needs-triage`, `needs-info`, missing and unknown
statuses → Inbox; `ready-for-human` → Ready for human; `ready-for-agent` and
`claimed` → Ready for agent; `done` and `resolved` → Done; `wontfix` →
Wontfix. The card keeps its exact raw status string as a badge so the merged
columns hide nothing; wayfinder tickets additionally show their `Type:` as a
badge. Done and Wontfix columns are collapsed by default so live columns get
the width.

**Blocked by:** 01 (walking skeleton).

**Status:** done

- [ ] Every status string from the tracker conventions maps to its column;
      unknown and missing statuses land in Inbox with their raw badge — no
      card is ever dropped.
- [ ] Wayfinder tickets appear with a `Type:` badge and their
      `claimed`/`resolved` statuses in the right columns.
- [ ] Done and Wontfix are collapsed by default and expandable.
- [ ] Bash-harness tests at the JSON seam cover the full mapping, including
      unknown-status and missing-status tickets and wayfinder tickets.

## Comments

Completed by Sandcastle.
