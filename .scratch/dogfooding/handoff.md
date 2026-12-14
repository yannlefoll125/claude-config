# Self handoff: dogfooding structure

Updated 2026-12-14 on the Linux machine (session
03830034-522a-429d-b9f4-b028757ffaba).

This is a `/self-handoff` document kept at a tracked path on purpose: the work
moves between machines and `SELF_HANDOFF.md` is excluded from git. Pick it up
with `/self-handoff continue from .scratch/dogfooding/handoff.md`. Delete it
once the loose ends below are gone.

## Where things stand

The order of work in [`decisions.md`](decisions.md), decision 10, is complete.

- **Step 1, pinned release:** done (`6ae66d5`).
- **Step 2, kastellan half through the loop:** done 2026-12-14.
- **Step 3, sandcastle half:** tickets 01 to 08 done through the loop, and
  ticket 09, the switch, made by hand on 2026-12-14. Details are in the
  ticket's comments:
  [`../pipelines/sandcastle/issues/09-the-switch.md`](../pipelines/sandcastle/issues/09-the-switch.md).

The loop now runs from release 0.4.0. What it still reads from the checkout
is listed in
[`docs/adr/0013`](../../docs/adr/0013-the-loop-runs-a-pinned-kastellan-release.md)
and in `.claude/CLAUDE.md`, "Kastellan release pin".

## How to work now

- `/to-tickets` publishes at `ready-for-agent`, with no label and usually no
  `Type:` line.
- `/to-sandcastle <effort>` releases: it labels tickets through
  `kastellan tracker release` and commits them.
- `npm run sandcastle` works the labelled tickets;
  `npm run sandcastle -- --pipelines documentation` runs one pipeline only.
- Falling back from the switch: revert its commit, then `npm install`.

## After pulling on another machine

Run `npm ci`. The pin moved to 0.4.0, and the loop installs dependencies only
in its worktrees, never in the main checkout.

## Loose ends

- **First real release with the new `/to-sandcastle`.** The skill has not
  been run since its rewrite; the command under it was checked in a clone.
- **First real loop run on the new entry.** Checked so far: the full suite,
  and a start on an empty work list. No agent has run under it yet, so the
  first run with tickets is worth watching.
- **Flaky test:** `sandcastle test_board_flags_blocked_cards` failed once in
  a full run on 2026-12-14 and passes alone. Cause found (the test expects
  name order, the dashboard orders lanes by activity) and ticketed with a
  second finding in `.scratch/dashboard-tests/`, published and not yet
  released. These two tickets are meant as the first real run of the new
  release path and task pipeline.
- **Subscribed projects:** `/to-sandcastle` is Payload. After the next
  `claude-config-push`, subscribers get the wrapper, which needs kastellan
  0.4.0 installed in the project. Distribution of kastellan (decisions 9 and
  11) is still open.
- **Pushing** is the user's step, from the host. `master` was level with
  `origin/master` at `8077df1`; everything after it is local.
- **Drift warning** from the session-start hook, unresolved: the
  `agent-skills` block in `.scratch/inbox/claude-config-refresh-claim.md` was
  edited inside its markers and has no shipped source.

## Doc review

Docs the switch rewrote by hand, worth a `/doc-review-gather` pass:

- `.claude/CLAUDE.md` ("Kastellan release pin", "Ticket publishing status",
  "Release commit")
- `docs/agents/issue-tracker.md`, `docs/agents/doc-maintenance.md`,
  `docs/agents/triage-labels.md`
- `docs/adr/0013-the-loop-runs-a-pinned-kastellan-release.md`
- `skills/to-sandcastle/SKILL.md`
- `kastellan/README.md` and `kastellan/RELEASE-NOTES.md` (written by the
  loop, tickets 03 to 08)
