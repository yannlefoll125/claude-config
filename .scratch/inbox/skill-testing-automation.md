# Draft: a strategy for testing skills automatically

Status: needs-triage
Date: 2026-12-11
Author: Claude (session: one-by-one-checkpoint grilling and dogfood)

Raised by the user (2026-12-11): we need to come up with a skill testing
automation strategy. Nothing is decided; this note only records the gap and
what is already known.

## The gap

A skill is prose, and the only automated check the suite has for it is the
lint: the CLI's strict plugin validation over the Payload's skills and the
installed copies. It proves a skill loads. It says nothing about whether a
session following the skill behaves as specified.

Behaviour is checked by dogfood tickets instead: a human runs the skill in the
Config Repo and ticks boxes. Seen on 2026-12-11 with `one-by-one-checkpoint`
ticket 02, and earlier with the `review-fix` dogfood:

- It needs the user present and answering prompts, so it cannot run AFK and is
  never released to Sandcastle.
- It is tiring and easy to lose the thread of: the user had to answer prompts
  whose content did not matter, only to exercise the skill's mechanics.
- Paths that need a particular situation go untested. Both dogfood tickets
  closed with the "deferred finding files a ticket" box waived.
- It runs once. A later edit to the skill, or to a skill it calls, is not
  re-checked.
- A session may serve a stale cached skill body once after a sync, so a manual
  run can test the old text without anyone noticing.

## Known facts (CLAUDE.md, verified 2026-12-03, CLI 2.1.335)

- Behavioural evals exist (`claude plugin eval`, v2.1.269+) but target plugins
  only: the Payload would need a plugin manifest to be evaluable.
- Eval runs bill the account.
- `/skill-doctor` is a usage and context-cost report, not a linter.

## Questions a strategy would have to answer

- Which behaviours are worth an automated check, and which stay with a human?
- Interactive skills (walks, grillings) need scripted user answers: can an eval
  supply them, or does that need another harness?
- Is a plugin manifest in the Payload acceptable just to make it evaluable, and
  how does that sit with the Config Plugin being a prospective vector only?
- Cost: when do evals run — per commit, per release to Subscribers, on demand?
- Where do eval suites live, and do they ship in the Payload or stay in the
  Config Repo?
