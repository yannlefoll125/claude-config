# 14: `kastellan init` — mechanical scaffold on top of upstream

Type: task
Status: done

Spec: `../spec.md` (Implementation Decisions: init). Upstream facts —
non-interactive flags, custom-tracker seam, five templates, template-file
layout — are pinned in `../research/upstream-sandcastle.md` (verified against
`@ai-hero/sandcastle` v0.19.0; the upstream init guide exists only at that
git tag).

**What to build:** A fully mechanical init CLI in the package — no agent
involved. In a fresh project it: runs upstream
`sandcastle init --issue-tracker custom` non-interactively with the user's
template/agent/sandbox choices; replaces the custom-tracker sentinel and
markers with the local-md CLI's three commands (ticket 12) in prompts and
scaffold files; writes `.sandcastle/kastellan.json` with only non-default
values; applies the version-pinned instrumentation swap to the scaffolded
template's main file — the drop-in import (ticket 11) uniformly for all five
upstream templates, with pre-placed judgment bags for the parallel-planner
family. Kastellan declares a supported upstream version range and fails
loudly, before writing, on versions or template shapes it doesn't know.
Re-running init is the scaffold upgrade story; npm is the runtime upgrade
story.

**Blocked by:** 11 (drop-in module), 12 (local-md tracker CLI).

- [ ] In a throwaway directory, one non-interactive invocation produces a
      scaffold whose prompts contain working local-md commands (no upstream
      sentinel remains), a minimal config file, and a main file importing the
      drop-in module
- [ ] All five upstream templates scaffold successfully; the parallel-planner
      family's main files carry pre-placed judgment bags that typecheck
- [ ] An unsupported upstream version aborts loudly with nothing written
- [ ] Bash-suite tests cover the happy path, at least one planner-family
      template, and the version-pin failure
- [ ] Init never prompts when flags are complete (Sandbox-safe, no TTY)

## Comments

Completed by Sandcastle.
