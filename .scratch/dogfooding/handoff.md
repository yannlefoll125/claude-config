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
- **Step 3, respec of the sandcastle half: tickets 01 to 08 done through
  the loop 2026-12-14; the switch remains.**
  [`../pipelines/sandcastle/spec.md`](../pipelines/sandcastle/spec.md) was
  rewritten on 2026-12-14. Ticket 09, the switch, is `Type: manual`, at
  `ready-for-human`, never released.

Verified on the Linux machine on 2026-12-14 after the loop closed ticket 08
(`2c425a0`): 317 tests pass, 4 fail in the full run.

- Three failed because the temp repos of `tests/loop.mts` and
  `tests/documentation.mts` had no git identity for the commits the loop
  makes itself; this machine has no global identity. Fixed in both drivers
  (uncommitted until the next `/commit`); all 38 loop and documentation
  tests then pass.
- `sandcastle test_board_flags_blocked_cards` failed once in the full run
  and passes alone: a flake, not looked into.

The main checkout's `node_modules` was stale after the run (`yaml` missing):
the loop installs in its worktrees only. Run `npm ci` before the suite.

## What's next, in order

1. Commit the two test drivers with `/commit`.
2. Work ticket 09, the switch, in an interactive session: ask for it, the
   ticket is the checklist. Pin how-to: `.claude/CLAUDE.md`, "Kastellan
   release pin". The suite must be green first.

Freeze breach to settle in the switch: the loop added one line to
`docs/agents/issue-tracker.md` (`7785b88`, under ticket 01) saying the
backstop ticket is written at `ready-for-agent` with no `Type` line. That is
true of the package's doc maintenance, not of the loop this repo runs until
the switch (`.sandcastle/doc-maintenance.mts` still writes `ready-for-human`
and `Type: task`). The switch rewrites that section anyway.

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
