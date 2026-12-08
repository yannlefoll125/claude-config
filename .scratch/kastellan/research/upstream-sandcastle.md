# Upstream sandcastle: init, templates, issue-tracker model, instrumentation surface

Research for ticket `../issues/02-upstream-sandcastle.md`. Feeds tickets 05 and 06.

Sources (verified 2026-12-08 against `@ai-hero/sandcastle` v0.19.0):

- Installed package: `node_modules/@ai-hero/sandcastle/` — `package.json`,
  `dist/index.d.ts`, `dist/main.js` (CLI, readable unminified), `dist/templates/`.
- CLI: `npx sandcastle --help` / `npx sandcastle init --help` (run, no scaffold written).
- Published guide (repo `mattpocock/sandcastle`): `docs/guide/init.md` at tag
  `v0.19.0` (the page no longer exists on `main` — docs were reorganized after
  0.19.0 into `quick-start.md`/`config-directory.md` etc.), plus `prompts.md`,
  `hooks.md`, `cli.md` from `main`.

## 1. Templates and what each scaffolds

There are **five** templates, not three (the decisions doc and `--help` example
text name only `blank, simple-loop, parallel-planner`). From `TEMPLATES` in
`dist/main.js` and `dist/templates/*/template.json`:

| Template | Description (template.json) | Files shipped in `dist/templates/<name>/` |
|---|---|---|
| `blank` | Bare scaffold — write your own prompt and orchestration | `main.mts`, `prompt.md` |
| `simple-loop` | Picks issues one by one and closes them | `main.mts`, `prompt.md` |
| `sequential-reviewer` | Implements issues one by one, with a code review step after each | `main.mts`, `implement-prompt.md`, `review-prompt.md`, `CODING_STANDARDS.md` |
| `parallel-planner` | Plans parallelizable issues, executes on separate branches, merges | `main.mts`, `plan-prompt.md`, `implement-prompt.md`, `merge-prompt.md` (deps: `zod`) |
| `parallel-planner-with-review` | Same plus per-branch review | `main.mts`, `plan-prompt.md`, `implement-prompt.md`, `review-prompt.md`, `merge-prompt.md`, `CODING_STANDARDS.md` (deps: `zod`) |

Everything lands flat in `.sandcastle/` at the repo root (`configDir =
join(repoDir, ".sandcastle")`, `scaffold()` in `dist/main.js`). Init refuses to
run if `.sandcastle/` already exists. On top of the template's files, init
writes:

- `.gitignore` — fixed content `.env`, `logs/`, `worktrees/`.
- `.env.example` — concatenation of the **agent's** env block (e.g.
  `CLAUDE_CODE_OAUTH_TOKEN` guidance) and the **issue tracker's** env block
  (`writeScaffoldFiles`). The templates' own `.env.example` is explicitly
  skipped during copy.
- `Dockerfile` (docker) or `Containerfile` (podman) from the agent's
  dockerfile template — **native sandboxes (`bwrap`, `seatbelt`) write no
  container file at all**.
- `SETUP_ISSUE_TRACKER.md` — only with `--issue-tracker custom`.

`copyTemplateFiles` renames `main.mts` → `main.ts` when the host
`package.json` has `"type": "module"`; compiled artifacts (`.js`, `.d.ts`, …)
and `template.json` are never copied.

Today's `.sandcastle/main.mts` in this repo is recognizably a hand-extended
`parallel-planner-with-review` main (same four-phase comment block), with the
recorder/audit/`tracked()` weave added by hand.

## 2. What `--issue-tracker` changes: code AND prompts, baked at init time

The tracker model is a hardcoded `ISSUE_TRACKER_REGISTRY` in the CLI
(`dist/main.js`), **not** a runtime abstraction. The custom-tracker doc says it
outright: "There is no runtime abstraction to implement — the tracker commands
are baked into the scaffolded files, so you edit those files in place."

Each registry entry carries:

- `templateArgs` — four placeholders substituted **once, at init time**, in
  every text file of `.sandcastle/` (`substituteTemplateArgs`):
  - `{{LIST_TASKS_COMMAND}}` — github-issues: `gh issue list --state open
    --label Sandcastle --limit 100 --json … --jq '…'`; beads: `bd ready
    --json`; custom: a sentinel shell command that **exits 1** with a pointer
    to `SETUP_ISSUE_TRACKER.md` (so every run hard-fails until configured).
  - `{{VIEW_TASK_COMMAND}}` / `{{CLOSE_TASK_COMMAND}}` — `gh issue view/close
    <ID>` vs `bd show/close <ID>` vs inline `<see SETUP_ISSUE_TRACKER.md>`
    text markers.
  - `{{ISSUE_TRACKER_TOOLS}}` — a Dockerfile fragment (install `gh`; install
    pinned `bd` 1.3.2 + libicu shim; or a `# TODO` comment for custom),
    spliced into the agent's Dockerfile template.
- `envExample` — appended to `.env.example` (github-issues: `GH_TOKEN` /
  `GH_HOST` guidance; beads: empty; custom: `# TODO` block).
- `sandboxOptions` / `nativeSandboxOptions` — **beads only**: init edits the
  scaffolded main file (`applyIssueTrackerSandboxOptions`), inserting a
  `const sandboxOptions = { mounts: [{ hostPath: ".beads", … }], env:
  { BEADS_DIR: … } }` block after the sandbox import and rewriting
  `bwrap()`/`docker()` calls to `bwrap(sandboxOptions)`.

So the tracker seam touches prompts (commands as prose), the container image,
the env file, and — for beads — the orchestration code. Side effects per
tracker: `github-issues` offers to create the "Sandcastle" GitHub label via
`gh label create` (`--create-label`; declining it strips ` --label Sandcastle`
from the prompts via `rewritePromptFiles`); `beads` warns when the host `bd`
version differs from the image's pinned 1.3.2; `custom` skips the image build
and writes the agent-facing `SETUP_ISSUE_TRACKER.md`.

## 3. Non-interactive init, and host assumptions

Fully non-interactive: **yes, via flags**. `decideInit` checks
`process.stdin.isTTY`; without a TTY it computes every flag a prompt would
have asked for and fails with one error naming all of them ("--agent,
--sandbox, … are required in non-interactive mode (no TTY detected)") —
before writing anything. The flags (from `init --help` and `cli.md`):

```
sandcastle init --agent claude-code --model <m> --sandbox bwrap \
  --issue-tracker custom --template parallel-planner-with-review \
  --create-label false --build-image false --install-template-deps false \
  [--image-name <name>]
```

Conditional requirements in non-TTY mode: `--create-label` only with
`github-issues`; `--build-image` only when the sandbox has an image (docker/
podman) and the tracker isn't `custom`; `--install-template-deps` only when
the template needs `zod` and the host `package.json` lacks it. `--model` never
prompts (defaults to the agent's default). `--wizard` is an Effect CLI
built-in (interactive wizard mode for any command), not a sandcastle-specific
mode — the v0.19.0 init guide doesn't mention it; flags are the documented
non-interactive path.

Host-side work init performs or assumes:

- **Project detection** (`detectProjectCommands` / `detectPackageManager`):
  package manager from `packageManager` field or lockfile (npm default);
  rewrites the template's `onSandboxReady: [{ command: "npm install" }]` hook
  to the detected installer, or `[]` without a `package.json`; fills
  `{{CHECK_COMMANDS}}` in prompts with existing `typecheck`/`test` scripts, or
  deletes the whole instruction line (with list renumbering) when none exist.
- **Agent/model/sandbox rewrite** (`rewriteMainContent`): replaces
  `claudeCode("…")` with the chosen agent factory and model, `docker` with the
  chosen sandbox provider name, and injects `{ imageName }` only when
  `--image-name` was explicit.
- **Image build**: only on confirm/`--build-image true`, via the same code as
  `sandcastle docker|podman build-image`, passing host UID/GID build args.
  Skipped entirely for native sandboxes and for `custom`.
- **Dependency install**: zod via the detected package manager, on confirm.
- **Preflight warnings, never blockers**: native-sandbox availability
  (`bwrap` usable?), agent CLI on PATH (native sandboxes only), beads version
  skew — init warns and still writes files.

## 4. How prompts reference the tracker; extension point for a local-md tracker

- **Baked prose, not partials.** There is no include/fragment mechanism. The
  tracker reaches prompts only through the four `{{…}}` template args,
  substituted once at scaffold time; afterwards the prompts contain literal
  command strings (`docs/guide/prompts.md`: "Scaffolded files may also contain
  template arguments … `sandcastle init` fills these once, when it writes the
  file"). Runtime substitution is a different layer: `promptArgs` `{{KEY}}`
  placeholders filled on every `run()`, plus built-ins `{{SOURCE_BRANCH}}`/
  `{{TARGET_BRANCH}}`.
- **Shell expressions** are the live data channel: `` !`command` `` in a
  prompt template runs **inside the sandbox** at the start of every iteration
  (after sandbox hooks, 30 s timeout, non-zero exit fails the run) and its
  output replaces the expression. The tracker's list command always sits
  inside one: `` !`{{LIST_TASKS_COMMAND}}` ``. This is the single enforcement
  point the `custom` sentinel exploits (its `exit 1` fails every run).
- **Extension point**: the `ISSUE_TRACKER_REGISTRY` is private and hardcoded —
  no plugin API, no config file, nothing importable. The only supported route
  for a third-party tracker is `--issue-tracker custom`, which scaffolds a
  deliberately broken state plus `SETUP_ISSUE_TRACKER.md`, an agent-facing
  prompt instructing a coding agent to (1) interview the user, (2) produce
  three shell commands — list (open tasks **as JSON**, "match the shape the
  built-in trackers emit: an array of objects, each with at least an
  id/number, title, and body"), view `<ID>`, close `<ID>` — and (3) edit the
  scaffolded files in place (prompts, Dockerfile tools block, `.env.example`).
- **Fit for kastellan's local-md tracker** (decision 12): the upstream seam is
  exactly "three shell commands + optional image tools + optional
  sandboxOptions + env block". A local-md tracker slots in cleanly via
  `custom`: kastellan's init can perform mechanically what
  `SETUP_ISSUE_TRACKER.md` asks an agent to do — replace the sentinel/markers
  with its own `list/view/close` commands (e.g. a small CLI or
  `node`/`jq` one-liners over `.scratch/...` markdown). Native sandboxes need
  no mount for in-repo markdown (worktrees carry tracked files), unlike beads'
  gitignored `.beads/`. Upstream's model covers the **agent-facing prompt
  half** of kastellan's tracker interface only as three command strings; the
  prose conventions and the board's lane/card data model remain kastellan's
  own layer.

## 5. Instrumentation-relevant surface (for the API-preserving wrapper, ticket 03)

All from `dist/index.d.ts`; everything below is a plain option/return value, so
an `instrument(sandcastle, config)` wrapper can attach without patching:

- **`LoggingOption`** (`RunOptions.logging`, also on `SandboxRunOptions` and
  resume/fork options): `{ type: "file", path, onAgentStreamEvent?, verbose? }`
  or `{ type: "stdout", verbose? }`. Default is file mode with an
  auto-generated path under `.sandcastle/logs/`.
  - `onAgentStreamEvent(event)` fires per stream event **only in file mode**;
    callback errors are swallowed. `AgentStreamEvent` is a union:
    `{ type: "text", message, iteration, timestamp }`,
    `{ type: "toolCall", name, formattedArgs, iteration, timestamp }`,
    `{ type: "raw", line, iteration, timestamp }` (every stdout line,
    verbatim, pre-parsing). Today's `beat()` in `.sandcastle/main.mts` uses
    exactly this for heartbeat + raw audit capture; a wrapper can merge its
    own callback with a user-supplied one.
- **`SandboxHooks`** (`hooks` on `run()`/`createSandbox()`/`createWorktree()`):
  `host.onWorktreeReady` (sequential, before sandbox/copyToWorktree),
  `host.onSandboxReady` and `sandbox.onSandboxReady` (parallel, before agent;
  `sudo?`, `timeoutMs?`). Shell commands only — **no JS callbacks**, and no
  per-iteration / on-finish lifecycle hooks exist. Failure fails the run.
- **`run(options) → RunResult`**: `iterations: IterationResult[]` (each with
  `sessionId?`, `sessionFilePath?` — host path of the captured Claude session
  JSONL — `usage?: IterationUsage`, `contextWindow?`), `completionSignal?`,
  `stdout`, `commits: {sha}[]`, `branch`, `logFilePath?`,
  `preservedWorktreePath?`, and `resume?(prompt, opts)` / `fork?(prompt,
  opts)` closures (present when the provider supports session resumption —
  Claude Code, Codex, Pi). Everything `tracked()`'s `assess` reads
  (`iterations`, `completionSignal`, `commits`) is on this public type.
- **`createSandbox(options) → Sandbox`**: `{ branch, worktreePath,
  sandboxId?, run(SandboxRunOptions) → SandboxRunResult, exec(command,
  {onLine?, cwd?, sudo?, stdin?}), close() → { preservedWorktreePath? },
  [Symbol.asyncDispose] }`. `sandboxId` is explicitly documented for external
  supervisors ("a run registry, a kill step for stuck runs");
  `undefined` for native sandboxes. `SandboxRunResult` mirrors `RunResult`
  minus `branch`, plus `resume`/`fork`.
- **Run control knobs** useful to a wrapper: `signal: AbortSignal` (kills the
  in-flight agent subprocess, preserves the worktree), `cwd`,
  `completionSignal` (default `"<promise>COMPLETE</promise>"`),
  `idleTimeoutSeconds` (600), `completionTimeoutSeconds` (60), `timeouts`,
  `maxIterations`, `promptArgs`, `branchStrategy`.
- **Structured output**: `Output.object({ tag, schema })` (Standard Schema) /
  `Output.string({ tag })`, `maxRetries` with session-resume feedback;
  `StructuredOutputError` carries `commits`, `branch`, `sessionId`,
  `sessionFilePath` for recovery.
- **Session APIs** (exported): `findClaudeSessionOnHost`,
  `transferClaudeSession`, `claudeHostSessionPath`, `claudeSandboxSessionPath`,
  `encodeProjectPath`, plus Codex equivalents; `AgentProvider.sessionStorage`
  marks resumability. Also exported for custom providers:
  `createBindMountSandboxProvider`, `createIsolatedSandboxProvider`,
  `AgentProvider` / `SandboxProvider` interfaces.
- **Not available**: no run-start/run-end/iteration event hooks beyond
  `onAgentStreamEvent`; no logging middleware; `interactive()` is deprecated.
  A wrapper therefore instruments by (a) wrapping the `run`/`createSandbox`
  functions themselves (queue/start/finish/fail around the awaited promise —
  what `tracked()` does today), and (b) injecting/merging the `logging`
  option — both pure composition over the public API. The wrapper must
  preserve the `resume`/`fork` closures on results (wrap them too, or
  pass them through) and the `Output`-typed overloads of `run()`.

## Answers to the ticket's questions, in one line each

1. **Templates**: five (`blank`, `simple-loop`, `sequential-reviewer`,
   `parallel-planner`, `parallel-planner-with-review`); each writes its
   `main.mts` + prompt md files (+ `CODING_STANDARDS.md` for reviewer ones)
   flat into `.sandcastle/`, plus init-generated `.gitignore`, `.env.example`,
   and Dockerfile/Containerfile (container sandboxes only).
2. **`--issue-tracker`**: changes prompts (three command placeholders),
   Dockerfile (tools block), `.env.example`, and for beads the main file's
   sandbox options — all baked at init time from a hardcoded registry; no
   runtime abstraction.
3. **Non-interactive**: yes with flags; no TTY → single error naming all
   missing flags before any write; image build and zod install are opt-in
   steps (`--build-image`, `--install-template-deps`); host prerequisites
   (bwrap, agent CLI, bd version) only warn.
4. **Prompt/tracker coupling**: baked prose after one-time substitution;
   live data via per-iteration in-sandbox shell expressions; the only
   extension point is the `custom` tracker's broken-until-configured scaffold
   + `SETUP_ISSUE_TRACKER.md` agent prompt — a local-md tracker fits it as
   three shell commands (list-as-JSON, view, close).
5. **Instrumentation surface**: `logging.onAgentStreamEvent` (file mode),
   `RunResult`/`SandboxRunResult` fields (iterations, sessions, usage,
   commits, completionSignal), `SandboxHooks` (shell, pre-agent only),
   `Sandbox.sandboxId`/`exec`, `AbortSignal`, session transfer APIs — enough
   for an API-preserving `instrument()` that wraps `run`/`createSandbox` and
   merges logging callbacks, with no other event hooks to rely on.
