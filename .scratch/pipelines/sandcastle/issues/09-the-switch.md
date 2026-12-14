# 09: The switch

**What to build:** This repo's loop stops running from the checkout and
starts running from the pinned kastellan release, and the repo moves to the
stock release path, in one commit made outside the loop. This ticket is
never released to the loop: it replaces the loop's own entry, so it is
worked in an interactive session. Its `Type:` is one no pipeline handles,
which keeps it out under both the present gate and the label gate. Falling
back is reverting the commit and reinstalling. See the spec's "The switch"
and "Release path cutover" decisions, the dogfooding decisions' rules for
step 3, the pin how-to in the project instruction file, and user stories 69
to 78, 81 and 82.

**Blocked by:** 07, 08

**Status:** ready-for-human

**Type:** manual

Before the commit

- [ ] The full test suite passes on the source the release is cut from, and
      no ticket is in flight.
- [ ] A release is cut from the source and pinned, following the pin how-to;
      the installed package is that release.
- [ ] The thin entry replaces the orchestrator entry in the project's
      sandcastle directory, copied from its fixture.
- [ ] The pipeline table is added at its standard location, copied from its
      fixture.
- [ ] The old orchestrator's doc-maintenance module and every prompt file
      are removed from the project's sandcastle directory. The coding
      standards file, the environment files and the state files stay.
- [ ] `/to-sandcastle` is rewritten as a thin wrapper over
      `kastellan tracker release`: it passes its arguments through, relays
      the report, and invokes the commit skill scoped to the tickets the
      report marks `released`, skipping the commit when there are none; with
      no argument it relays the releasable listing and asks which to
      release; it edits no ticket itself; its one remaining next step is
      `npm run sandcastle`. The skill source and its installed copy change
      together.
- [ ] The tracker doc's publishing and AFK-loop sections say: tickets are
      published at stock `ready-for-agent`, released with the label, worked
      by pipeline, closed at merge. The `Type: task` requirement is gone;
      `Type:` lines are written only for documentation tickets, wayfinder
      tickets and tickets that must stay out of the loop. The doc-upkeep
      section follows the same rule.
- [ ] The tracker doc defines **pipeline**, **documentation ticket**,
      **path** and **work list**.
- [ ] The doc-maintenance doc matches the shipped prompts and the stock
      publishing status.
- [ ] The project instruction file's publishing-status rule is rewritten for
      the stock status; the release-commit rule stays; its notes on what the
      loop reads from the checkout are brought up to date.
- [ ] ADR 0013's "not covered yet" section is brought up to date.
- [ ] The loop is started once on an empty work list and exits cleanly
      without starting the planner.

The commit and after

- [ ] All of the above lands as one commit.
- [ ] A ticket released with the new `/to-sandcastle` carries the label and
      appears in `kastellan tracker list`.
- [ ] The dogfooding handoff and decisions files record the switch; the
      handoff is deleted if nothing remains in it.
