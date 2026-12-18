# Kastor: decisions that concern kastellan

Kastor is another project of the user's that runs the kastellan loop. This file records choices made there that kastellan has to support.

## Repo layout: npm workspace (2026-12-17)

**Choice.** Kastor's repo is an npm workspace.

- The root package stays private and holds the pipeline tooling: kastellan, Sandcastle, `.sandcastle/` and `.scratch/`.
- Each Kastor module is a directory under `packages/`, starting with `packages/picker` for the engine.
- A later module in another language is a sibling directory outside the npm workspace.
- No shared package until a second module needs one.

**Why.** Room for later modules, each with its own dependencies and version, without restructuring. The cost is two `package.json` files and workspace-aware commands.

**Rejected.**

- One package at the root: simplest today, but the second module forces a move and the engine's dependencies mix with the tooling's.
- A pnpm workspace: pnpm's symlinked store has never been run through Sandcastle's worktree copy of `node_modules`, and it means changing the package manager the pipeline's sandboxes use.

## What the loop needs for this layout

From reading the kastellan source and Sandcastle 0.19 on 2026-12-17. No workspace layout is tested in this repo, so treat these as expectations, not verified facts.

What fits as is:

- Everything resolves from the repo root (`.sandcastle/`, the tracker, the kastellan install): one loop per repo, not per package.
- Sandcastle copies root `node_modules` into each worktree with `cp -R --reflink=auto`, which keeps workspace symlinks relative and valid. The `npm install` hook then fills in per-package `node_modules`.
- Run elsewhere picks `npm ci` from the root lockfile.

What to set up in Kastor:

- Name the test and typecheck commands in Kastor's `CLAUDE.md`, for example `npm test -w packages/picker`. The leg prompts name no command, and `.sandcastle/CODING_STANDARDS.md` is read only by the reviewer.
- Tell agents to run `npx kastellan tracker …` from the repo root. Config and tracker resolve from the current directory (`kastellan/src/config.mts`, `kastellan/src/tracker.ts`), so the command fails from inside `packages/picker`.

What to expect once there is a second module:

- If it imports the first through built output, add a build step to `onSandboxReady` in `.sandcastle/main.mts`: a fresh worktree has no build.
- Parallel tickets that add dependencies in different packages all edit the root `package-lock.json`, so expect merge conflicts there.
- The loop never runs the full suite, so a change in one package that breaks another is caught only by a manual or CI run.
- Only root `node_modules` is copied to worktrees. Packages with their own nested `node_modules` reinstall on every ticket.

## Observed in Kastor's loop

- 2026-12-17: the loop worked a ticket at `Status: ready-for-human` that carried the `Sandcastle` label. This is the documented rule, not a fault: the label alone releases a ticket, and `kastellan tracker release <effort>` labels every open ticket of a pipeline's type whatever its status (`docs/agents/issue-tracker.md`). The way to keep a ticket out is a `Type:` line no pipeline handles, such as `Type: manual`. Open idea, not decided: have `tracker release` report `ready-for-human` tickets as skipped, and keep them off the work list.
- 2026-12-17: Kastor upgraded to kastellan 0.11.0 from the npm registry.
