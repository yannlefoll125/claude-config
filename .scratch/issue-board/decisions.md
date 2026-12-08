# Issue board — grilling decisions (2026-12-08)

A light webapp: board-style dashboard over this repo's `.scratch/` issue tracker.
Decisions from the grilling walk, one per line:

1. **Data source**: this repo's local-markdown tracker (`.scratch/<effort>/issues/NN-<slug>.md`, `Status:` lines per `docs/agents/issue-tracker.md`).
2. **Primary job**: read-only monitoring cockpit. The board never writes ticket files; status changes stay in the existing flows (`/to-tickets`, `/to-sandcastle`, Sandcastle merge phase).
3. **Run model**: local, single-user. An npm script serves localhost and reads the working tree live. No hosting, no auth.
4. **Board layout**: status columns × one horizontal swimlane per effort; lanes collapsible (all-done efforts auto-collapse).
5. **Card scope**: cards = every ticket file under any `*/issues/` dir, wayfinder tickets included; sub-efforts get their own lanes. `spec.md`/`map.md`/`decisions.md`/drafts/`inbox/` are not cards; lane header links the effort's spec/map.
6. **Code home**: lives in this repo as an in-repo tool, but the tracker path stays an internal seam so it could be made distributable later (user: "might make it distributable later").
7. **Stack**: no-build `tsx` Node server (parses tickets → JSON endpoint) + vanilla HTML/JS/CSS single page. No bundler; matches the repo's existing `tsx` habit.
8. **Freshness**: client polls the JSON endpoint every ~3 s and re-renders on change. No file watcher, no SSE.
9. **Columns**: five merged stages — Inbox (`needs-triage`, `needs-info`, missing status) · Ready for human · Ready for agent (incl. `claimed`) · Done (incl. `resolved`) · Wontfix — Done and Wontfix collapsed by default; the exact status string still shows as a badge on the card.
10. **Card face & detail**: face shows NN, title, status badge, `Type:` badge for wayfinder tickets, dimmed when a `Blocked by:` reference is unresolved. Click opens a side panel rendering the full ticket markdown (incl. `## Comments`) plus the ticket's repo-relative path (its id) for copy-paste.

Next step: user invokes `/to-spec` to turn this into `.scratch/issue-board/spec.md`.

## Improvements round (2026-12-08)

Decisions from the grilling + one-by-one walk on board improvements:

11. **Lane order**: most recent activity first, replacing alphabetical — but the existing grouping stays: active lanes before all-done lanes, recency applied within each group.
12. **Activity source**: max file mtime across the lane's `issues/*.md` and `spec.md`/`map.md` (no git subprocesses; accepted that a fresh checkout resets mtimes and degrades order until work resumes).
13. **Lane expand**: expanding a lane opens all its columns, including the default-collapsed Done/Wontfix (clears that lane's per-column collapsed state); manual per-column collapse still works afterwards.
14. **In progress**: no new column and no new `Status:` value — an icon/badge on the card, which keeps its triage column.
15. **In-progress signal**: icon shows when a running Sandcastle agent's `ticket` path (from `.sandcastle/status.json`, already served at `/api/sandcastle`) matches the card id, OR the ticket's status is `claimed`.
16. **Icon style**: same glyph in two states — animated/pulsing while a Sandcastle agent is actually running, static when merely claimed.
