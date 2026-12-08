# 06: Ticket detail panel

**What to build:** Reviewing a ticket without leaving the board. Clicking a
card opens a side panel rendering the ticket's full markdown — body and
`## Comments` — from the body already in the board payload (no second
request). The panel shows the ticket's repo-relative path (its id) with a
copy affordance, ready to paste into a session or command. Markdown rendering
happens client-side and must not introduce a build step: a single small
renderer dependency or a minimal built-in renderer.

**Blocked by:** 01 (walking skeleton).

**Status:** done

- [ ] Clicking a card opens the panel with the whole ticket rendered,
      comments included; closing it returns to the board.
- [ ] The repo-relative path is displayed and copyable.
- [ ] No build step is added; the page stays a static vanilla page.
- [ ] A bash-harness test at the JSON seam asserts the payload carries the
      full body (including the comments section) and the repo-relative path
      for each card.

## Comments

Completed by Sandcastle.
