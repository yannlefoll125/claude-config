# Spec: `kastellan init` scaffolds the loop setup

Status: ready-for-agent

Written 2026-12-15 from the grilling recorded in
`.scratch/kastellan-init-loop/decisions.md`. The decisions there are binding;
this spec restates them in buildable form. Background: `docs/adr/0013` (the
loop runs a pinned kastellan release) and the "The loop" and "The thin entry"
sections of the kastellan README.

## Problem Statement

Since 0.4.0 the kastellan package ships the whole loop: the cycle, the `task`
and `documentation` handlers, doc maintenance and every prompt. A project
needs only a thin entry and a pipeline table to run it.

`kastellan init` does not produce that. It still wraps upstream
`sandcastle init`, keeps the upstream template's hand-written orchestration
and swaps its imports for the drop-in module. A project set up that way gets
Sandcastle's own loop with kastellan instrumentation, and none of the
pipelines, handlers or shipped prompts.

So setting up the loop in another project is hand work: write the thin entry,
write the pipeline table, add the coding standards file the review prompt
reads, add the env file and the ignore rules. The README has no set-up
section either; it mentions `init` in one line.

## Solution

`kastellan init` gains a sixth template, `kastellan/loop`, and it becomes the
default. A bare `kastellan init` in a project writes a `.sandcastle/`
directory holding everything the loop reads from the checkout, then prints
the few steps that remain. The entry it writes is the same shape as this
repo's own: `startLoop` with the two shipped handlers, the bwrap sandbox, a
worktree set-up that fits the project's package manager, and fixed model
defaults.

The five upstream templates keep working exactly as before, for projects that
want Sandcastle's own loop with the drop-in instrumentation.

The README gains a "Set up a project" section that walks the whole flow.

## User Stories

1. As a developer adopting kastellan, I want a bare `kastellan init` to scaffold the loop setup, so that I do not have to write the thin entry by hand.
2. As a developer, I want `kastellan init --template kastellan/loop` to do the same thing explicitly, so that scripts can name the template.
3. As a developer, I want the scaffolded entry to call `startLoop` with `taskHandler` and `documentationHandler`, so that my project runs the same loop this repo dogfoods.
4. As a developer, I want the scaffolded entry to contain no logic of its own, so that upgrades of the package change behaviour without edits to my entry.
5. As a developer, I want a scaffolded pipeline table with `task` and `documentation` pipelines, so that the loop starts without me learning the table format first.
6. As a developer, I want each model name in the scaffolded table defined once and reused, so that changing a model is a one-line edit.
7. As a developer, I want a stub coding standards file, so that the task review prompt's reference to it resolves and I know where to put my standards.
8. As a developer, I want an env example file naming `CLAUDE_CODE_OAUTH_TOKEN`, so that I know what the sandbox needs and that a blank value takes the token from my shell.
9. As a developer, I want ignore rules for the env file, logs, worktrees and the status file, so that secrets and run-time files are never committed.
10. As a developer, I want `kastellan.json` written with only my non-default settings, so that the file stays small and defaults keep following the package.
11. As a developer, I want `--dashboard-port`, `--recorder`, `--audit` and `--audit-commit` to work with the new template as they do with the others, so that I can set them at scaffold time.
12. As a developer on npm, I want the worktree set-up to run `npm install`, so that each ticket's worktree has its dependencies.
13. As a developer on pnpm, yarn or bun, I want the worktree set-up to run my package manager's install command, so that the entry works first time.
14. As a developer with a `package.json` but no lockfile, I want `npm install` as the fallback, so that the entry still works.
15. As a developer of a project with no `package.json`, I want no worktree set-up block in the entry, so that the loop does not run an install command that fails.
16. As a developer, I want init to refuse when `.sandcastle/` already exists and to write nothing, so that my existing set-up is never overwritten or half-merged.
17. As a developer, I want `--sandbox` with a value other than `bwrap` refused for the new template, so that I am not left with an entry pointing at a sandbox nothing prepared.
18. As a developer, I want `--agent`, `--model` and `--image-name` refused for the new template, so that a flag I pass is never silently ignored.
19. As a developer, I want every refusal to name the problem and write nothing, so that a failed init leaves my project untouched.
20. As a developer, I want init to print the remaining steps (install `tsx`, copy the env example, run the entry), so that I know how to get from the scaffold to a running loop.
21. As a developer, I want init to write nothing outside `.sandcastle/`, so that my `package.json` and the rest of my project are not changed behind my back.
22. As a developer using an upstream template, I want `--template blank` and the other four to behave exactly as before, so that the drop-in path is unaffected.
23. As a developer who mistypes a template name, I want the error to list all six known templates, so that I can see the new one exists.
24. As a developer, I want the scaffolded entry to typecheck against the package, so that a fresh project starts from code that compiles.
25. As a developer, I want the scaffolded table to be accepted by the loop, so that the first run is not stopped by a table mismatch.
26. As a kastellan maintainer, I want the suite to fail when the template drifts from the `startLoop` options or the table format, so that a release never ships a broken scaffold.
27. As a kastellan maintainer, I want this repo's own entry and table free to differ from the template, so that local tuning does not fail the suite.
28. As a kastellan maintainer, I want the template files inside what the package packs, so that an installed release can scaffold and not only the source tree.
29. As a reader of the README, I want a "Set up a project" section covering install, init, the six files, the env file and the first run, so that I can adopt kastellan without reading this repo's history.
30. As a reader of the README, I want the upstream templates described as the drop-in alternative, so that I can tell the two set-ups apart.
31. As a consumer upgrading the package, I want the new template listed under "Added" in the release notes, so that I learn about it without it being presented as a breaking change.

## Implementation Decisions

- **Template name and default.** The init command accepts a sixth template,
  `kastellan/loop`. The `--template` flag becomes optional; when absent the
  template is `kastellan/loop`. The unknown-template error lists six names.
- **Upstream templates unchanged.** `blank`, `simple-loop`,
  `sequential-reviewer`, `parallel-planner` and
  `parallel-planner-with-review` keep their current behaviour, including the
  upstream version check and the drop-in import swap.
- **No upstream scaffold for the new template.** `kastellan/loop` does not
  run upstream `sandcastle init`, does not check the upstream version and
  does not need `@ai-hero/sandcastle` to be resolvable at init time. Its
  files come from templates shipped in the package, inside the set of files
  the package packs.
- **Files written.** Exactly six, all in `.sandcastle/`:
  - `main.mts`: the thin entry. It imports the bwrap sandbox provider and,
    from the package by name, `startLoop`, `taskHandler` and
    `documentationHandler`. It passes both handlers, the bwrap sandbox, the
    worktree set-up (below), the three loop models and a cycle cap of 100.
    It has no branching, loops or argument parsing.
  - `pipelines.yaml`: a `task` pipeline (legs `implement`, `review`,
    `document`) and a `documentation` pipeline (legs `implement`, `review`),
    in the shape of this repo's table, with each model name defined once by
    anchor and reused by alias.
  - `CODING_STANDARDS.md`: a short stub that says the task review leg reads
    it and invites the project to fill it in.
  - `.env.example`: one line, `CLAUDE_CODE_OAUTH_TOKEN=`, with a comment that
    a blank value takes the token from the shell the loop starts in.
  - `.gitignore`: ignores `.env`, `logs`, `worktrees` and `status.json`.
  - `kastellan.json`: non-default settings only, produced the same way as for
    the other templates.

  No prompt files are written; prompts ship in the package.
- **Model defaults.** Fixed in the template: planner `claude-fable-5`;
  merger, reconciler and every pipeline leg `claude-sonnet-5-5`; escalation
  `claude-opus-5-5`. The iteration budgets match this repo's table (100 for
  `task` implement, 20 for `documentation` implement).
- **Worktree set-up.** Chosen from the project root at init time:

  | found in the project | install command |
  | --- | --- |
  | `package-lock.json` | `npm install` |
  | `pnpm-lock.yaml` | `pnpm install` |
  | `yarn.lock` | `yarn install` |
  | `bun.lock` or `bun.lockb` | `bun install` |
  | `package.json`, no lockfile | `npm install` |
  | no `package.json` | no worktree block |

  When there is a command, the entry runs it as the sandbox-ready hook and
  copies `node_modules` into the worktree. With several lockfiles present the
  first match in the table's order wins.
- **Sandbox.** bwrap only. `--sandbox bwrap` is accepted and is the default
  for this template; any other value is refused, naming bwrap as the only
  supported value.
- **Flags.** `--agent`, `--model` and `--image-name` are refused for this
  template, each refusal naming the flag. `--dashboard-port`, `--recorder`,
  `--audit` and `--audit-commit` feed `kastellan.json` as today.
- **Existing directory.** When `.sandcastle/` exists, init refuses with the
  same message as the other templates.
- **Nothing written on refusal.** Every refusal happens before any file is
  written; the existing stage-then-copy approach may be reused or the checks
  may simply run first.
- **Nothing outside `.sandcastle/`.** No `package.json` edit, no dependency
  install, no tracker directory.
- **Output.** After the existing "Scaffolded ..." line, init prints the
  remaining steps for this template: install `tsx`, copy `.env.example` to
  `.env`, run `npx tsx .sandcastle/main.mts`.
- **Usage text.** The CLI usage line shows `--template` as optional.
- **README.** A "Set up a project" section: install the package and `tsx`,
  run `kastellan init`, what the six files are, the env file, the first run,
  and where to change models. The upstream templates are described as the
  drop-in alternative. The existing one-line mention of `init` is folded in.
- **Release notes.** An "Unreleased" section is added to the release notes
  with the template and the optional `--template` under "Added". There is no
  breaking-change entry. The package version is not touched (ADR 0013: only
  the release script changes it).

## Testing Decisions

A good test here runs the real command in a throwaway project and asserts on
what a user would see: the files, their content where it is a contract, the
exit status and the message. It does not assert on how init builds the files.

Three existing seams, no new one:

1. **The CLI in a temporary project.** The init tests already run the CLI in
   a scratch project with a helper; the new cases use it. Cases: bare init
   and the explicit template both write the six files and nothing else;
   nothing appears outside `.sandcastle/`; each lockfile variant, the
   no-lockfile fallback and the no-`package.json` case give the right
   worktree block; an existing `.sandcastle/` is refused; `--sandbox docker`,
   `--agent`, `--model` and `--image-name` are each refused; every refusal
   leaves no `.sandcastle/`; the four `kastellan.json` flags write only
   non-defaults; the printed steps are present; the unknown-template error
   lists six names; the five upstream templates still scaffold (the existing
   test, unchanged).
2. **The generated-entry typecheck.** Prior art: the planner-family test
   copies the generated main beside the typecheck-only consumer fixtures and
   runs the strict typecheck with the by-name import mapped to the source.
   The same check runs on the generated `main.mts`, for a project with a
   worktree block and for one without.
3. **The thin-entry driver.** Prior art: the thin-entry test starts the real
   loop with the shipped handlers, a fake Sandcastle and a table fixture, on
   an empty work list, and expects a clean exit with no agent run. The same
   driver is fed the generated `pipelines.yaml`, which proves the loop and
   both handlers accept the table.

Also kept from prior art: the generated entry has no logic (the existing
grep on the thin-entry fixture), and the generated table names each model
once.

This repo's own entry and pipeline table are not compared with the template.

The suite runs against the source, not the packed release. The requirement
that the template files are packed is checked by listing the pack contents
(a dry-run pack), in the test file that already covers package contents and
docs if it has such a check, otherwise as a new case there.

## Out of Scope

- Migrating an existing `.sandcastle/` (a drop-in main or a hand-written
  orchestrator) to the loop setup.
- Sandboxes other than bwrap for the new template, including any Dockerfile
  or image handling.
- Removing, deprecating or changing the five upstream templates or the
  drop-in module.
- Copying prompts into the project or scaffolding prompt overrides.
- Editing `package.json`, installing dependencies, or creating the tracker
  directory.
- Flags that set models at scaffold time.
- Publishing the package to a registry, or any change to how a project
  obtains the tarball.
- Advancing this repo's pin. A release that carries this work is the user's
  manual step afterwards.

## Further Notes

- The new template reaches the dogfooding loop and other projects only when
  the pin advances (ADR 0013). Until then `npx kastellan init` in a project
  on 0.4.0 still requires `--template`.
- The README's thin-entry example and the template should stay the same
  shape; the typecheck and driver tests protect the template, the README
  example is prose.
- The stub coding standards file exists because the shipped task review
  prompt references that path; an absent file would be a dangling reference
  in every fresh project.
