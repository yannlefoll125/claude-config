# 01: Audit endpoint and tab walking skeleton

**What to build:** An operator opens the board webapp and finds a third tab,
"Audit Records". It shows one card per audit-log record (one agent run) in a
flat chronological list, refreshing on the same cadence as the other tabs.
Each card's title carries the glanceable facts: role, ticket filename
(omitted for planner/merger, whose records have no ticket), model, outcome,
duration, estimated cost, and input/output tokens in compact form (e.g.
"12.3k in / 4.1k out" — never a cache-dominated sum). Failed runs and
escalated runs are visually marked in the same styling language as the live
Sandcastle tab, an escalated card naming the record it replaces. With no
audit log on disk, the tab shows an explanatory empty-state message instead
of a blank page. Behind it, the read-only board server gains one GET
endpoint that parses the audit log line-by-line, silently skips lines that
fail to parse, serves records verbatim with no-store caching, returns an
empty record list for a missing file, and accepts an environment override
for the log path (same pattern as the Sandcastle status file).

**Blocked by:** None (can start immediately).

**Status:** done

- [ ] The board page shows an "Audit Records" tab beside "Board" and
      "Sandcastle"; the existing tabs and endpoints are untouched.
- [ ] The new endpoint serves `{records: [...]}` parsed from the audit
      log, records verbatim and in file order; non-GET/HEAD is rejected.
- [ ] A malformed log line is skipped silently; surrounding records still
      serve.
- [ ] A missing log file serves an empty record list, and the tab renders
      the empty-state message.
- [ ] The log path is overridable by environment variable; tests use it.
- [ ] Card titles show role, ticket (when present), model, outcome,
      duration, cost, and compact in/out tokens; failed and escalated runs
      are visually marked, escalation naming the replaced record.
- [ ] The tab polls on the existing 3-second text-compare tick; an
      unchanged payload does not re-render.
- [ ] End-to-end tests in the bash harness drive the real audit writer
      with synthetic events to produce the log, start the real server
      against it, curl the endpoint, and assert on the JSON — covering
      verbatim pass-through (identity, tokens, cost with basis, escalation
      link, variant, pointers), records from multiple sessions
      distinguishable by session id, malformed-line skip, missing file,
      and read-only behavior.

## Comments

Completed by Sandcastle.
