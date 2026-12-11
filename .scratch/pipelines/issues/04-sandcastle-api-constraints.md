# Sandcastle API constraints

Type: research
Status: resolved

## Question

Verify that `@ai-hero/sandcastle` 0.19 (installed in `node_modules`) and the
kastellan dropin support what per-type routing needs, or surface what forces a
different design:

1. Per-run `promptFile`/`promptArgs` — confirmed per `sandbox.run()` call?
2. `Output.object` structured output: can the planner's `<plan>` schema gain a
   `type` field per issue; does the `maxIterations: 1` constraint hold; what
   happens on validation failure?
3. Serializing ticket runs within a cycle: any constraint on sequential
   `createSandbox`/`run` (worktree reuse, branch locking, sandbox lifecycle)
   that affects a serial documentation pipeline alongside parallel task
   pipelines in the same `Promise.allSettled` cycle?
4. Argument passing: `npm run sandcastle -- --pipelines a,b` reaching
   `process.argv` through tsx — any surprises?
5. Kastellan dropin (`kastellan/src/dropin.mts`): does it pass through
   arbitrary `run` options and roles unchanged, or constrain what a new
   pipeline can do?

Primary sources: `node_modules/@ai-hero/sandcastle` (types + source),
`kastellan/src/`, `.sandcastle/main.mts` as the consuming example.

## Answer

Resolved 2026-12-09. Nothing in `@ai-hero/sandcastle` 0.19.0 or the kastellan
dropin forces a different design. Full findings:
`docs/research/sandcastle-api-constraints.md` on branch
`research/sandcastle-api-constraints` (commit 9dafdc2; local only, never
merged). Per sub-question:

1. **Per-run promptFile/promptArgs — yes**, on both `run()` and
   `sandbox.run()`. Caveats: `promptArgs` requires `promptFile` (rejected with
   inline `prompt`); `SOURCE_BRANCH`/`TARGET_BRANCH` are reserved arg keys;
   `promptFile` resolves against `process.cwd()`.
2. **Output.object — yes**; the `<plan>` schema is local Zod, adding a
   per-issue `type` field is a local edit plus teaching plan-prompt.md to emit
   it. Constraints: structured output exists only on top-level `run()` (not
   `sandbox.run()`), requires `maxIterations: 1`, and the resolved prompt must
   contain the literal `<plan>` tag. On failure it throws
   StructuredOutputError. Bonus: `Output.object({ maxRetries })` auto-resumes
   the failed session with error feedback — cheap hardening for the schema
   change.
3. **Serialization — supported.** Branch is the unit of exclusion: sequential
   same-branch sandboxes reuse the worktree fine; two *concurrently open*
   sandboxes on one branch silently share a worktree (caller must prevent).
   A serial doc pipeline is one internally-sequential element of the same
   `Promise.allSettled`. Separately: top-level head-strategy runs
   (planner/merger/reconciler) write the real checkout and must stay mutually
   serial — caller-enforced, as today.
4. **argv through tsx — yes**, verified empirically:
   `npm run sandcastle -- --pipelines a,b` lands in `process.argv`;
   `node:util` parseArgs reads it. The `--` is required or npm eats the flag.
   Nothing in sandcastle/kastellan reads argv.
5. **Kastellan dropin — transparent.** It strips only the `kastellan` bag and
   passes everything else through; roles are an open string union, so new
   roles just work. Reserved: the `kastellan` option/result keys.

Design-care list for tickets 01–03: structured output top-level-only +
maxIterations 1 + literal tag; promptArgs-needs-promptFile + reserved keys;
distinct branches for anything concurrent; head runs serialized by caller;
flag always after `--`.
