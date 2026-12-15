# 01: The `kastellan/loop` template scaffolds the loop setup

**What to build:** A bare `kastellan init`, or `kastellan init --template
kastellan/loop`, in a project writes a `.sandcastle/` directory holding
everything the loop reads from the checkout: the thin entry, the pipeline
table, a coding standards stub, an env example, ignore rules and
`kastellan.json`. The files come from templates shipped in the package;
upstream `sandcastle init` is not run for this template. Init then prints
the steps that remain. The five upstream templates behave as before. See the
spec's "Implementation Decisions" (template name and default, no upstream
scaffold, files written, model defaults, existing directory, nothing outside
`.sandcastle/`, output, usage text, release notes) and user stories 1 to 11,
16, 19 to 28 and 31 (`../spec.md`).

In this ticket the entry always carries the npm worktree set-up (`npm
install` as the sandbox-ready hook, `node_modules` copied into the
worktree). Ticket 02 makes it follow the project.

**Blocked by:** None (can start immediately)

**Status:** done
**Labels:** Sandcastle

- [ ] `--template` is optional; with none given the template is
      `kastellan/loop`. Naming it explicitly gives the same result.
- [ ] Exactly six files are written, all in `.sandcastle/`: `main.mts`,
      `pipelines.yaml`, `CODING_STANDARDS.md`, `.env.example`, `.gitignore`,
      `kastellan.json`. No prompt files. Nothing is created or changed
      outside `.sandcastle/`.
- [ ] `main.mts` imports the bwrap sandbox provider and, from the package by
      name, `startLoop`, `taskHandler` and `documentationHandler`. It passes
      both handlers, the bwrap sandbox, the npm worktree set-up, planner
      model `claude-fable-5`, merger and reconciler model
      `claude-sonnet-5-5`, and a cycle cap of 100. It has no branching, loops
      or argument parsing.
- [ ] `pipelines.yaml` has a `task` pipeline (legs `implement`, `review`,
      `document`) and a `documentation` pipeline (legs `implement`,
      `review`), with leg model `claude-sonnet-5-5`, escalation model
      `claude-opus-5-5`, and iteration budgets 100 (`task` implement) and 20
      (`documentation` implement). Each model name appears once, defined by
      anchor and reused by alias.
- [ ] `CODING_STANDARDS.md` is a short stub saying the task review leg reads
      it. `.env.example` holds `CLAUDE_CODE_OAUTH_TOKEN=` with a comment that
      a blank value takes the token from the shell the loop starts in.
      `.gitignore` ignores `.env`, `logs`, `worktrees` and `status.json`.
- [ ] `kastellan.json` holds only non-default settings; `--dashboard-port`,
      `--recorder`, `--audit` and `--audit-commit` work as they do for the
      other templates.
- [ ] The template does not need `@ai-hero/sandcastle` to be resolvable at
      init time and does not apply the upstream version check.
- [ ] When `.sandcastle/` already exists, init refuses with the same message
      as the other templates and writes nothing.
- [ ] After the "Scaffolded ..." line, init prints the remaining steps:
      install `tsx`, copy `.env.example` to `.env`, run
      `npx tsx .sandcastle/main.mts`.
- [ ] The unknown-template error lists all six template names. The CLI usage
      line shows `--template` as optional.
- [ ] The five upstream templates still scaffold exactly as before; their
      existing tests pass unchanged.
- [ ] The generated `main.mts` passes the strict typecheck used for the
      generated planner-family main (copied beside the typecheck-only
      consumer fixtures, by-name import mapped to the source).
- [ ] The existing thin-entry driver, fed the generated `pipelines.yaml`,
      starts the real loop with the shipped handlers on an empty work list
      and exits cleanly with no agent run.
- [ ] A dry-run pack of the package lists the template files, checked in the
      test file that already checks the packed file set.
- [ ] The release notes gain an "Unreleased" section listing the
      `kastellan/loop` template and the optional `--template` under "Added".
      No breaking-change entry. The package version is not changed.
- [ ] This repo's own `.sandcastle/` entry and pipeline table are neither
      changed nor compared with the template.

## Comments

Completed by Sandcastle.
