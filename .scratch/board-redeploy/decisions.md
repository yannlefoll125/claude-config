# board-redeploy — decisions (grilling 2026-12-08)

Goal: the board webapp picks up merged changes automatically. Original hypothesis
("server restart on merge + vite dev proxy") was replaced after exploring the code:
the board is a no-build `tsx` server (`board/server.mts`) that re-reads index.html
and all data from disk per request, so only `server.mts` changes need a restart.
There is no vite/bundler, deliberately (`.scratch/issue-board/decisions.md:12`).

1. **Trigger scope**: any update to master — agent merges and manual commits alike.
   In practice the trigger is "server code changed on disk", which also covers
   uncommitted edits.
2. **Mechanism**: run the server under `tsx watch` — change the npm `board` script
   to `tsx watch board/server.mts`. No git hook, no vite, no proxy, no loop
   coupling. Honors the no-build decision.
3. **Lifetime**: manual start stays (`npm run board`); this feature is restart-only.
   Supervision / loop-started board is explicitly out of scope.
4. **Stale open tabs**: server includes a content hash of `index.html` in an
   existing 3s-poll response; client does `location.reload()` when it changes.
   Still polling — not the file-watcher/SSE the issue-board spec ruled out.

Dropped as moot:
- Downtime handling: tsx watch restart is sub-second and the client already polls
  every 3s with `cache: "no-store"`, so failed polls self-heal. Blunt restart.
- Unconditional-vs-filtered restarts: filtering comes free and correct with
  tsx watch, since everything except server code is read per request.
