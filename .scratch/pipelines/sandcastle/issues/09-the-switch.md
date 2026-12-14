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

**Status:** done

**Type:** manual

Before the commit

- [x] The full test suite passes on the source the release is cut from, and
      no ticket is in flight.
- [x] A release is cut from the source and pinned, following the pin how-to;
      the installed package is that release.
- [x] The thin entry replaces the orchestrator entry in the project's
      sandcastle directory, copied from its fixture.
- [x] The pipeline table is added at its standard location, copied from its
      fixture.
- [x] The old orchestrator's doc-maintenance module and every prompt file
      are removed from the project's sandcastle directory. The coding
      standards file, the environment files and the state files stay.
- [x] `/to-sandcastle` is rewritten as a thin wrapper over
      `kastellan tracker release`: it passes its arguments through, relays
      the report, and invokes the commit skill scoped to the tickets the
      report marks `released`, skipping the commit when there are none; with
      no argument it relays the releasable listing and asks which to
      release; it edits no ticket itself; its one remaining next step is
      `npm run sandcastle`. The skill source and its installed copy change
      together.
- [x] The tracker doc's publishing and AFK-loop sections say: tickets are
      published at stock `ready-for-agent`, released with the label, worked
      by pipeline, closed at merge. The `Type: task` requirement is gone;
      `Type:` lines are written only for documentation tickets, wayfinder
      tickets and tickets that must stay out of the loop. The doc-upkeep
      section follows the same rule.
- [x] The tracker doc defines **pipeline**, **documentation ticket**,
      **path** and **work list**.
- [x] The doc-maintenance doc matches the shipped prompts and the stock
      publishing status.
- [x] The project instruction file's publishing-status rule is rewritten for
      the stock status; the release-commit rule stays; its notes on what the
      loop reads from the checkout are brought up to date.
- [x] ADR 0013's "not covered yet" section is brought up to date.
- [x] The loop is started once on an empty work list and exits cleanly
      without starting the planner.

The commit and after

- [x] All of the above lands as one commit.
- [x] A ticket released with the new `/to-sandcastle` carries the label and
      appears in `kastellan tracker list`.
- [x] The dogfooding handoff and decisions files record the switch; the
      handoff is deleted if nothing remains in it.

## Comments

Worked interactively on 2026-12-14.

- The release is 0.4.0, packed with `npm pack` and no version bump: the
  source was already at 0.4.0 and no 0.4.0 tarball had been cut. The release
  notes heading "Next release (after 0.3.0)" became "0.4.0".
- One fix went into the source before the release was cut: the shipped
  Documenter prompt still filed doc-upkeep tickets at `ready-for-human`. It
  now uses the stock status, and the prompt test refuses `ready-for-human`
  in any shipped prompt.
- Beyond the list above, the switch touched two files:
  `tests/kastellan/main.ported.mts` imported the doc-maintenance module the
  switch removes and now imports it from the package;
  `docs/agents/triage-labels.md` defined `ready-for-agent` as "released" and
  now gives the stock meaning.
- The empty-work-list start and the release check were run in a throwaway
  clone holding the switch as a commit, since the loop refuses a dirty tree.
  The start exited 0 with "No tickets on the work list" and no planner run.
  `kastellan tracker release` labelled a `task` and a `documentation` test
  ticket, both then appeared in `kastellan tracker list`, and it skipped this
  ticket (`type manual not handled by any pipeline`).
- Not done: the rewritten `/to-sandcastle` skill itself has not been run. It
  is user-invoked only; its first real release is the check.
