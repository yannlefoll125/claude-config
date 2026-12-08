# 03: Blocked-dimming

**What to build:** A card whose `Blocked by:` tickets aren't finished is
visibly dimmed, so the user never releases or starts gated work. `Blocked by:`
numbers resolve only within the same `issues/` directory; a card is blocked
iff any listed ticket is not in a Done-column status (`done`/`resolved`). A
reference to a number that doesn't exist counts as blocking (fail visible, not
silent).

**Blocked by:** 02 (status columns — defines the done-status set).

**Status:** done

- [ ] A card with an unfinished blocker renders dimmed; once every blocker is
      `done`/`resolved` it renders normally.
- [ ] Blocking edges never cross `issues/` directories.
- [ ] Bash-harness tests at the JSON seam cover: blocked, unblocked after all
      blockers done, multiple blockers with one open, and a dangling blocker
      reference.

## Comments

Completed by Sandcastle.
