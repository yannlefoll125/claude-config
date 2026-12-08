# 04: Aligned card title columns

**What to build:** Card titles on the Audit Records tab become a set of
fixed-width columns instead of one run-on `·`-separated line, so that every
field — role, ticket, model, outcome, duration, cost, and in/out tokens —
sits vertically aligned with the same field on every other card. Scanning
down a session, all the costs line up under each other, all the durations
line up, and so on, making the column of cards readable at a glance. Each
column gets a width appropriate to its typical values; the same column
layout applies to every card in every session, so alignment holds across
session groups too. A planner or merger card, which has no ticket, keeps an
empty slot where the ticket column is, so its later fields still line up
with ticketed cards. A value too long for its column truncates with an
ellipsis rather than breaking the alignment, with the full value still
reachable (tooltip or the existing card expansion). Numeric columns
(duration, cost, tokens) align so their figures compare easily down the
column. Everything else about the cards is unchanged: the failed and
escalated visual marks, the ticket link to the card side panel, click-to-
expand, and the session headers.

**Blocked by:** None (can start immediately).

**Status:** done

- [ ] Every card title renders its fields in fixed-width columns; the same
      field is vertically aligned across all cards in a session and across
      sessions.
- [ ] Cards without a ticket (planner, merger) keep later columns aligned
      with ticketed cards.
- [ ] A value wider than its column truncates with an ellipsis instead of
      shifting the columns that follow it; the full value remains reachable.
- [ ] Numeric fields (duration, cost, in/out tokens) read as comparable
      figures down the column.
- [ ] Failed/escalated styling, ticket links, card expansion, and session
      headers behave exactly as before.

## Comments

Completed by Sandcastle.
