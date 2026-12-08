# Spec: issue board

Status: ready-for-human

## Problem Statement

The issue tracker is a tree of markdown files under `.scratch/`. That is great
for agents and for git, but the human running the show has no overview: seeing
what `needs-triage`, what is `ready-for-human`, what the Sandcastle AFK loop is
currently chewing on, and what is blocked means opening files one by one or
grepping `Status:` lines. While the AFK loop runs there is no cockpit to watch
tickets move; across several concurrent efforts there is no at-a-glance picture
of where each one stands.

## Solution

A light, read-only webapp: a board-style dashboard over the local tracker. An
npm script starts a small server that reads the working tree live and serves a
single page on localhost. The page shows one collapsible swimlane per effort
(sub-efforts as their own lanes), with five status columns; cards are the
ticket files, badged with their exact status and dimmed when blocked. Clicking
a card opens a side panel rendering the full ticket markdown, comments
included, plus the ticket's repo-relative path (its id) for copy-paste into a
session. The page polls every few seconds, so the board stays current while
Sandcastle works. The board never writes: every status change keeps flowing
through the existing commands (`/to-tickets`, `/to-sandcastle`, the Sandcastle
merge phase).

## User Stories

1. As the maintainer, I want a single page showing every effort's tickets by
   status, so that I can see where all work stands without opening files.
2. As the maintainer, I want to start the board with one npm script and get a
   localhost URL, so that running it costs no setup.
3. As an AFK-loop operator, I want the page to refresh itself every few
   seconds, so that I can watch tickets move while Sandcastle runs without
   touching the browser.
4. As the maintainer, I want one swimlane per effort, so that concurrent
   efforts stay visually separate.
5. As the maintainer, I want sub-efforts shown as their own lanes labeled with
   their parent, so that umbrella efforts don't hide their buildable chunks.
6. As the maintainer, I want lanes to be collapsible, and all-done efforts
   collapsed automatically, so that finished work doesn't crowd the screen.
7. As the maintainer, I want five workflow columns (Inbox, Ready for human,
   Ready for agent, Done, Wontfix), so that eight-plus raw status strings read
   as a pipeline.
8. As the maintainer, I want Done and Wontfix collapsed by default, so that
   the live columns get the width.
9. As the maintainer, I want each card to show its exact `Status:` string as a
   badge, so that the merged columns never hide the underlying state.
10. As the maintainer, I want tickets with no `Status:` line surfaced in
    Inbox, so that half-published tickets can't silently disappear.
11. As the maintainer, I want wayfinder tickets on the board with their
    `Type:` as a badge and `claimed`/`resolved` mapped into the columns, so
    that wayfinding efforts are as visible as implementation ones.
12. As the maintainer, I want a card dimmed when its `Blocked by:` tickets
    aren't done, so that I don't release or start blocked work.
13. As the maintainer, I want to click a card and read the whole ticket —
    body and `## Comments` — in a side panel, so that reviewing a ticket
    doesn't mean switching to an editor.
14. As the maintainer, I want the ticket's repo-relative path visible and
    copyable in the detail panel, so that I can paste the ticket id straight
    into a Claude session or command.
15. As the maintainer, I want each lane's header to link to the effort's spec
    or map, so that the context behind the tickets is one click away.
16. As the maintainer, I want per-column card counts in each lane, so that a
    collapsed lane still tells me its state.
17. As the maintainer, I want the board to be strictly read-only, so that no
    drag or click can bypass the semantics of `/to-sandcastle` and friends.
18. As the maintainer, I want the server to read the working tree live on
    every poll, so that edits from any source (me, an agent, a merge) show up
    without restarts.
19. As a future user of other repos, I want the tracker root to be a
    parameter internally, so that the tool could later be pointed at another
    project's tracker without rework.
20. As the maintainer of a config repo, I want the app to run without a build
    step or heavy dependencies, so that the tool stays as light as the repo's
    existing tooling.

## Implementation Decisions

- Read-only throughout: the server exposes no mutating endpoint; the frontend
  has no write affordance. Status transitions remain owned by the existing
  flows.
- One `tsx` entrypoint runs the server, matching the repo's existing no-build
  `tsx` habit (as with Sandcastle). Started via an npm script; prints the
  localhost URL; port configurable with a sane default.
- The server scans the tracker root for effort directories and, one level
  down, sub-effort directories; a directory is a lane iff it has an `issues/`
  dir. Cards are exactly the files in those `issues/` dirs. Specs, maps,
  decision logs, drafts, and the inbox are not cards; the lane payload carries
  a reference to the effort's spec/map for the header link.
- Ticket parsing follows the tracker conventions doc: `Status:` line near the
  top (missing → Inbox), `Type:` line for wayfinder tickets, `Blocked by:`
  numbers resolved within the same `issues/` dir, `## Comments` section,
  ticket id = repo-relative path.
- Column mapping: Inbox ← `needs-triage`, `needs-info`, missing; Ready for
  human ← `ready-for-human`; Ready for agent ← `ready-for-agent`, `claimed`;
  Done ← `done`, `resolved`; Wontfix ← `wontfix`. Unknown status strings land
  in Inbox with their raw badge, never dropped.
- A card is blocked iff any ticket listed on its `Blocked by:` line is not in
  the Done column's statuses.
- Single JSON endpoint returns the whole board — lanes, cards, and full ticket
  bodies — in one payload; the dataset is small enough that the detail panel
  needs no second request. The frontend polls this endpoint (~3 s) and
  re-renders on change.
- Frontend is one static page (vanilla HTML/JS/CSS) served by the same
  process. Markdown rendering for the detail panel happens client-side and
  must not introduce a build step; a single small renderer dependency or a
  minimal built-in renderer are both acceptable.
- The tracker root is an internal parameter (argument or env) defaulting to
  this repo's `.scratch/`; this is the seam for both tests and possible later
  distribution. Distribution itself is not built now.
- Lane order: active efforts first (any non-Done card), then all-done efforts
  (collapsed); stable alphabetical within each group.

## Testing Decisions

- Good tests here assert external behavior at the highest seam: start the real
  server against a fixture tracker directory and assert on the JSON it serves.
  No assertions on parser internals, module structure, or the DOM.
- One seam only: the board JSON endpoint. The parse/scan layer is exercised
  through it; the vanilla frontend is a thin render of the same JSON and gets
  no browser-harness tests.
- Tests live in the existing bash CLI-seam harness (`tests/run` conventions:
  `test_*` functions, fresh scratch dir per test, `run`/`assert_*` helpers).
  Each test builds a fixture `.scratch/` tree in the scratch dir, starts the
  server on an ephemeral port pointed at it, curls the endpoint, and asserts
  on the JSON; the server is torn down with the test.
- Behaviors to cover at that seam: status→column mapping incl. unknown and
  missing statuses; blocked computation (blocked, unblocked by `done`,
  cross-referencing only within one `issues/` dir); wayfinder tickets
  (`Type:`, `claimed`/`resolved`); sub-effort lanes; non-ticket files
  excluded; comments present in the ticket body payload; lane ordering and
  all-done detection.
- Prior art: `tests/lint.sh` and siblings — same harness, same style of
  black-box assertions against a real tool run.

## Out of Scope

- Any write path: changing statuses, editing tickets, adding comments, drag
  and drop mutations.
- Hosting, auth, multi-user access, or a shareable static export.
- External trackers (Jira, GitHub Issues) or any data source other than a
  local tracker directory following this repo's conventions.
- Cards for non-ticket files (specs, maps, decision logs, drafts, inbox).
- File watching / SSE push; polling is the freshness mechanism.
- Packaging or publishing the tool for other repos (only the tracker-root
  seam is kept).
- Frontend/browser automated tests.

## Further Notes

- Grilling decisions behind this spec: `.scratch/issue-board/decisions.md`.
- Tracker conventions this feature depends on are documented in
  `docs/agents/issue-tracker.md` and `docs/agents/triage-labels.md`; if those
  conventions evolve (new statuses, new layout), the board's parser and column
  mapping are the touchpoints.
- Published at `ready-for-human` per this repo's tracker conventions:
  `ready-for-agent` is reserved for `/to-sandcastle`.
