# Draft: a loop board on the Kastellan Dashboard

Status: needs-triage
Date: 2026-12-13
Author: Claude (session: Pipelines wayfinder, board treatment of released tickets)

Raised by the user (2026-12-13) while deciding how the board shows released
tickets. Ruled out of scope for the Pipelines map; recorded here so the idea
is not lost. Nothing below is decided except the two constraints.

## The idea

Think of it as Jira does: tickets have a state machine, and a board is one
view over them. The dashboard would hold two boards over the same tickets:

- the **tracker board** (exists): columns are the stock tracker's `Status:`
  values;
- a **loop board** (this draft): where each ticket sits in the AFK loop, as
  kastellan sees it. The main need is to see where an in-implementation
  ticket sits.

The Sandcastle tab is not a board and is a separate thing.

## Constraints already agreed

- **Derived states only.** The loop board stores nothing on tickets. The
  `Sandcastle` label is the one thing kastellan writes; every loop state is
  computed, so no second state machine competes with the tracker's. The
  states are transient anyway.
- Kastellan stands on top of the stock local-markdown tracker and needs no
  cooperation from any skill.

## A first sketch (Claude's, not agreed)

| Column | Derived from |
| --- | --- |
| Unreleased | open, no label |
| Waiting | labelled, but blocked or of a type no pipeline handles |
| Queued | in the `listReady` work list |
| Running | the recorder shows a live run tagged with the ticket |
| Done | closed in the tracker |

Open questions: what the recorder exposes per ticket while a run is live
(implementer, reviewer, merger legs), whether failed or escalated runs get
their own column, and how the dashboard switches between boards.

## Pointers

- Decision that spun this off: `.scratch/pipelines/issues/05-board-released-tickets.md`
- Label gate and `listReady`: `.scratch/pipelines/issues/03-planner-prefiltering.md`
