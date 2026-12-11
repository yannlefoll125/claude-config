# Spec: one-by-one ends without a Checkpoint

Status: ready-for-human

Decisions record: `decisions.md` beside this spec (2026-12-11 grilling, walked with
`/one-by-one`).

## Problem Statement

Every walk the one-by-one skill runs ends with a Checkpoint: after the recap and after the
decisions are written to disk, the agent reads the session transcript to measure context
fill, then asks one more multiple-choice question — stay in the same context, hand off and
clear, reopen points, or just stop.

The user only ever answers "stay in the same context". The question is therefore a fixed
extra prompt at the end of every walk, preceded by a tool call whose only purpose is to
print a number the statusline already shows. The other three options are things the user
can simply say or invoke.

The opening idea was to put the Checkpoint behind an Intent key, off by default. That was
dropped during the grilling: the key would be one that only a skill reads, which
[ADR-0012](../../docs/adr/0012-migration-reads-residue-and-the-intent-holds-only-what-apply-converges.md)
says the Intent does not hold, and a switch nobody turns on is not worth an Intent key, a
Setup answer and prose that loads on every walk.

## Solution

The Checkpoint is removed from the one-by-one skill. A walk finishes in two steps instead
of three: the recap, then persisting the decisions. What happens after that is fixed
rather than asked:

- A walk the user started on its own ends with the agent naming the next step the
  decisions unblock — usually a command the user invokes — and giving the turn back. The
  agent never starts that step.
- A walk another skill is driving returns to that skill, which carries on with its own
  next step.
- If the user asks after the recap to reopen or add points, the walk resumes and ends
  through the same two steps again.

Nothing is measured and nothing about context size is printed. Handing off stays what it
already is: the user's own `/self-handoff`, made safe by the persisted decisions.

## User Stories

1. As a user finishing a walk, I want no final multiple-choice question, so that the walk
   ends when my last decision is recorded.
2. As a user finishing a walk, I want the recap of every point with its decision, so that
   I can check what was recorded.
3. As a user finishing a walk, I want the decisions written to disk as they are today, so
   that a later `/self-handoff` and `/clear` lose nothing.
4. As a user finishing a standalone walk, I want the agent to name the next step the
   decisions unblock, so that I know which command to invoke.
5. As a user finishing a standalone walk, I want the agent to end the turn rather than
   start the unblocked work, so that I stay the one who fires the next step.
6. As a user running a code-review fix pass, I want the walk to continue into the pass's
   remaining steps, so that findings I deferred are filed as tickets without my prompting
   again.
7. As a user running a doc-review fix pass, I want the walk to continue into the pass's
   remaining steps, so that the pass completes in one go.
8. As a user who spots a wrong decision in the recap, I want to say "reopen point 3" and
   get the usual one-point prompt with its progress marker, so that I can correct it
   inside the walk.
9. As a user who reopened points, I want a fresh recap and the decisions file updated when
   the walk ends again, so that the persisted record matches what I finally decided.
10. As a user who thinks of a new point after the recap, I want to add it to the walk, so
    that it is decided and recorded like the others.
11. As a user watching my context budget, I want to read it from the statusline, so that
    no tool call is spent measuring it for me.
12. As a user whose context is nearly full, I want to run `/self-handoff` and `/clear`
    myself after a walk, so that the choice of when to hand off stays mine.
13. As an author of a skill that drives a walk, I want one-by-one itself to say that
    control returns to the calling skill, so that my skill needs no extra line about it.
14. As an author maintaining the one-by-one skill, I want the Finish section short, so
    that fewer instructions load on every walk.
15. As a user of any Subscriber, I want the Intent, Setup and Apply untouched by this
    change, so that a Target needs nothing beyond the next Install or Push to get it.

## Implementation Decisions

- **One module changes: the one-by-one skill in the Payload**, in its Finish section only.
  The loop, the advancing rule and the Adapt rule are untouched. The Config Repo's own
  installed copy and the Manifest are synced in the same commit, per the Authoring rule.
- **The Checkpoint step is deleted whole**: the final question, its four fixed options,
  the rule that moves the recommendation at ~100k tokens, and the instructions for reading
  context fill from the session transcript.
- **Finish becomes two steps, Recap then Persist**, both worded as they are today.
- **Standalone ending** replaces the old "stay in the same context" branch as the only
  ending: name the next step the decisions unblock, end the turn, never start that step.
  This keeps the reason the Checkpoint was introduced — no auto-continuing into the work —
  without the question.
- **Caller-driven ending**: one sentence states that a walk another skill drives hands
  back to that skill's next step, and that only a standalone walk ends the turn. The two
  skills that drive walks today are not edited; their existing wording about the walk's
  Finish step stays true.
- **Reopening**: one sentence keeps the re-entry rule — a request after the recap to
  reopen or add points folds them into the working list per Adapt, presents the next one
  with the usual marker, and the walk ends through Finish again.
- **Nothing about handoff is added.** Persist already explains its link to
  `/self-handoff`; `/clear` is not mentioned.
- **No Intent key, no Setup answer, no Apply change, no Managed Block, no ADR.** The
  change is prose in one Artifact.
- **The skill's frontmatter is unchanged**: same name, description and argument hint.
- The removed text stays recoverable from the Config Repo's history; no copy is kept in
  the Payload.

## Testing Decisions

- A good test here checks what a session can observe, not the skill's wording: the skill
  loads, and a walk ends the way this spec says.
- **Automated seam — the existing skills lint.** The build's lint runs the CLI's strict
  plugin validation over the Payload's skills and over the Config Repo's installed copies.
  It must stay green for both after the edit. No new test is added: the suite has no
  behavioural seam for skill prose, and adding one for this change is not justified.
- **Manual check — one dogfood walk per ending**, run in the Config Repo after the
  installed copy is synced:
  - a standalone walk of two or three points ends with recap, decisions on disk, a named
    next step, and no further question or transcript read;
  - "reopen point N" after that recap brings back the one-point prompt and ends in a
    second recap with the file updated;
  - a walk driven by the code-review fix skill, with one finding deferred, goes on to
    file the deferred ticket without a prompt in between.
- The installed skill may serve a stale cached body once after the sync; the manual check
  is run against the text on disk, in a fresh session if the old Checkpoint still appears.
- Prior art: the lint tests for skills, and the earlier one-by-one changes, which were
  verified the same way.

## Out of Scope

- Any Intent key or other switch that brings the Checkpoint back per Target.
- A passive context-size line, or a nudge towards handoff past a threshold.
- Changes to the skills that drive walks, to `/self-handoff`, or to the statusline.
- Behavioural evals for skills: they target plugins only and bill the account.
- Changes to the loop itself — markers, "Explain", chat mode, Adapt.

## Further Notes

- Subscribers get the change with the next Install or Push; nothing in a Target has to be
  converged, so Apply's check reports no drift from it.
- History of the removed step, for anyone who wants it back: it was introduced to stop
  the agent auto-continuing after a walk, then gained the context-fill number because the
  question UI hides the statusline, then gained "reopen points". The first reason is kept
  by the standalone ending, the second disappears with the question, the third is kept as
  one sentence.
