# Board treatment of released tickets

Type: grilling
Status: resolved

## Question

The release gate is now a `Labels: Sandcastle` line, not
`Status: ready-for-agent` (planner pre-filtering answer, items 8 to 12). The
board maps statuses to columns, and its `ready-for-agent` column no longer
means "released to the AFK loop". How does the board show released tickets:
a label chip on the card, a dedicated column, or the existing column
re-keyed to the label? Does the frozen v1 board data model (kastellan effort)
gain a `labels` field, and is this in the kastellan half alongside the type
chip or cuttable with it?

## Answer

Resolved 2026-12-13 via a one-by-one grilling walk. The user reframed the
question along Jira's lines: tickets have a state machine, and a board is one
view over them. Two boards follow, and only the first is built here.

1. **Tracker board**: the existing board. Columns stay a plain view of the
   stock tracker's `Status:` values, unchanged. Released tickets are shown by
   a label chip on the card, next to the existing working LED. No Released
   column, no re-keyed column.
2. **Loop board**: a second board showing kastellan's view of the same
   tickets (where a ticket sits in the AFK loop). Its states are **derived
   only**, never stored: the label is the one thing kastellan writes on a
   ticket, so no second state machine competes with the tracker's. The states
   are transient; the need is mainly to see where an in-implementation ticket
   sits. **Out of scope for this map**; filed as
   `.scratch/inbox/loop-board.md`.
3. **No label filter** in this effort. It was a stand-in for the loop board;
   it can be added later without changing the card data.
4. **Rename**: the web app is the **Kastellan Dashboard**, `dashboard` in
   technical names, because it will keep growing heterogeneous parts (boards,
   the Sandcastle tab, the audit tab). Renamed everywhere with no aliases:
   `kastellan dashboard`, `dashboard.port`, `KASTELLAN_DASHBOARD_PORT`,
   `KASTELLAN_DASHBOARD_PAGE`, `--dashboard-port`, `src/dashboard/`, and this
   repo's `npm run dashboard`. "Board" then means one view inside the
   dashboard. Carried by the kastellan half.
5. **Card data**: each card gains a generic `labels: string[]`, every label
   on the ticket's `Labels:` line, parsed like `Status:` and `Type:` (bold
   markers stripped, comma-separated). One chip per label; the tracker board
   does not know which label is the gate. Additive to the frozen v1 card
   model; the loop board will read the same field.

Facts found: cards already carry `type` and the page already renders a type
badge, so the map's "board type chip" is mostly built; what remains is
applying the type normalization. The Sandcastle tab is not a board and is
untouched by this decision.

Not grilled, left to the spec: whether the gate label is matched
case-insensitively.
