# 01: Walking skeleton — serve the board

**What to build:** The user runs an npm script and gets a localhost URL. The
page shows one lane per effort directory in the tracker, each lane a flat list
of its tickets (title and raw `Status:` string), and the page re-fetches every
few seconds so edits to ticket files show up without a reload. Under the hood:
a single no-build `tsx` entrypoint that scans the tracker root (a parameter —
argument or env — defaulting to this repo's `.scratch/`), serves one JSON
endpoint carrying the whole board including full ticket bodies, and serves the
static vanilla page from the same process on a configurable port.

**Blocked by:** None (can start immediately).

**Status:** done

- [ ] An npm script starts the server and prints the localhost URL; the page
      renders a lane per effort with its tickets' titles and raw statuses.
- [ ] Cards come only from files in `issues/` directories; specs, maps,
      decision logs, drafts, and the inbox produce no cards.
- [ ] Editing a ticket file while the page is open is reflected within a few
      seconds without a manual reload.
- [ ] The server exposes no mutating endpoint.
- [ ] A bash-harness test (existing `tests/run` conventions) builds a fixture
      tracker tree, starts the server on an ephemeral port pointed at it,
      curls the JSON endpoint, and asserts lanes, cards, and ticket bodies;
      the server is torn down with the test.

## Comments

Completed by Sandcastle.
