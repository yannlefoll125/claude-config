# 02: One ticket reader for the CLI and the dashboard

**What to build:** Prefactor. Today the tracker CLI and the dashboard server
each parse ticket files on their own. After this ticket both read tickets
through one module, so the type, label and blocking rules that later tickets
add are written once. Two visible fixes ride along. First, the tracker CLI
resolves its root through the shared config loader, like the dashboard: the
`tracker.root` value of the config file, overridden by the existing
environment variable. Second, **closed** means `Status:` is `done`,
`resolved` or `wontfix`, everywhere: a `wontfix` ticket is no longer listed
as open, and as a blocker it no longer blocks. A ticket with no `Status:`
line stays open. A blocker number that matches no ticket file in the same
`issues/` directory counts as not closed. See the spec's "Ticket reading"
and "Configuration" decisions and user stories 42 and 43.

**Blocked by:** 01

**Status:** done

**Type:** task

- [ ] The CLI's tracker commands and the dashboard's cards are produced from
      the same ticket-reading module; no second parser of `Status:`,
      `Type:` or `Blocked by:` remains.
- [ ] `kastellan tracker list`, `view` and `close` read the tracker root from
      the config file when the environment variable is unset, and the
      environment variable still wins when set.
- [ ] `kastellan tracker list` omits tickets whose status is `wontfix`, as it
      already omits `done` and `resolved`.
- [ ] On the dashboard, a card blocked only by a `wontfix` ticket is not
      shown as blocked; a card naming a blocker number with no matching file
      is shown as blocked.
- [ ] The dashboard's JSON and the CLI's output are otherwise unchanged
      (existing assertions keep passing without edits beyond these two
      rules).
- [ ] Tests at the CLI seam (fixture tracker tree) cover the config-file
      root, the environment override and `wontfix`; tests at the dashboard
      server seam cover the two blocking cases.
- [ ] The package typechecks strict and the full test suite passes.

## Comments

Completed by Sandcastle.
