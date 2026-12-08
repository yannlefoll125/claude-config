# 02: Ticket, model, branch — and the ticket link

**What to build:** Each agent row on the Sandcastle tab shows which ticket the
agent is working, which model it actually runs on, and its work branch; the
ticket is a link that opens the board's ticket view for it.

The recorder captures, per agent: the actual model string passed to the agent
(never inferred from a role→model mapping), the ticket id as its
repo-relative path taken directly from the plan (never derived by reversing
the branch name, which is ambiguous), and the branch. The endpoint passes them
through verbatim. The row links to the ticket using whatever ticket view the
board has at the time (the detail panel where present, otherwise a sensible
fallback such as showing the path). Planner and merger rows, which work no
single ticket, render without one.

**Blocked by:** 01 (walking skeleton)

**Status:** done

- [ ] Recorder records model, ticket path, and branch per agent; seam test asserts all three pass through the endpoint verbatim
- [ ] Rows display ticket, model, and branch; agents without a ticket (planner, merger) render cleanly
- [ ] The ticket on a row links to the board's ticket view

## Comments

Completed by Sandcastle.
