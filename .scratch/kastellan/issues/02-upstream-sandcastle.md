# Research: upstream sandcastle init, templates, and issue-tracker model

Type: research
Status: resolved

## Question

How does `@ai-hero/sandcastle` (v0.19.0 installed in node_modules; docs in the
package README's `docs/guide` links, published at aihero.dev/sandcastle) model
templates and issue trackers — and can kastellan compose with `sandcastle
init` non-interactively? Facts needed:

- What files each template (`blank`, `simple-loop`, `parallel-planner`)
  scaffolds, and where.
- What `--issue-tracker` (`github-issues`, `beads`, `custom`) changes in the
  scaffold: code, prompts, or both.
- Whether init runs fully non-interactive (flags vs `--wizard`), and what it
  assumes about the host (docker image build, dependency installs).
- How template prompts reference the tracker: a partial/fragment mechanism or
  baked-in prose; any extension point a third-party local-md tracker could
  slot into.
- The instrumentation-relevant surface: hooks, logging options,
  `onAgentStreamEvent`, anything the API-preserving wrapper (ticket 03) can
  attach to without patching.

Sources: the installed package (README, dist, CLI `--help`), the published
guide pages. Feeds tickets 05 and 06.

Write findings to `.scratch/kastellan/research/upstream-sandcastle.md`.

## Answer

Findings: [`../research/upstream-sandcastle.md`](../research/upstream-sandcastle.md)
(verified against the installed v0.19.0 dist, `init --help`, and the v0.19.0
docs tag — the init guide no longer exists on upstream `main`).

- **Templates**: five, not three — `blank`, `simple-loop`,
  `sequential-reviewer`, `parallel-planner`, `parallel-planner-with-review`.
  Each writes `main.mts` + prompt `.md` files (reviewer templates add
  `CODING_STANDARDS.md`) flat into `.sandcastle/`; init adds `.gitignore`,
  a composed `.env.example`, and a Dockerfile/Containerfile only for container
  sandboxes. `main.mts` becomes `main.ts` when the host package is ESM.
- **`--issue-tracker` changes both code and prompts, baked at init time** from
  a hardcoded registry: three command placeholders
  (`{{LIST_TASKS_COMMAND}}`/`{{VIEW_TASK_COMMAND}}`/`{{CLOSE_TASK_COMMAND}}`)
  substituted into prompts, `{{ISSUE_TRACKER_TOOLS}}` into the Dockerfile, an
  env block into `.env.example`, and (beads only) sandbox mount options edited
  into the main file. No runtime tracker abstraction exists.
- **Non-interactive**: yes — every prompt has a flag; without a TTY init fails
  up front with one error naming all missing flags, writing nothing. Image
  build (`--build-image`) and zod install (`--install-template-deps`) are
  opt-in; host prerequisite problems only warn.
- **Tracker-in-prompts**: baked prose after one-time substitution — no
  partial/fragment mechanism. Live data flows through per-iteration in-sandbox
  shell expressions (`` !`cmd` ``). The one extension point is
  `--issue-tracker custom`: a deliberately broken scaffold plus
  `SETUP_ISSUE_TRACKER.md`, which kastellan's local-md tracker can satisfy
  mechanically with three shell commands (list-as-JSON, view, close).
- **Instrumentation surface**: `logging: { type: "file", path,
  onAgentStreamEvent }` (text/toolCall/raw events, file mode only),
  `RunResult`/`SandboxRunResult` (iterations with sessionId/sessionFilePath/
  usage/contextWindow, commits, completionSignal, resume/fork closures),
  `SandboxHooks` (shell commands, pre-agent only — no JS lifecycle hooks),
  `Sandbox.sandboxId`/`exec`, `AbortSignal`, session-transfer APIs. An
  API-preserving `instrument()` composes by wrapping `run`/`createSandbox`
  and merging logging callbacks — exactly what today's hand-woven
  `tracked()`/`beat()` already does against public API only.
