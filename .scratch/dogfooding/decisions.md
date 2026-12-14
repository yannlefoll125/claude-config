# Dogfooding structure: decisions

Grilled and walked one by one on 2026-12-13. Problem statement and the facts
behind it: the AFK loop merges tickets into the checkout it runs from (kastellan
is consumed through the workspace link, `.sandcastle/main.mts` and its prompts
are read live).

## Principle

Sources and runtime are separate things. The loop runs deliverables, never the
sources tickets edit. A git worktree or tag is not a release mechanism here.

## Decisions

1. **Scope of protection.** The structure must remove (a) a bad merge leaving
   the loop unable to start and (b) a mid-run mismatch between a rewritten
   prompt and the orchestrator code in memory. A red merge landing on `master`
   is ordinary merge quality and is out of scope.
2. **Mechanical merge gate.** Deferred to its own ticket later.
3. **Kastellan runtime is a release.** The loop runs a packed kastellan
   release, not the workspace sources. (Supersedes the earlier "pin worktree
   at a tag" answer.)
4. **Release storage and pin.** Packed tarballs are committed to the repo in a
   tracked releases directory; the root `package.json` pins one. Advancing is
   one manual commit: pack, bump the pin, install. Reverting it falls back.
   Never done by the loop.
5. **Handler.** "Handler" (also "pipeline handler"; "executor" is not used) is
   the named unit that runs one pipeline: a name, an optional settings schema,
   a run function. This is the handler of the sandcastle spec, but it lives in
   the kastellan package. Kastellan ships named handlers; a project can
   register its own.
6. **Legs and prompts.** A handler has one prompt per leg. Shipped handlers'
   prompts ship inside the kastellan release. A project may override a shipped
   handler's prompt per leg, in the pipeline table.
7. **The loop.** The loop around the handlers (planner run, work-list guard,
   merge, reconcile, and their three prompts) moves into kastellan as one
   shipped loop, built so further named loops can be added later. No second
   loop is designed now.
8. **Project side.** `.sandcastle/main.mts` is thin and project-owned: it
   registers handlers and points at the pipeline table. The project also owns
   the table, its own handlers and their prompts, `CODING_STANDARDS.md`, and
   state and secrets (`.env`, `audit.jsonl`, `status.json`).
9. **Distribution to other projects.** Through the existing claude-config
   install and push channel, no registry, and only for projects that opt in to
   kastellan (interpretation: a skills subscription alone does not bring it).
10. **Order of work.**
    1. Set up the committed, pinned kastellan release by hand, outside the loop.
    2. Release the seven kastellan-half tickets through the loop.
    3. Revise the sandcastle spec (`/to-spec`, then `/to-tickets`) so the loop,
       handlers and prompts land in the kastellan package; release it. The
       final switch to the thin entry is made by hand with a release bump.

11. **Opt-in to kastellan delivery.** A key in the project's Intent file
    (`.claude/claude-config.json`). Whether Apply or the install script places
    the tarball is left to the spec. Constraint: kastellan will move to its
    own repo later, so claude-config only ever consumes kastellan as a release
    tarball and kastellan knows nothing about claude-config.
12. **Loop prompts.** The loop's own three prompts (plan, merge, reconcile)
    are fixed in the release for now, with no project override. A loop section
    in the pipeline table is a possible later addition.
13. **Compatibility.** Below 1.0, breaking changes to the entry imports, the
    table format or the handler API are allowed in any release, provided the
    release notes say what to change and the loop refuses to start with a
    message naming the mismatch.
14. **No npm workspace.** The root drops `workspaces`, pins
    `file:releases/ylefoll-kastellan-<version>.tgz`, and takes over kastellan's
    dev dependencies (`typescript`, `@types/node`). `kastellan:pack` is
    rewritten without the workspace flag (`npm version <bump> --prefix
    kastellan --no-git-tag-version && npm pack ./kastellan --pack-destination
    <dir>` worked in testing).
15. **Tests test source.** Every kastellan test reaches the source by path
    (`kastellan/src/...`), changed as part of the hand-made pin set-up. Only
    the loop's entry imports the package by name.

## Progress

- **Step 1 done 2026-12-13:** release 0.3.0 cut from current source (0.2.0
  lacked only the dashboard `--port` flag) and pinned; workspace dropped;
  recorded in `docs/adr/0013-the-loop-runs-a-pinned-kastellan-release.md`,
  how-to in `.claude/CLAUDE.md`. One refinement of decision 15: the
  typecheck-only consumer fixtures (`main.ported.mts`, `dropin.ported.mts`,
  the generated init file) keep the by-name import, since that import is
  their subject, and reach the source through a `paths` mapping in
  `tests/kastellan/tsconfig.json`.

- **Step 2 started 2026-12-13:** kastellan ticket 01 ran through the loop on
  the pinned release and is `done`. Tickets 02 to 07 were released, then put
  back to `ready-for-human` by the user; ticket 07's version criterion now
  forbids packing or pinning a release.

- **Step 2 resumed 2026-12-14:** tickets 02 to 07 re-released (`cd62729`)
  and the loop started on the Linux machine.

- **Step 3 started 2026-12-14:** the sandcastle spec was rewritten
  (`.scratch/pipelines/sandcastle/spec.md`) while the loop ran step 2.
  Writing the spec and cutting tickets do not have to wait for step 2;
  releasing the tickets does. Distribution to other projects (decisions 9
  and 11) was left out of that spec as a separate effort.

- **Step 2 done, step 3 ticketed 2026-12-14:** kastellan tickets 02 to 07
  merged. The sandcastle half has nine new tickets; the old 01 to 04 were
  removed. Ticket 09 is the hand-made switch and carries `Type: manual`.

- **Step 3 loop tickets done 2026-12-14:** sandcastle tickets 01 to 08 ran
  through the loop on the 0.3.0 pin and are `done` (`2c425a0`). The freeze
  held except for one line the loop added to `docs/agents/issue-tracker.md`
  (`7785b88`); the switch settles it. Only ticket 09, the switch, remains.

- **The switch made 2026-12-14** (sandcastle ticket 09, by hand): release
  0.4.0 cut and pinned; `.sandcastle/main.mts` is the thin entry beside
  `.sandcastle/pipelines.yaml`; the old doc-maintenance module and the six
  prompts are gone from `.sandcastle/`; `/to-sandcastle` wraps
  `kastellan tracker release`; tickets are published at `ready-for-agent`
  and released by the `Sandcastle` label. Step 3 and the order of work in
  decision 10 are complete. Still open from this record: the mechanical
  merge gate (decision 2) and distribution to other projects (decisions 9
  and 11).

## Consequences for existing artifacts

- `.scratch/pipelines/sandcastle/spec.md` and its tickets 01 to 04 targeted
  a module beside the entry in `.sandcastle/`. Replaced on 2026-12-14 by
  the revised spec and its tickets 01 to 09.
- The kastellan half (`.scratch/pipelines/kastellan/`) looks unaffected.

## Rules the step 3 respec must carry

- No ticket edits `.sandcastle/`. Until the switch, `main.mts` and its prompts
  are still read live from the checkout, so they must hold still while the
  loop builds their replacement in `kastellan/src/`.
- The switch to the thin entry is one commit made by hand, outside the loop:
  cut and pin a release that contains the loop and handlers, replace
  `.sandcastle/main.mts` with the thin entry, and remove the prompt files
  from `.sandcastle/`.

## Verified facts used

- Sandcastle's target repo is its `cwd` option (default `process.cwd()`);
  `promptFile` resolves against the process working directory and accepts
  absolute paths; `<cwd>/.sandcastle/` is hard-wired for `.env`, worktrees and
  patches.
- Kastellan reads `kastellan.json` and writes status and audit relative to the
  process working directory.
- `dist/` is gitignored; tarballs 0.1.0, 0.2.0 and a 0.3.0 snapshot exist
  locally only. The package is not on the public npm registry.
- Sandcastle ships its templates as `main.mts` plus prompts under
  `dist/templates/`; this repo's `.sandcastle/` grew from
  `parallel-planner-with-review`.

- Tested in a scratch replica (node 24.19, npm 11.17, tsx 4.23): while
  `kastellan` is a root workspace, npm silently keeps the symlink to source
  whatever the dependency spec (`--install-links` no help, `overrides` fails
  with `EOVERRIDE`). Without the workspace, the tarball installs as a real
  directory, `npm ci` reproduces it, `tsc --strict --noEmit -p kastellan`
  passes from the root, and tsx runs both the imports and the `kastellan`
  command from the tarball install. `kastellan:pack` fails without the
  workspace; `kastellan:pack:snapshot` works unchanged.
- With a warm npm cache, `npm ci` installed the cached original of a tampered
  tarball without complaint; with an empty cache it failed with `EINTEGRITY`.

## Not verified

- `npm run dashboard` and the `kastellan dashboard` command against a tarball install
  (the root script runs `kastellan/src/cli.ts`, so the dashboard stays live).
- The `kastellan` command run from outside a project makes npx download tsx,
  because its shebang resolves tsx from the working directory.
