# 01: Remove the Checkpoint from the one-by-one skill

**What to build:** A walk run through the one-by-one skill finishes in two steps
— Recap, then Persist — and asks no final question. The Checkpoint step is
deleted whole: the final multiple-choice question, its four fixed options, the
rule that moves the recommendation at ~100k tokens, and the instructions for
measuring context fill from the session transcript. In its place the Finish
section states, briefly:

- a standalone walk ends by naming the next step the decisions unblock (usually
  a command the user invokes) and ending the turn — the agent never starts that
  step;
- a walk another skill drives hands back to that skill's next step; only a
  standalone walk ends the turn;
- a request after the recap to reopen or add points folds them into the working
  list per Adapt, presents the next one with the usual marker, and the walk ends
  through Finish again.

Recap and Persist keep their current wording. Nothing about handoff or `/clear`
is added. The loop, the advancing rule, the Adapt rule and the frontmatter are
untouched, and so are the skills that drive walks. No Intent key, no Setup or
Apply change. See the spec (`../spec.md`) and the decisions record
(`../decisions.md`).

Authoring convention: change the Payload source at the repo root and sync the
installed copy in the same commit (two-copy rule in CLAUDE.md).

**Blocked by:** None (can start immediately)

**Type:** task

**Status:** done

- [ ] The skill's Finish section has two steps, Recap and Persist, worded as before
- [ ] No Checkpoint remains: no final question, no fixed options, no ~100k rule, no transcript or context-fill instructions
- [ ] Finish states the standalone ending: name the next step, end the turn, never start that step
- [ ] Finish states that a walk another skill drives returns to that skill's next step
- [ ] Finish states the re-entry rule for reopening or adding points after the recap
- [ ] Nothing outside the Finish section changed; the frontmatter is identical
- [ ] No other Artifact, script, test or doc changed, apart from the installed copy and the Manifest
- [ ] The skills lint passes for the Payload and for the installed copies; the full suite passes
- [ ] Source and installed copy land in one commit

## Comments

Completed by Sandcastle.
