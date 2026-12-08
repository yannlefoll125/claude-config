# 01: Server self-restarts under tsx watch

**What to build:** While the board is running, a change to the board server's
code on disk — a Sandcastle merge into the main checkout, a manual commit, or
an uncommitted edit — takes effect without anyone restarting anything: the
server process restarts itself within a second, and an open dashboard recovers
on its next poll. The mechanism is the npm board script running the server
under `tsx watch` instead of plain `tsx`; there is no git hook, no vite, no
proxy, no loop coupling, and starting the board stays a manual npm script.

**Blocked by:** None (can start immediately)

**Status:** done

- [ ] The npm board script runs the server under the tsx file watcher; plain
      single-run invocation is no longer how the script starts the server.
- [ ] A smoke test at the process seam launches the watched server against a
      temp copy of the server code, confirms a response, mutates the copied
      server file, and polls until the process serves the changed behavior.
- [ ] Data-only changes (tickets, sandcastle status, audit log, the page file)
      cause no restart — existing board tests still pass unchanged.
- [ ] Blunt restart: no draining, no graceful shutdown, no new UI state.

## Comments

Completed by Sandcastle.
