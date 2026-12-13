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

The design is settled and recorded; do not re-derive it:
[`decisions.md`](decisions.md) (decisions, order of work, progress, rules for
step 3) and
[`docs/adr/0013`](../../docs/adr/0013-the-loop-runs-a-pinned-kastellan-release.md).

Against the order of work in `decisions.md`, decision 10:

- **Step 1, pinned release: done** (`6ae66d5`).
- **Step 2, kastellan half through the loop: 1 of 7.** Ticket 01 is `done`
  (`1f23274`, `6ea922e`, `3ea19d8`). Tickets 02 to 07 are at
  `ready-for-human`: the user released them, then pulled them back
  (`2e99736`). Why was not stated; do not assume they should be re-released.
- **Step 3, respec of the sandcastle half: not started.**

Verified at the end of the session, on `master` at `603e42d`: 237 tests pass,
0 fail; pin and `kastellan/package.json` are both at 0.3.0; no `sandcastle/*`
branch or worktree is left.

## What's next (the user picks)

- Release some or all of tickets 02 to 07: `/to-sandcastle` with the paths or
  `pipelines/kastellan`, then `npm run sandcastle`.
- Start step 3: `/to-spec` for the revised sandcastle half, then
  `/to-tickets`. Never ad hoc. The existing sandcastle tickets 01 to 04 must
  not be released as written.
- Advance the pin, by hand, if the loop should run ticket 01's renamed code
  (how-to in `.claude/CLAUDE.md`). Not needed for the remaining tickets.

## Open questions

- Why tickets 02 to 07 were held back, and whether they go out one at a time.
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

- **Not pushed:** about 30 commits on `master` when this was written. The
  user pushes from the host.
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
- `.gitignore`
- `package.json`, `package-lock.json`, `kastellan/package.json`
- `tests/kastellan.sh`, `tests/audit.sh`, `tests/audit-tab.sh`,
  `tests/sandcastle.sh`
- `tests/kastellan/tsconfig.json`, `tests/kastellan/cfg.mts`,
  `tests/kastellan/driver.mts`, `tests/kastellan/fake-sandcastle.mts`

Changed by the loop, not by the session (ticket 01): see
`git show --stat 1f23274 6ea922e`.
