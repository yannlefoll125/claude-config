# Board treatment of released tickets

Type: grilling

## Question

The release gate is now a `Labels: Sandcastle` line, not
`Status: ready-for-agent` (planner pre-filtering answer, items 8 to 12). The
board maps statuses to columns, and its `ready-for-agent` column no longer
means "released to the AFK loop". How does the board show released tickets:
a label chip on the card, a dedicated column, or the existing column
re-keyed to the label? Does the frozen v1 board data model (kastellan effort)
gain a `labels` field, and is this in the kastellan half alongside the type
chip or cuttable with it?
