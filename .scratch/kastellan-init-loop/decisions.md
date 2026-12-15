# kastellan init: scaffold the loop setup — decisions

Grilling of 2026-12-15. Problem: since 0.4.0 the package ships the loop (`startLoop`, handlers,
prompts), but `kastellan init` still only wraps upstream `sandcastle init` and writes a drop-in
main. A new project has to write the thin entry and the pipeline table by hand.

1. **Shape**: a sixth template for `kastellan init`, named `kastellan/loop`. Not a separate
   command, not a replacement of `init`.
2. **Default**: `--template` becomes optional and defaults to `kastellan/loop`.
3. **Upstream templates**: `blank`, `simple-loop`, `sequential-reviewer`, `parallel-planner` and
   `parallel-planner-with-review` stay unchanged.
4. **Upstream scaffold**: `kastellan/loop` does not call upstream `sandcastle init`. Its files
   come from templates shipped in the package.
5. **Files written** into `.sandcastle/`, exactly six:
   - `main.mts`: the thin entry (`startLoop` with `taskHandler` and `documentationHandler`)
   - `pipelines.yaml`: `task` and `documentation`, same shape as this repo's
   - `CODING_STANDARDS.md`: a stub to fill in
   - `.env.example`: `CLAUDE_CODE_OAUTH_TOKEN=`
   - `.gitignore`: `.env`, `logs`, `worktrees`, `status.json`
   - `kastellan.json`: non-default settings only, as today

   No prompt files.
6. **Existing `.sandcastle/`**: refuse and write nothing, as the other templates do. Migrating an
   existing main is out of scope.
7. **Outside `.sandcastle/`**: nothing is written. Init prints the remaining steps: install
   `tsx`, copy `.env.example` to `.env`, run `npx tsx .sandcastle/main.mts`.
8. **Sandbox**: bwrap only. `--sandbox` with any other value is refused for this template,
   nothing written.
9. **Worktree block**: chosen from the project's lockfile. `package-lock.json` gives
   `npm install`, `pnpm-lock.yaml` gives `pnpm install`, `yarn.lock` gives `yarn install`,
   `bun.lock`/`bun.lockb` gives `bun install`, each with `copyToWorktree: ["node_modules"]`. A
   `package.json` with no lockfile gives `npm install`. No `package.json`: no worktree block.
10. **Models and flags**: this repo's models as fixed defaults (planner `claude-fable-5`;
    merger, reconciler and pipeline legs `claude-sonnet-5-5`; escalation `claude-opus-5-5`).
    `--agent`, `--model` and `--image-name` are refused for this template. `--dashboard-port`,
    `--recorder`, `--audit` and `--audit-commit` write `kastellan.json` as today.
11. **Tests**: the suite scaffolds `kastellan/loop` into a temporary project and checks that the
    generated `main.mts` typechecks against the package and the generated `pipelines.yaml`
    passes the loop's own table validation. This repo's own `.sandcastle/` files are not
    required to match the template.
12. **Docs**: a "Set up a project" section in `kastellan/README.md` (install the package and
    `tsx`, `kastellan init`, the six files, `.env`, run the entry), with the upstream templates
    described as the drop-in alternative. The template and the optional `--template` go under
    "Unreleased", "Added" in `kastellan/RELEASE-NOTES.md`. No breaking-change entry.
