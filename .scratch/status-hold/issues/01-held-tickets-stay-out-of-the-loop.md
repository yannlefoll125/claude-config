# 01: Held tickets are not released and not planned

**What to build:** A ticket whose status says a person must act first stays
out of the loop without the user watching the release report. With no
configuration, an open ticket at `ready-for-human`, `needs-triage` or
`needs-info` is held. `tracker release` skips a held ticket and says why,
whether the ticket is reached through its effort or named by its own path. A
bare `tracker release` leaves held tickets out of each effort's releasable
count. The work list leaves held tickets out too, so one that was labelled by
hand, or moved to a held status after its release, is not planned; moving it
back to `ready-for-agent` makes it plannable again with no second release.

The hold list is the default of a new `tracker.hold` setting, and
`kastellan config` prints it. Making that setting changeable is ticket 02.

Spec: `.scratch/status-hold/spec.md` (Implementation Decisions from "Vocabulary
stays data" to "Dashboard", "Release notes", "Documentation"; Testing
Decisions).

**Blocked by:** None (can start immediately)

**Status:** done
**Labels:** Sandcastle

- [ ] Releasing an effort leaves a ticket at each of `ready-for-human`,
      `needs-triage` and `needs-info` unlabelled, with its file untouched, and
      reports it as `skipped` with the note `held: <status>`.
- [ ] The same ticket named by its own path is skipped the same way.
- [ ] The status is matched without regard to letter case or bold markers. A
      ticket with no status line is not held.
- [ ] A held ticket that already carries the gate label is reported as
      `skipped` with the note `held: <status>, already released` and keeps its
      label.
- [ ] Closed tickets, tickets with no type and tickets of a type no pipeline
      handles are reported as today; the held check comes after them and
      before "already released".
- [ ] A ticket blocked by a held ticket is released, reported as blocked, and
      names the held ticket among its unreleased blockers.
- [ ] The count line counts held tickets under `skipped`, and `--json` keeps
      its shape.
- [ ] Bare `tracker release` does not count held tickets as releasable.
- [ ] `tracker unrelease` removes the label from a held ticket as from any
      other.
- [ ] `tracker list` omits a labelled held ticket, with the gate label set and
      with it empty (ungated), and omits a ticket blocked by a held ticket.
      Changing the held ticket's status to `ready-for-agent` makes it appear.
- [ ] `kastellan config` prints `tracker.hold` with the three default
      statuses.
- [ ] No code branches on a particular held status name: the three words
      appear only in the default value.
- [ ] The loop, the dashboard and the `/to-sandcastle` skill are not changed.
- [ ] These behaviours are tested through the kastellan command line, beside
      the existing release-gate and work-list tests. Fixture tickets that must
      stay releasable move from `ready-for-human` to `ready-for-agent`, and
      the tests asserting the whole printed config are updated.
- [ ] The package README describes the hold in the release rules and in the
      `tracker list` section.
- [ ] This repo's tracker conventions (`docs/agents/issue-tracker.md`) replace
      the statement that status plays no part in release with the hold rule,
      in the "released" paragraph and in the release step of the flow.
- [ ] The release notes record the change under "Unreleased" as a breaking
      change: tickets at a held status are skipped by release and left off the
      work list. The package version is not changed.

## Comments

Completed by Sandcastle.
