# 16: Migrate this repo onto the package (acceptance)

Type: task
Status: ready-for-agent

Spec: `../spec.md` — this ticket is the spec's acceptance constraint
(decision 15): this repo runs on the package.

**What to build:** This repo becomes kastellan's first real consumer. The
orchestration main file imports the drop-in module and carries judgment bags
(roles, tickets, escalation links, assess policies — the hand-woven
`tracked()`/`beat()` plumbing disappears); the board npm script runs the
package's server; the old ad-hoc env names (`BOARD_ROOT`, `PORT`,
`SANDCASTLE_STATUS`, `SANDCASTLE_AUDIT`, `BOARD_PAGE`, the old variant var)
are replaced by their `KASTELLAN_*` equivalents everywhere they appear (docs
included); in-repo modules and tests superseded by package ones are deleted.
Upstream init refuses an existing `.sandcastle/`, so this migration is a
hand swap, not a re-init. Judgment placement follows the Payload skill's
method (ticket 15) if it has landed, but does not wait for it.

**Blocked by:** 11 (drop-in module), 13 (board from the package).

- [ ] The main file contains template logic plus judgment bags only — no
      local instrumentation plumbing remains (prototype benchmark: 410 → 187
      lines for the same template)
- [ ] `npm run sandcastle` records to status and audit files as before;
      escalation links and assess overrides behave per the seam-2 contract
- [ ] `npm run board` serves lanes, loop status, and audit tabs from the
      package against this repo
- [ ] No reference to a dropped env name remains anywhere in the repo
- [ ] The full bash suite is green; superseded local modules/tests are gone
- [ ] A short smoke note (what was run, what was observed) lands in this
      ticket's comments on close
