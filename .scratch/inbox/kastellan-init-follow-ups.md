# Draft: follow-ups on `kastellan init` and the package set-up docs

Status: needs-triage
Date: 2026-12-15
Author: Claude (session: kastellan-init-loop, release 0.5.0)

Found while checking the `kastellan/loop` template after the loop built it
(`.scratch/kastellan-init-loop/`). None blocks using 0.5.0.

## Findings

1. **The README tells readers to install by name.** "Set up a project" says
   `npm install --save-dev @ylefoll/kastellan @ai-hero/sandcastle tsx`. The
   package is not published to a registry as far as this repo shows, so that
   command fails. What works today is installing the tarball by path:
   `npm install --save-dev <path>/releases/ylefoll-kastellan-<version>.tgz tsx`.
   Either the README names the tarball path, or the package gets published
   (`publishConfig.access` is already `public`). This is the open
   distribution question from `.scratch/dogfooding/decisions.md` (decisions 9
   and 11).
2. **The printed next steps always say `npm install --save-dev tsx`**, also in
   a project where init detected pnpm, yarn or bun for the worktree set-up.
   The spec only asked for "install `tsx`", so it is not a miss, but the two
   are inconsistent.
3. **A consuming project cannot copy this repo's `dashboard` script.** Here it
   runs the source (`tsx watch kastellan/src/cli.ts dashboard`). In a
   consumer the script is `kastellan dashboard [--port <n>]`. Seen in the
   user's `kastor` project on 2026-12-15. The README could show the consumer
   form in "Set up a project".
