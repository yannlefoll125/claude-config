# kastellan — wayfinder map

Label: wayfinder:map

## Destination

Every architectural decision needed to spec **kastellan** — the private npm
package + init scaffold that makes the sandcastle orchestrator and the board
distributable to the user's own projects — is made. Handoff: the user invokes
`/to-spec` (then `/to-tickets`). The eventual spec's acceptance constraint:
this repo runs on the package (decision 15).

## Notes

- Scoping and architecture decisions 1–15 live in [decisions.md](decisions.md)
  (sibling of this map; `../decisions.md` from a ticket) — load before working
  any ticket.
- Grilling tickets: call the Skill tool for `mattpocock-skills:grilling` and
  `mattpocock-skills:domain-modeling`.
- Thin layer on `@ai-hero/sandcastle`: its API stays visible, never wrapped
  away; kastellan's init composes with upstream `sandcastle init`.
- claude-config vocabulary (CONTEXT.md, Language section) is reserved;
  kastellan terms must not collide with Payload/Install/Push/etc.
- Standing user direction, beyond this effort: a central API (MCP and/or REST)
  will eventually serve skills, tools, and templates — decisions here must not
  foreclose it.
- Planning only: this map decides; building belongs to the spec/tickets phase.
- Sandbox constraint: no git credential here, so research findings are written
  as files in this effort directory, not pushed branches.

## Decisions so far

<!-- one line per resolved ticket: [title](issues/NN-slug.md): gist -->

- [Research: consumption-channel options](issues/01-consumption-channel-options.md):
  recommends a public scoped npm package, published from the Host — npm 12's
  git/remote-dep lockdown breaks the git-dep workarounds, GitHub Packages
  needs a token even for public installs (impossible in a Sandbox), and the
  registry is the only anonymous zero-config channel; runner-up is committed
  `npm pack` tarballs via `file:`. Decision locked in ticket 04.
- [Research: upstream sandcastle init, templates, and issue-tracker model](issues/02-upstream-sandcastle.md):
  five init templates (not three); `--issue-tracker` is a hardcoded init-time
  registry baking three command placeholders into prompts (no runtime
  abstraction or partial mechanism); the extension seam is `--issue-tracker
  custom` + `SETUP_ISSUE_TRACKER.md`, which local-md can satisfy with three
  shell commands (list-as-JSON, view, close); init is fully non-interactive
  via flags; the public logging/RunResult/hooks surface suffices for the
  API-preserving wrapper. Doc references pinned to the v0.19.0 tag.
- [Grilling: lock the consumption channel and in-repo package layout](issues/04-consumption-channel-choice.md):
  public scoped npm package `@ylefoll/kastellan`, published from the Host;
  this repo becomes an npm workspace root with kastellan as a workspace
  package in its own subdirectory. Tarballs stay the documented fallback.
- [Grilling: the tracker interface — board data model + prompt partials](issues/05-tracker-interface.md):
  agent-facing half adopts upstream's custom-tracker seam (three shell
  commands, local-md as a CLI in the package); board-facing half freezes
  today's board data model as the v1 adapter contract; prompt wiring is
  init-time placeholder substitution, no runtime partial system.
- [Prototype: API-preserving instrumentation wrapper](issues/03-instrumentation-wrapper.md):
  accepted — `instrument(sandcastle, config)` with per-run `kastellan` judgment
  bag and result tag; roles widen to any string; bagless calls instrument
  under their run name; the completion-story quirk on overridden outcomes gets
  fixed. Prototype captured on branch `prototype/instrument-wrapper`.
- [Grilling: how instrumentation and tracker wiring get applied](issues/06-application-story.md):
  `kastellan init` is fully mechanical (upstream init + custom-tracker seam
  fill + config + version-pinned instrumentation swap; re-run init to upgrade
  the scaffold); the primary swap is a drop-in pre-instrumented module read
  from config, one import line; the Payload skill does swap + judgment bags +
  typecheck only.
- [Grilling: config schema](issues/07-config-schema.md):
  `.sandcastle/kastellan.json` (no `.kastellan/` dir — upstream anchors
  `.sandcastle/`); v1 keys: tracker{kind,root}, recorder, audit{enabled,commit},
  board{port}, optional paths; env overrides via a single `KASTELLAN_*` scheme
  replacing today's ad-hoc names; all five upstream templates supported at
  launch, planner family with curated bags.

**Destination reached 2026-12-08**: all seven tickets resolved, no fog
remains. Next: the user invokes `/to-spec` (decisions ledger:
[decisions.md](decisions.md), 1–26).

## Not yet specified

(empty — all fog graduated or resolved; see Decisions so far)

## Out of scope

- Public-grade polish, docs, and naming for strangers; extracting kastellan to
  its own repo or publishing it for an audience (decision 3: private, own
  projects only).
- Making the claude-config skill suite (`/to-tickets`, `/to-sandcastle`, …)
  tracker-agnostic (decision 5).
- Building the central serving API (MCP/REST) — standing direction only
  (decision 13).
- Executing this repo's migration onto kastellan — it is the spec's acceptance
  constraint, not a map ticket (decision 15).
