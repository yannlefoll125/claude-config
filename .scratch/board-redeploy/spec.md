# Spec: board redeploy

Status: ready-for-human

## Problem Statement

The board server loads its code once at startup. The Sandcastle AFK loop merges
work into the main checkout while the board is running — including changes to
the board itself, like a new API endpoint — but the running process keeps
executing the old server code until someone notices and restarts it by hand.
Likewise, a browser tab left open on the board keeps running the page's old
JavaScript: a merge that adds a tab or fixes the UI is invisible until a manual
reload. Watching the AFK loop land board changes means babysitting the very
tool that exists to avoid babysitting.

## Solution

The board redeploys itself. The server process runs under a file watcher
(`tsx watch`), so any change to the server code on disk — an agent merge into
master or a manual edit — restarts it within a second; the client already polls
every 3 seconds, so a restart heals itself on the next poll. For the page, the
server includes a content hash of the page file in an existing poll response;
when an open tab sees the hash change, it reloads itself. Both mechanisms stay
inside the board's established no-build, polling design: no bundler, no vite,
no proxy, no git hooks, no SSE, no coupling to the Sandcastle loop. Starting
the board remains a manual npm script; this feature only keeps a running board
fresh.

## User Stories

1. As an AFK-loop operator, I want the board server to restart itself when a
   merge changes its code, so that new endpoints work without me noticing or
   intervening.
2. As the maintainer, I want the restart to trigger on any change to the
   server code on disk — agent merge, my own commit, or an uncommitted edit —
   so that there is one mechanism with no special cases for who moved master.
3. As the maintainer, I want the restart to be sub-second and automatic, so
   that an open dashboard recovers on its next 3-second poll without my input.
4. As an AFK-loop operator, I want an open board tab to reload itself when a
   merge changes the page, so that UI added by the loop appears on screen
   while I'm away from the keyboard.
5. As the maintainer, I want the tab reload to ride the existing poll rather
   than a push channel, so that the board keeps its no-watcher, no-SSE design.
6. As the maintainer, I want merges that only touch data (tickets, status,
   audit records) to cause no restart and no reload, so that the board stays
   steady when nothing about the board itself changed.
7. As the maintainer, I want to keep starting the board with the same single
   npm script, so that the redeploy behavior costs no new setup or daemon.
8. As the maintainer, I want the board to stay a no-build vanilla app, so that
   the redeploy feature doesn't smuggle in a bundler or dev-server toolchain.
9. As a user with the board stopped, I want nothing new to run or supervise,
   so that the feature is inert unless I started the board myself.
10. As the maintainer, I want failed polls during a restart to be silently
    retried by the existing poll cycle, so that a redeploy never surfaces as
    an error state on screen.
11. As the maintainer, I want the page reload to fire only on a real content
    change of the page file, so that tabs don't reload spuriously on every
    poll or data update.
12. As a test author, I want the poll response's page hash observable over
    HTTP against a fixture tree, so that the reload trigger is testable at the
    existing board seam.
13. As a test author, I want a smoke test proving the watched server serves
    new code after its file changes, so that losing the watch flag from the
    npm script can't regress silently.

## Implementation Decisions

- **Server restart = `tsx watch`.** The npm `board` script runs the server
  under `tsx watch` instead of plain `tsx`. That is the entire restart
  mechanism: no git hook, no post-merge integration, no vite, no proxy, no
  loop involvement. It restarts on changes to the server module and its
  imports, which is exactly the set of changes a restart can help with —
  everything else (tickets, sandcastle status, audit log, the page itself) is
  already read from disk per request.
- **Trigger scope is "server code changed on disk".** This covers agent
  merges, manual commits, and uncommitted edits uniformly; filtering out
  data-only merges comes free because the watcher only watches code.
- **Blunt restart.** No draining, no graceful shutdown, no "restarting" UI
  state. The restart gap is sub-second; the client's existing 3-second
  `no-store` polls fail at most once and succeed on the next cycle.
- **Page freshness = content hash on an existing poll.** The server computes a
  content hash of the page file (which it already reads from disk) and
  includes it as a field in the board JSON poll response. The client remembers
  the first hash it sees and calls `location.reload()` when a later poll
  returns a different one. First poll never reloads; a missing hash field
  (old server still running) never reloads.
- **No new endpoints, no new processes, no schema beyond one field.** The
  hash is one added field on the existing board payload; the API contract is
  otherwise unchanged (GET/HEAD only, 405 otherwise, `no-store`).
- **Lifetime unchanged.** The board stays manually started; supervision or
  loop-managed startup is explicitly not part of this feature.

## Testing Decisions

- Good tests here assert external behavior over HTTP against the real server,
  never implementation details: what the JSON contains and how the page
  behaves, not how the hash is computed or what tsx does internally.
- **Page-hash tests** extend the existing board server suite at its
  established seam: start the real server on an ephemeral port against a
  fixture tree, assert the board poll response carries a page-hash field,
  rewrite the page file on disk, and assert the next response's hash differs.
  Prior art: the existing board tests that assert lanes/cards JSON and that
  edits to fixture files are reflected without restart.
- **Watch smoke test** at the same process-level seam: launch the watched
  server command against a temp copy of the server code, confirm a response,
  mutate the copied server file, and poll until the process serves the changed
  behavior. One test, guarding the wiring (the watch flag reaching the
  process), accepting that the watch implementation itself is third-party.
- The client-side reload (`location.reload()` on hash change) stays untested,
  consistent with the suite's existing treatment of the page's inline JS.

## Out of Scope

- Supervision: starting the board automatically, keeping it alive, or having
  the Sandcastle loop own the board process.
- Graceful restarts, request draining, or any "restarting…" UI.
- Vite, any bundler, dev-server proxying, or a build step (recorded no-build
  decision stands).
- Git hooks or any git-event integration as a restart trigger.
- File watching or SSE push toward the browser; the page hash rides the
  existing poll.
- Restarting on data-only changes; data freshness is already handled
  per-request.
- Hosting, auth, or anything beyond localhost (unchanged from the board spec).

## Further Notes

- Decision log: `.scratch/board-redeploy/decisions.md` (grilling, 2026-12-08).
- The original idea arrived as "server restart on merge + vite dev proxy";
  exploration showed the board's per-request disk reads make most of a
  "redeploy" unnecessary, shrinking the feature to one npm-script word plus a
  hash field. If the board ever gains a build step, this spec's mechanism
  (watch + page hash) needs revisiting.
- An open tab that was loaded before this feature ships runs page JS without
  the hash check; it picks up the behavior after one manual reload.
