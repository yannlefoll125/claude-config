# CLAUDE.md

## Skill authoring in this repo

- Skills are authored under `skills/` at the repo root, but Claude Code only loads them from `.claude/skills/`. Install by copying (`./claude-config-install <project>` at the repo root does this for any project, including this one); commit both copies.
- When to install: run `claude-config-install` for this repo only as part of committing (sync the `.claude/` copies in the same commit as their sources), or when the user explicitly asks. Agents use only `claude-config-install`, never `claude-config-push`: push writes into every subscribed project outside this repo, and there's no guarantee this repo is being edited from a sandboxed harness — pushing is the user's own step. Never auto-install after edits — work in progress must not be dogfooded into the live `.claude/` config until it's commit-worthy.
- Consuming flow: `make install` once symlinks `claude-config-install`, `claude-config-push` and `agentctl-share` into `~/.local/bin` (the scripts resolve the symlink back to this repo, so a plain copy would break it). Then in any project: `claude-config-install` (defaults to `.`) followed by `/setup-claude-config` in a session there, which writes the project's Intent (`.claude/claude-config.json`) and runs Apply. Apply's settings land in that project's `.claude/settings.local.json`, gitignored here; this repo's own Intent is tracked.
- The manifest header `# claude-config <12 hex>` is a content hash of the payload (`skills`, `output-styles`, `scripts`), not a git hash: the pre-commit install already writes the final stamp, so the synced manifest rides the work commit and re-installing after the commit changes nothing — no trailing "record clean install" commit. To map a stamp to the commit that introduced it: `git log -S'<hash>' --oneline -- .claude/.claude-config-manifest`.
- Subscriptions: `claude-config-install` records the target in `~/.config/claude-config/subscribers` (one absolute path per line, `#` comments allowed); `claude-config-push` re-installs into every listed path, warning and skipping paths that don't exist (they stay subscribed). Install writes `.claude/.claude-config-manifest` in the target and on the next run deletes only files listed there that the repo no longer ships — project-specific files in the managed dirs are never touched.
- Settings facts verified 2026-08-29: `preferredNotifChannel: "notifications_disabled"` is the real notifications-off value (the docs' settings reference doesn't list it); an unavailable `model` value falls back silently; the docs claim `permissions.defaultMode: "auto"` only works in `~/.claude/settings.json`, but this repo uses it project-level as its convention.
- After editing an installed skill, `/reload-skills` may report "no changes" and the next invocation may still serve the stale cached body once — verify against the file on disk.
- `claude plugin install/uninstall --scope project` reads and writes `enabledPlugins` in the project's `.claude/settings.json`; uninstall fails without the matching `--scope`. Plugin files land in `~/.claude/plugins/cache/<marketplace>/<plugin>/<version>/` immediately on install and are usable from there without any reload.
- Skill testing facts verified 2026-12-03 (CLI 2.1.335): `claude plugin validate <dir> --strict` lints a bare skills directory, no plugin manifest needed — wired into build validation as `tests/lint.sh` (bare validate only *warns* on broken frontmatter; `--strict` makes it exit 1). Behavioral evals (`claude plugin eval`, v2.1.269+) target plugins only, so the Payload would need a `.claude-plugin/plugin.json` to be evaluable, and runs bill the account. `/skill-doctor` is a usage/context-cost report, not a linter. Docs: code.claude.com/docs/en/plugin-evals.md.
- In this Sandbox, `/workspaces` is root-owned; only the home directory is writable for scratch projects.

## Kastellan release pin

- The AFK loop runs a packed kastellan release, never `kastellan/src/` (`docs/adr/0013-the-loop-runs-a-pinned-kastellan-release.md`). The root `package.json` pins `file:releases/ylefoll-kastellan-<version>.tgz`; `releases/` is tracked. `kastellan/` is not an npm workspace: with a workspace of the same name npm silently links the source and ignores the pin.
- Since the switch (2026-12-14) the release holds the whole loop: the cycle, the `task` and `documentation` handlers, doc maintenance and every prompt. From the checkout the loop reads only the thin entry `.sandcastle/main.mts`, the pipeline table `.sandcastle/pipelines.yaml` (models and iteration budgets), `.sandcastle/CODING_STANDARDS.md`, `.sandcastle/.env` and the tracker. An edit under `kastellan/src/`, prompts included, reaches the loop only when the pin advances. `kastellan/RELEASE-NOTES.md` says what each release breaks.
- Advancing the pin is a manual step between loop runs, never something the loop or a ticket does: `npm run kastellan:release [patch|minor|major]` (default minor). On a clean tree it runs the gate (`npm ci` at the root, then `npm test`, the suite, so the suite tests exactly the lockfile; a reused gate runs no `npm ci`; there is no way to skip it or force a fresh run), bumps `kastellan/package.json`, turns "Unreleased" in `kastellan/RELEASE-NOTES.md` into the new version's section, packs into `releases/`, installs the tarball (pin and lockfile move) and verifies the install. It never commits: then commit the tarball, `package-lock.json`, both `package.json` files and the release notes together. A failure or Ctrl-C restores the tree. Falling back is reverting that commit and running `npm ci`. Every suite run leaves a report line in `.test-reports/history.jsonl` (gitignored); the gate reuses a full, unfiltered, green report of exactly the current commit (clean tree at start and end) instead of rerunning, and says so with the commit and the time. Any other commit, even a tracker-only one, runs the suite. With a run directory set (see "Running the loop elsewhere") and no reusable report, the gate instead runs the suite in the run copy through `npm run test:elsewhere` (`scripts/test-elsewhere`, also usable by hand: it refuses uncommitted changes, runs the full suite or a filter via `kastellan run exec` and imports the new report lines into the main repo's history with an added optional `runDir` field), runs no `npm ci` in the main repo, then applies the same reuse rule to the imported line, so it is refused if none qualifies. A reused line with `runDir` says where it ran. A red suite or an unusable run copy (held lock, failed refresh or install) refuses the release with the tree unchanged and never falls back to the in-place gate; to run the gate in place, take the run-directory setting away (`--run-dir`, `KASTELLAN_RUN_DIR`, or the line in `.sandcastle/.kastellan.env`). There is no flag to force either path.
- Each release is also published to the public npm registry with `npm run kastellan:publish`. It publishes the committed tarball of the pinned version. The user runs it after the release commit, on the machine where releases are cut; the loop and agents never run it. This repo's pin stays a `file:` dependency. See `docs/adr/0014-kastellan-releases-are-also-published-to-the-public-npm-registry.md`.
- Publishing facts verified 2026-12-16 (first publish, 0.10.0, from WSL as npm user `ylefoll`): npm refuses a publish with E403 unless the account has two-factor authentication, so each publish asks for a one-time code. `npm login` in WSL has no browser to open: leave the prompt alone and open the printed URL in a Windows browser (npm keeps polling), or run `BROWSER=explorer.exe npm login`. Versions 0.3.0 to 0.9.0 were never published.
- npm two-factor limits, found 2026-12-28 when 0.12.0 could not be published from the Linux machine: the npm account's only second factor was a Windows Hello passkey, which exists on the Windows machine alone, so neither `npm login` nor `npm publish` can be approved elsewhere unless the printed `https://www.npmjs.com/auth/cli/...` URL is opened in a browser on that machine. A second authenticator can be added only from a signed-in session (Account, Two-Factor Authentication, Modify 2FA); in the Windows passkey dialog pick a hardware key, a phone or a syncing password manager, not Windows Hello. Per npm's docs (read, not tried), signing in with a recovery code starts a 72-hour security hold with no publishing, during which a new 2FA method can still be added. Publishing does not have to happen where the release was cut: `kastellan:publish` publishes the committed tarball, so any machine with the release commit works.
- Consuming a published release, verified 2026-12-17 (0.11.0, in another project): upgrade with `npm install @ylefoll/kastellan@latest`, not `npm update` (for a 0.x version, `^0.10.0` does not allow 0.11.0). Right after a publish, `npm install` can fail with `ETARGET No matching version found` although `npm view @ylefoll/kastellan versions` lists the version: npm is reading cached metadata, and `npm install --prefer-online` gets past it. `npm ls @ylefoll/kastellan` shows the installed version.
- Tickets never change the package version; only the release script does. Record a breaking change to the entry's imports, the pipeline table format or the handler interface under "Unreleased" in `kastellan/RELEASE-NOTES.md`.
- Tests reach kastellan by path (`kastellan/src/...`) so they test what tickets edit. The typecheck-only consumer fixtures in `tests/kastellan/` keep the by-name import and map it to the source through `paths` in their `tsconfig.json`. Only `.sandcastle/main.mts` resolves the name to the pinned release.
- Since 0.5.0 (2026-12-15) the shipped leg prompts tell agents to run only the tests covering their change, never the whole suite, unless the ticket's own text asks for a full run (`.scratch/leg-test-scope/decisions.md`). Before that each implementer ran the full suite, about ten minutes per ticket on the Windows machine. The full suite now runs only at the release gate and by hand: a change that never goes through a kastellan release (installer, skills, hooks, `tests/run`) reaches `master` with only its focused tests run. Accepted by the user "for now".
- `.gitattributes` forces LF on checkout (`* text=auto eol=lf`, tarballs binary), added 2026-12-15 after 90 files showed as modified from CRLF alone. If `git status` lists many files with equal insertions and deletions, check `git diff --ignore-cr-at-eol --shortstat` before treating them as edits.
- `npm run dashboard` and `kastellan:pack:snapshot` still use the source directly (the snapshot goes to the gitignored `dist/`).
- Verified 2026-12-13, Windows machine only (Hyper-V Sandbox, repo mounted over SMB with `symlink=native`): the mount refuses symlink creation. `npm install` fails there on the `.bin` links, and the loop cannot run there either: Sandcastle's per-ticket git worktrees live under `.sandcastle/worktrees/`, and `main.mts` copies `node_modules` into each and runs `npm install`. On that machine run `npm install` and `npm run sandcastle` from WSL at `/mnt/d/git/claude-config`. The Linux machine (libvirt Sandbox) has no such limit.
- Running the loop elsewhere (since 0.8.0, 2026-12-16; spec and decisions in `.scratch/run-elsewhere/`): the thin entry wraps the loop's start in `runElsewhere`. With a run directory set, `npm run sandcastle` typed in the main repo clones or refreshes the repo there (hard reset to the current branch's last commit, so uncommitted changes are listed and not run), copies `.sandcastle/.env` over, runs `npm ci` there when the lockfile changed, runs the loop in that clone, pushes its commits to `kastellan/run/<branch>` in the main repo and merges that into the branch. The run directory comes from `--run-dir <dir>`, then `KASTELLAN_RUN_DIR` in the environment, then a `KASTELLAN_RUN_DIR=` line in the gitignored `.sandcastle/.kastellan.env`. On the Windows machine, set it there to a directory on the WSL native filesystem (not under `/mnt/`), which keeps worktrees and git off the slow mount; the main repo still needs its own `npm ci` to start the launcher. With none set, as on the Linux machine, the loop runs in place as before. When the merge cannot finish (conflict, overlapping uncommitted changes, branch switched), the result waits on its branch and the next run is refused until `npx kastellan run land` or `npx kastellan run discard`. Same machine only. Logs, `status.json` and the outcome report stay in the run copy; `npm run dashboard` in the main repo follows the same setting.
- Parallel cap (since 0.11.0, 2026-12-17; spec and decisions in `.scratch/parallel-cap/`): with no cap the loop opens one ticket sandbox per planned ticket, all at once. A cap makes the extra ones wait for a slot inside the same cycle. It comes from `--max-parallel <n>`, then `KASTELLAN_MAX_PARALLEL` in the environment, then a `KASTELLAN_MAX_PARALLEL=` line in `.sandcastle/.kastellan.env` (loaded by the run-elsewhere launcher, so only an entry wrapped in `runElsewhere` gets it), then `maxParallelSandboxes` in `.sandcastle/main.mts`. A value that is not a positive integer refuses the start; no value means "unlimited". This repo's entry sets none: each machine sets its own in `.sandcastle/.kastellan.env`. The dashboard does not show tickets waiting for a slot; the console does.
- `.sandcastle/.env` is gitignored and must exist wherever the loop runs: the bwrap sandbox clears the environment and passes in only the variables that file names. A line `CLAUDE_CODE_OAUTH_TOKEN=` with a blank value takes the token from the shell the loop is started in, so no secret needs to be on disk. Without it the planner fails with "Not logged in".
- `node_modules/` is not tracked (untracked 2026-12-13; it had been tracked by accident since the Sandcastle set-up). After pulling that change on another machine, run `npm ci`: git removes the formerly tracked files from the working tree.

<!-- claude-config:begin agent-skills 8e6fbeaa0132 -->
## Agent skills

### Issue tracker

Issues live as local markdown files under `.scratch/<feature-slug>/` in this repo. See `docs/agents/issue-tracker.md`.

### Triage labels

The five canonical triage roles, used verbatim (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context — one `CONTEXT.md` plus `docs/adr/` at the repo root. See `docs/agents/domain.md`.
<!-- claude-config:end agent-skills -->

### Ticket publishing status

`/to-tickets` publishes every ticket at its stock status, `Status:
ready-for-agent`, meaning fully specified. That status does not release a
ticket. Releasing to the AFK loop is the user's own gate: the `Sandcastle`
label on the ticket's `Labels:` line, which only `/to-sandcastle` adds. Never
write that label on a ticket yourself, and write a `Type:` line only where
`docs/agents/issue-tracker.md` asks for one.

### Release commit

`/to-sandcastle` in this repo ends with the agent invoking `/commit` itself,
scoped to the tickets the release labelled — Sandcastle refuses a dirty tree,
so a release is finished only once committed. A release that labelled nothing
skips the commit. The report's one remaining next step is `npm run sandcastle`.

<!-- claude-config:begin main-flow-handback e9b647966369 -->
### Main-flow handback

Specs and ticket breakdowns are produced only by the user invoking `/to-spec`
and `/to-tickets` — never ad-hoc. When a grilling or any discussion converges
on a buildable idea, end the turn and name the next command. Even on
"go ahead", don't improvise the artifact: ask the user to invoke the slash
command instead. An ad-hoc spec or ticket set is a failure, not initiative.
<!-- claude-config:end main-flow-handback -->

<!-- claude-config:begin claude-config f4249714767c -->
## Claude Code configuration

This project's Claude Code setup comes from claude-config. What it turns on is declared
in `.claude/claude-config.json`; run `/apply-claude-config` after editing that file.
Text between `claude-config:begin` and `claude-config:end` markers is owned by the suite
and rewritten by `/apply-claude-config refresh`: write your own notes outside the
markers, or delete the markers to keep a block as your own.
<!-- claude-config:end claude-config -->
