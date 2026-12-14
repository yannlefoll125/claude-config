# Draft: a pipeline for bug tickets?

Status: needs-triage
Date: 2026-12-14
Author: Claude (session: dogfooding switch), noting an idea of the user's

## Idea

The user's question, as asked: "a pipeline for bug tickets?" A third
pipeline beside `task` and `documentation`, chosen by `Type: bug`.

## The user's reasoning (2026-12-14)

The `diagnosing-bugs` skill of the mattpocock-skills plugin describes a
workflow that is quite different from working a task, and a bug pipeline
should take its inspiration there.

The skill's phases, as read on 2026-12-14 (plugin version 1.3.1):

1. **Build a feedback loop.** One command that goes red on this bug:
   deterministic, fast, runnable unattended. The skill calls this the whole
   skill; no hypothesis before the command exists.
2. **Reproduce and minimise.** Watch it go red on the symptom the reporter
   described, then cut the scenario down until every remaining part is
   needed.
3. **Hypothesise.** Three to five ranked, falsifiable hypotheses before
   testing any.
4. **Instrument.** One probe per prediction, one variable at a time, debug
   output tagged so it can be removed.
5. **Fix and regression test.** The test first, at a seam that exercises the
   real bug pattern; "no correct seam exists" is itself a finding.
6. **Clean up.** The original repro no longer reproduces, instrumentation
   removed, the confirmed hypothesis stated in the commit message.

What this means for a pipeline (my reading, not the user's words):

- The route really is different from `task`, which answers the first open
  question below: phases 1 to 4 produce evidence and a cause, not a change,
  and only phase 5 looks like an implement leg.
- The skill has two places where it turns to a person: when no feedback
  loop can be built (it stops and asks for access, an artifact, or
  permission to instrument), and the ranked hypotheses (shown to the user,
  without waiting if the user is away). In the loop the first becomes an
  outcome: the ticket stays open with what was tried and what is needed,
  for a person to pick up.
- The phase gates are checkable from outside, which suits a handler: phase
  1 is done when a named command has been run and went red; phase 5 when
  the same command goes green.

## The user's shape (2026-12-14)

"A bug pipeline produces bug fix tasks." The pipeline diagnoses; it does not
fix. Its output is one or more `task` tickets, and the fix goes through the
`task` pipeline like any other work.

What follows from that (my reading):

- The bug pipeline covers the skill's phases 1 to 4. Phases 5 and 6 are the
  produced task's acceptance criteria: the named command goes green, a
  regression test exists at the right seam or its absence is recorded, the
  instrumentation is gone.
- This settles the legs question below: no fix leg in this pipeline.
- The produced ticket carries what `task` needs and a bare bug report
  lacks: the cause, the command that goes red, the minimised scenario.
- Prior art: the Documenter and the Reconciler already file tickets from
  inside the loop (doc-upkeep), unreleased, for the user to release.
- "Cannot reproduce" and "cannot build a feedback loop" produce no task.
  The bug ticket stays open or is handed to a person, with what was tried.

New questions this raises:

- Is the produced task released automatically, or does it wait for the
  user's `/to-sandcastle` like every other ticket? Waiting keeps the gate
  the user's; releasing makes bug to fix one unattended run.
- Where does the red command live between the two pipelines? A failing test
  merged to the main branch turns the suite red. Options: describe it in
  the ticket only, commit it marked as expected to fail, or keep it on a
  branch the fix task starts from.
- What closes the bug ticket: producing the task, or the task being done?
- A diagnosis branch may hold nothing worth merging. The loop today treats
  "no commit" as a failed leg; this pipeline's success is a ticket file,
  which is a commit, so that may already fit.

## The user's later thought, and deferral (2026-12-14)

Probably the bug is an effort, a spec-level item, not a single ticket. It
then produces tickets of various types: `bug` tickets for the diagnosis, for
example, and perhaps `task` tickets to hand the fix over.

The user's decision: this is a whole new feature, to be explored when they
pick it up. Nothing here is settled; do not build on the sections above as
if they were decisions.

Everything in the sections below is my earlier framing of the question, not
something the user said.

## Why it could deserve its own route

A bug ticket starts from a symptom, not from a specification. Worked through
`task`, the implement leg is told to build what the ticket describes; for a
bug the first job is different:

- reproduce the symptom, ideally as a failing test, before changing anything;
- find the cause, and say so in the ticket;
- fix it, with that test now passing;
- allow the outcome "cannot reproduce" or "not a bug", which is a finding and
  not a failed attempt. `task` has no such outcome: a leg that commits
  nothing escalates to the stronger model.

Two cases from 2026-12-14 for comparison:

- The flaky dashboard test went through `task` without trouble, but only
  because the cause had been found by hand first and written into the
  ticket.
- The reviewer set-up failure (`reviewer-setup-failures.md`) needed real
  diagnosis from terminal output. A ticket saying only "the reviewer
  sometimes fails" would not have been workable by `task`.

## What exists to build on

- The loop takes any handler the entry registers; the pipeline table gives
  each its models, budgets and prompt overrides.
- A handler's name is the pipeline name and the ticket type; there is no
  alias. So "the `task` handler with other prompts under the name `bug`" is
  not possible today without a second handler.
- The documentation pipeline already has a "finding, no change needed"
  outcome: when the docs already satisfy the ticket, the leg records that in
  the ticket and commits it.
- The `diagnosing-bugs` skill describes a diagnosis loop for interactive
  sessions.
- The pipelines effort's principle "routes, not variations": a new pipeline
  is justified by a different route, not by different wording.

## Open questions for triage

- Is the route really different, or is this `task` with a better ticket?
  The user's answer is that it is different (see above). What remains open
  is the boundary: a bug whose cause is already known and written into the
  ticket could still go through `task`.
- How do the six phases map to legs: one long leg, or a diagnose leg
  (phases 1 to 4, ending in a recorded cause and a red command) followed by
  a fix leg (phases 5 and 6)?
- Where do bug tickets come from: the user by hand, triage of inbox notes
  like this one, or the loop filing one when a run fails?
- Does diagnosis belong in the loop at all? It often needs evidence that is
  not in the repo (terminal output, timing, a run on the real machine).
- What closes a "cannot reproduce" ticket, and at which status?
- Would the reproduce step need its own leg and model, or is it the first
  part of the implement leg?
