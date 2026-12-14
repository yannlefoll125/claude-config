# Self handoff: dogfooding structure

Date: 2026-12-14 (end of the 2026-12-13 session, Windows machine)
Session: 0d65bb31-087b-40aa-a1b6-b80a2430ee5f

This is a `/self-handoff` document kept at a tracked path on purpose: the work
continues on another machine and `SELF_HANDOFF.md` is excluded from git. Pick
it up with `/self-handoff continue from .scratch/dogfooding/handoff.md`.
Delete it once it is stale.

## Before anything else on the other machine

Run `npm ci` after pulling. The pull removes the formerly tracked
`node_modules` files (see `.claude/CLAUDE.md`, "Kastellan release pin").

## Where things stand

Updated 2026-12-14 on the Linux machine (session
03830034-522a-429d-b9f4-b028757ffaba).

The design is settled and recorded; do not re-derive it:
[`decisions.md`](decisions.md) (decisions, order of work, progress, rules for
step 3) and
[`docs/adr/0013`](../../docs/adr/0013-the-loop-runs-a-pinned-kastellan-release.md).

Against the order of work in `decisions.md`, decision 10:

- **Step 1, pinned release: done** (`6ae66d5`).
- **Step 2, kastellan half through the loop: done 2026-12-14.** Tickets 01
  to 07 are `done`; the source is at 0.4.0, the pin still at 0.3.0.
- **Step 3, respec of the sandcastle half: specced and ticketed, nothing
  released.** [`../pipelines/sandcastle/spec.md`](../pipelines/sandcastle/spec.md)
  was rewritten on 2026-12-14 and checked against the kastellan code as it
  landed. Its nine tickets replace the old 01 to 04: 01 to 08 are loop
  tickets at `ready-for-human`; 09 is the switch, `Type: manual`, never
  released.

Verified on the Linux machine after `npm ci`, on `master` at `8077df1`: 237
tests pass, 0 fail. Not re-run after the loop merged tickets 02 to 07.

## What's next, in order

1. Commit the spec, the tickets, this file and `decisions.md` with
   `/commit`, if that is not done yet: the loop refuses a dirty tree.
2. Review the spec's "Further Notes" (every point inferred and not grilled)
   and the tickets.
3. Release with `/to-sandcastle pipelines/sandcastle`, then
   `npm run sandcastle`. The skill leaves ticket 09 alone and flags it; that
   is expected.
4. When 01 to 08 are `done`: work ticket 09, the switch, in an interactive
   session. Pin how-to: `.claude/CLAUDE.md`, "Kastellan release pin".

Not decided: whether to advance the pin before the switch so the loop runs
the kastellan half's code. Nothing in step 3 needs it; the switch advances
it anyway.

## Open questions

- Ticket 01 edited `.sandcastle/doc-maintenance.mts` (one line, for the
  rename). That file is read live by the loop. It ran one more cycle
  afterwards without trouble, but only a planner run; the documenter and
  reconciler legs have not run against the edited file.
- The source is now ahead of the pin (`board` renamed to `dashboard` in
  `kastellan/src/`). Intended, but nothing yet says when to advance.

## Dead ends, already tried

- A pinned git worktree at a tag, and running the loop from it: rejected in
  the grilling (reasons in ADR 0013).
- Pinning the tarball while `kastellan/` stays an npm workspace: npm ignores
  the pin silently.
- Running the loop in the Windows machine's Sandbox: impossible, the mount
  refuses symlinks (details in `.claude/CLAUDE.md`). Not relevant on the
  Linux machine.

## Loose ends

- **Pushing** is the user's step, from the host. `master` was level with
  `origin/master` at `8077df1`; everything after it is local.
- **Drift warning** from the session-start hook, unresolved: the
  `agent-skills` block in `.scratch/inbox/claude-config-refresh-claim.md` was
  edited inside its markers and has no shipped source.

## Suggested skills

- `self-handoff` (continue) to orient from this file.
- `to-sandcastle` for releasing tickets; `commit` for every commit.
- `mattpocock-skills:grilling` with `one-by-one` if step 3 raises decisions.
- `doc-review-gather` for the sweep below.

## Doc review

Files this session touched:

- `.claude/CLAUDE.md`
- `docs/adr/0013-the-loop-runs-a-pinned-kastellan-release.md`
- `.scratch/dogfooding/decisions.md`
- `.scratch/dogfooding/handoff.md`
- `.scratch/pipelines/kastellan/issues/02-one-ticket-reader.md` to
  `07-readme-vocabulary-version.md` (status lines; 07 also its version
  criterion)
- `.scratch/pipelines/sandcastle/spec.md` (rewritten 2026-12-14)
- `.gitignore`
- `package.json`, `package-lock.json`, `kastellan/package.json`
- `tests/kastellan.sh`, `tests/audit.sh`, `tests/audit-tab.sh`,
  `tests/sandcastle.sh`
- `tests/kastellan/tsconfig.json`, `tests/kastellan/cfg.mts`,
  `tests/kastellan/driver.mts`, `tests/kastellan/fake-sandcastle.mts`

Changed by the loop, not by the session (ticket 01): see
`git show --stat 1f23274 6ea922e`.
