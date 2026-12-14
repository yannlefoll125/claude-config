# 01: Dashboard tests do not depend on lane activity timing

**What to build:** The dashboard tests pass or fail on what the dashboard
serves, never on how fast the test wrote its fixture files. Today
`test_board_flags_blocked_cards` fails now and then in a full suite run and
passes alone. Cause: the dashboard orders lanes with unfinished work first,
then by newest file activity (modification time), and by name only as a
tie-break. The test writes two lanes one after the other and expects name
order, which holds only while both lanes' files share one timestamp. Under
load the lane written later is newer and comes first. In the failed run
every blocked flag was right; only the lane order differed.

The dashboard's ordering is intended and stays as it is. The fix is in the
tests.

**Blocked by:** None (can start immediately)

**Status:** done
**Labels:** Sandcastle

- [ ] `test_board_flags_blocked_cards` gives the same result whatever the
      gap between the writes of its two lanes.
- [ ] Every other dashboard test that expects an order across two or more
      unfinished lanes is found and made independent of write timing in the
      same way. Known so far: the lanes-cards-and-bodies test and the
      sub-effort lanes test.
- [ ] Each fixed test still fails when the thing it checks is wrong: a wrong
      blocked flag, a missing lane or a missing card is still caught.
- [ ] One test states the intended order on purpose, with timestamps it sets
      itself: unfinished lanes before all-done lanes, newest activity first,
      name as tie-break. If such a test exists already, it is kept and no
      second one is added.
- [ ] No change to the dashboard server's behaviour.
- [ ] The full suite passes.

## Comments

Completed by Sandcastle.
