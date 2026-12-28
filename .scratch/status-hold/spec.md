# Spec: Hold tickets by status at the release gate and on the work list

Status: ready-for-agent

Written 2026-12-28 from a session that traced why `/to-sandcastle` released
`ready-for-human` tickets. It reverses rule 2 of the release command rules
(`.scratch/pipelines/issues/08-release-command-rules.md`), which made release
ignore `Status:` and rejected a configurable status hold list.

Terms used here:

- **Release**, **released**, **gate label**, **work list**, **effective type**:
  as defined in the kastellan README and `docs/agents/issue-tracker.md`.
- **Hold list**: the configured set of `Status:` values that keep an open
  ticket out of the loop.
- **Held**: an open ticket whose `Status:` is on the hold list.

## Problem Statement

I mark a ticket `ready-for-human` when a person must implement it or decide
something first. When I then release its effort with `/to-sandcastle`, that
ticket is labelled with the others and the loop plans it. The same happens to
tickets at `needs-triage` and `needs-info`. The release report prints each
ticket's status, so the only thing between a human-only ticket and an agent is
me reading that column on every release. The skill cannot protect me: it is a
thin wrapper that must not narrow its targets. The work list does not protect
me either: once a ticket carries the label, its status plays no part.

## Solution

Kastellan gets a hold list, set in its config and on by default with
`ready-for-human`, `needs-triage` and `needs-info`. A held ticket is never
labelled by `tracker release`, whether it is reached through its effort or
named by its own path, and the report says why. A held ticket is also kept off
the work list, so one labelled by hand, or moved to a held status after its
release, is not planned. To let the loop work a held ticket I change its
status. A project with another status vocabulary sets its own list, and an
empty list brings back today's behaviour.

## User Stories

1. As a user releasing an effort, I want tickets at `ready-for-human` left
   unlabelled, so that work meant for a person is not handed to an agent.
2. As a user releasing an effort, I want tickets at `needs-triage` and
   `needs-info` left unlabelled, so that underspecified work is not attempted.
3. As a user, I want the hold to be on without any configuration, so that a
   new project is protected from the first release.
4. As a user reading the release report, I want each held ticket shown as
   `skipped` with a note naming its status, so that I know why it was not
   released.
5. As a user reading the count line, I want held tickets counted under
   `skipped`, so that the totals still add up to the tickets examined.
6. As a user naming a held ticket by its own path, I want it skipped just the
   same, so that a label always means "plannable".
7. As a user who wants a held ticket worked by the loop, I want changing its
   status to `ready-for-agent` and releasing again to be enough, so that the
   override is one visible edit in the ticket.
8. As a user running a bare `tracker release`, I want held tickets left out of
   each effort's releasable count, so that the count matches what a release
   would label.
9. As a user who labelled a held ticket by hand, I want the loop not to plan
   it, so that the hold does not depend on the label having been added by the
   command.
10. As a user who moves a released ticket to `needs-info` after finding a gap,
    I want the loop to stop planning it, so that I can pull a ticket back
    without removing its label.
11. As a user who moves that ticket back to `ready-for-agent`, I want it
    plannable again without a second release, so that the label keeps meaning
    my release decision.
12. As a user releasing a ticket that is held and already labelled, I want the
    report to say both, so that I see the label is there and inactive.
13. As a user, I want `tracker release` never to remove a label from a held
    ticket, so that release only ever adds.
14. As a user, I want `tracker unrelease` to work on held tickets as on any
    other, so that I can still take a label off.
15. As a user releasing a ticket blocked by a held ticket, I want it labelled
    and reported as blocked with the held ticket named among its unreleased
    blockers, so that I see what the agent is waiting for.
16. As a user, I want a held blocker to keep blocking until it is closed, so
    that an agent ticket does not start before the human step is done.
17. As a user running `tracker list`, I want held tickets absent from the
    output, so that the printed work list is exactly what the loop may plan.
18. As a user of an ungated tracker (empty gate label), I want held tickets
    kept off the work list too, so that the hold works without the label gate.
19. As the loop's planner, I want held tickets listed with the other open
    tickets that are not on the work list, so that I still see them as context.
20. As an adopter with other status names, I want to set the hold list in the
    config file, so that the hold matches my vocabulary.
21. As an adopter, I want to set the hold list through an environment variable,
    so that I can change it for one run or one machine.
22. As an adopter who wants status to play no part, I want an empty list to
    switch the hold off, so that I can keep the previous behaviour.
23. As an adopter, I want a malformed hold list refused with a message naming
    the key, so that a typo does not silently disable the hold.
24. As a user, I want hold statuses matched without regard to letter case or
    bold markers, so that `**Status:** Ready-For-Human` is held like the plain
    form.
25. As a user, I want a ticket with no `Status:` line treated as not held, so
    that the hold only acts on what a ticket states.
26. As a user, I want closed tickets reported as `closed` and tickets of an
    unhandled type reported with their type note as today, so that the hold
    adds one reason and changes no other.
27. As a user running `kastellan config`, I want the hold list printed with the
    other tracker settings, so that I can check what is in force.
28. As a user of `/to-sandcastle`, I want the skill to relay held tickets as it
    relays any `skipped` line, so that nothing in the skill changes.
29. As a user upgrading kastellan, I want the release notes to say that
    released tickets at a held status stop being planned and how to switch the
    hold off, so that the change does not surprise me.
30. As a reader of the kastellan README, I want the release rules, the work
    list definition and the configuration table to describe the hold, so that
    the documentation matches the commands.
31. As a reader of this repo's tracker conventions, I want the sentence saying
    status plays no part in release replaced by the hold rule, so that agents
    here publish and release correctly.

## Implementation Decisions

- **Config key**: `tracker.hold`, a list of status strings. Default:
  `ready-for-human`, `needs-triage`, `needs-info`. In the config file it is a
  JSON array of strings. An empty array means no hold.
- **Environment variable**: `KASTELLAN_TRACKER_HOLD`, a comma-separated list,
  entries trimmed, empty entries dropped. As for the other settings, an empty
  variable means "not set", so the hold is switched off in the config file.
- **Validation**: a `tracker.hold` value in the config file that is not an
  array of strings is refused with a message naming the key, like the existing
  type mismatches. The config loader today handles only scalars and nested
  objects, in the file merge and in the environment overlay; it must learn this
  one list.
- **Vocabulary stays data**: the triage words appear only in the default
  value. No code branches on a particular status name other than the existing
  closed statuses.
- **Held test**: one function next to the existing closed test: an open ticket
  is held when its status, compared case-insensitively after the existing
  bold stripping, is in the hold list. A ticket with no status is not held.
  Release, the bare count and the work list all call it.
- **Release order of checks**: closed, no type, type not handled by a
  pipeline, held, already released, released. Only the held check is new.
- **Release outcome for a held ticket**: outcome `skipped`, note
  `held: <status>`. When the ticket already carries the gate label the note is
  `held: <status>, already released`. Nothing is written to the ticket. No new
  outcome word, so the report format, `--json` shape and count line are
  unchanged and `/to-sandcastle` needs no edit.
- **Explicit path**: no override. A held ticket named by path is skipped like
  one reached through its effort (decided by the user, 2026-12-28).
- **Bare release**: a held ticket is not releasable and is left out of the
  per-effort count.
- **Unrelease**: unchanged; it ignores the hold.
- **Blocked note**: unchanged. A held blocker without the label already shows
  under "unreleased blockers".
- **Work list**: open, not held, released (or any when ungated), unblocked, of
  a wanted type. The hold applies in gated and ungated mode. A held ticket is
  open, so it still blocks the tickets that name it.
- **Loop**: no change. It receives the hold through the work list; held
  tickets fall into the planner's context list with the other open tickets.
- **Dashboard**: no change.
- **Release notes**: an entry under "Unreleased", written as a breaking
  change: before, any open status was releasable and plannable; now tickets
  at a held status are skipped by release and left off the work list; to keep
  the old behaviour set `tracker.hold` to an empty array.
- **Documentation**: the kastellan README (release rules, `tracker list`,
  configuration table) and this repo's tracker conventions (the "released"
  paragraph and the release step of the flow) are updated in the same work.
- **Version and pin**: the package version is not changed. This repo's loop
  gets the hold only when the pin advances to a release that contains it.

## Testing Decisions

- A good test here runs the kastellan command line against a tracker fixture
  on disk and asserts on what is printed and on the ticket files afterwards.
  It does not call the held test or the config loader's internals directly.
- One seam, confirmed by the user: the command line, in the existing kastellan
  CLI test file, beside the release-gate and work-list tests. No loop test.
- Prior art in that file: the release fixture and its tests (outcomes, notes,
  label insertion, bare listing, idempotent second run), the work-list fixture
  and its tests (gated, ungated, `--types`, blocked), and the config tests that
  assert the whole printed config for defaults, file and environment.
- Existing expectations that change: the release fixture has tickets at
  `ready-for-human` that are released today, and the config tests assert the
  exact printed config. Move the fixture tickets that must stay releasable to
  `ready-for-agent` and add held ones on purpose.
- Cases to cover through `tracker release`: a held ticket in an effort is
  skipped with the status in its note and its file is untouched; the same by
  explicit path; each of the three default statuses; case and bold variants; a
  held ticket that already carries the label gets the "already released" note
  and keeps the label; a ticket blocked by a held one is released and names it
  as an unreleased blocker; the count line; `--json`.
- Through bare `tracker release`: held tickets are not counted.
- Through `tracker list`: a labelled held ticket is absent, gated and ungated;
  a ticket blocked by a held ticket is absent; changing the held status to
  `ready-for-agent` makes the labelled ticket appear.
- Through `tracker unrelease`: the label comes off a held ticket.
- Through config: the default list is printed; a file array replaces it; an
  empty array releases a `ready-for-human` ticket and lists it; the
  environment variable replaces the list; a non-array or non-string value is
  refused with the key named.
- Run only the kastellan CLI tests while working; the full suite runs at the
  release gate.

## Out of Scope

- Any change to `/to-sandcastle`, `/to-tickets` or the statuses they write.
- A flag or path form that releases a held ticket.
- A loop or dashboard message about held tickets.
- A per-effort or per-ticket hold, or holding by anything other than status.
- Removing the gate label from tickets that become held.
- Changing which statuses count as closed.
- Cutting the kastellan release and advancing this repo's pin.

## Further Notes

- The resolved wayfinder ticket that set the old rule stays as written; this
  spec is the record of the reversal.
- No ticket in this repo is at `ready-for-human` today, so the default hold
  changes nothing in the current tracker.
- With the hold, `Status: ready-for-human` becomes a second way to keep a
  ticket out of the loop, beside a `Type:` no pipeline handles. The type stays
  the permanent form; the status is the one that can be lifted.
