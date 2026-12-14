# 06: Label chips on the tracker board

**What to build:** A dashboard user sees which tickets are released. Each
card on the tracker board carries a generic `labels` list, every label on
the ticket's `Labels:` line, and the page renders one chip per label next to
the existing working indicator. The tracker board does not know which label
is the gate, has no label filter, and keeps its columns as a plain view of
`Status:` values. See the spec's "Kastellan Dashboard" decisions and user
stories 49, 50 and 52; the choice comes from the board treatment answer
(`../../issues/05-board-released-tickets.md`).

**Blocked by:** 04

**Status:** done

**Type:** task

- [ ] Each card in the dashboard's JSON has `labels: string[]`: the ticket's
      labels in file order, case preserved, and an empty list when the
      ticket has no `Labels:` line.
- [ ] Bold and plain `Labels:` lines are both read.
- [ ] The page shows one chip per label on each card, next to the working
      indicator, for any label, not only the gate label.
- [ ] Columns and the rest of the card data are unchanged; there is no
      filter control.
- [ ] Releasing a ticket with `kastellan tracker release` makes its chip
      appear on the next poll without restarting the server.
- [ ] Tests at the dashboard server seam (real server, ephemeral port,
      fixture tree) assert `labels` on cards for tickets with no label, one
      label and several labels.
- [ ] The package typechecks strict and the full test suite passes.

## Comments

Completed by Sandcastle.
