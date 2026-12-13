---
name: instrument-sandcastle-main
description: Instrument a hand-written sandcastle main file for the kastellan dashboard and audit trail — swap the import to the drop-in module, add judgment bags (role, ticket, branch, escalation, assess) where the code reveals them, verify with tsc --strict. Use when asked to instrument, wire up, or add kastellan to a custom sandcastle main.
argument-hint: 'path to the main file — omit to find it under .sandcastle/'
---

Upgrade a custom sandcastle main file to carry kastellan metadata. API reference: `node_modules/@ylefoll/kastellan/README.md` (drop-in module, judgment bag, result tag, escalation, assess). Read it first; cite it, don't restate it.

Scope: import swap, bags, typecheck. No runtime validation, no dashboard contract beyond the drop-in module (which reads the project's shared kastellan config).

## Steps

1. **Find the main file** (argument, else `.sandcastle/main.*`). Confirm `@ylefoll/kastellan` is installed; if not, stop and say so.
2. **Swap the import.** Replace the `run` / `createSandbox` imports from `@ai-hero/sandcastle` with `@ylefoll/kastellan/dropin`. Keep other sandcastle imports (types, `Output`, ...) where they are. Optionally import `setCycle` and call it at the top of each plan cycle.
3. **Place bags from code context.** Add `kastellan: { ... }` to each `run` / `sandbox.run` / `createSandbox` call, only with facts the surrounding code shows:
   - `role`: from the agent's job (planner, implementer, reviewer, merger, or a custom string).
   - `model`: the model string passed to the provider.
   - `ticket`, `branch`: the variables already in scope for that run.
   - Never invent a value; omit the field instead.
4. **Escalation.** Where one run is retried with a stronger model after a weak result: keep the first result's tag (`first.kastellan`), call `markFailed(first.kastellan)`, and give the retry `escalatesFrom: first.kastellan`.
5. **Assess.** Where code treats a result as failed (e.g. no commits) add `assess: (r) => cond ? { outcome: "failed" } : {}` to that run's bag.
6. **Verify.** Run `npx tsc --strict --noEmit` with the project's tsconfig (or the package's `typecheck` script). That is the only verification; fix type errors, don't add runtime checks.

## Notes

- Bagless runs are already instrumented (role falls back to the run `name`, then `"agent"`). This skill only improves metadata quality, so skip runs where nothing is known.
- Don't change orchestration logic, prompts, or control flow.
