# Grilling: how instrumentation and tracker wiring get applied

Type: grilling
Status: resolved
Blocked by: 02, 03

## Question

The application story, both entry paths:

- **`kastellan init`**: compose with upstream `sandcastle init` (decision 8),
  then apply instrumentation, tracker wiring, and the config scaffold — which
  parts are mechanical code, and which need an agent/skill?
- **Custom main.mts**: what exactly does the Payload skill do (import swap to
  the wrapper, judgment metadata, contract validation), and what minimal
  contract must a custom main.mts satisfy for the board and audit to work?

Depends on the wrapper prototype (03) and the upstream init facts (02).
HITL — grilling + domain-modeling.

## Answer

Grilled 2026-12-08, on tickets 02 and 03:

- **`kastellan init` is fully mechanical — no agent.** It runs upstream
  `sandcastle init --issue-tracker custom` non-interactively, fills the
  SETUP_ISSUE_TRACKER seam with the local-md CLI's three commands, writes the
  kastellan config file, and applies the instrumentation swap to the scaffolded
  template. Transforms are version-pinned: kastellan declares a supported
  `@ai-hero/sandcastle` range and fails loudly on templates it doesn't know.
  (Corollary: the scaffold upgrade story is re-running init under the new
  pinned version; runtime upgrades flow through npm.)
- **Primary swap mechanism is a drop-in module** (e.g.
  `@ylefoll/kastellan/sandcastle`): same-shaped, pre-instrumented
  `run`/`createSandbox` that reads the config file and derives session facts
  (sessionId, baseCommit, variant) at import. Instrumenting any main.mts is
  one import line; the explicit `instrument()` factory stays exported for
  advanced use (custom config, injection). The audit-git guard/commit helpers
  remain package exports the template calls, gated by the audit sub-setting.
- **The Payload skill's scope**: swap the import, place judgment bags where
  code context reveals them (roles, tickets, escalation links, assess
  policies), verify by typecheck. No runtime validation; no board contract
  beyond using the drop-in module with the shared config (`setCycle` optional).
