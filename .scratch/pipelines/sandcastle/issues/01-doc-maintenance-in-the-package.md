# 01: Doc maintenance in the package

**What to build:** Prefactor, no behaviour change for the running loop. The
doc-maintenance logic the present orchestrator keeps beside its entry
(doc-pass outcomes read from git facts, the retry wrapper, the Documenter
leg, the reconciler gate and its prompt arguments, the reconciler leg and the
backstop ticket) becomes part of the kastellan package source, exported so
the package's loop and handlers can use it. It is copied, not moved: the
original in the project's sandcastle directory is read by the loop that
builds this effort and must stay exactly as it is until the switch. The
existing doc-maintenance tests are retargeted at the package copy. The copy
differs from the original in two ways only, both for the state after the
switch: the backstop ticket is written at the stock publishing status with
no `Type:` line, and the doc-upkeep effort is located under the configured
tracker root. See the spec's "Where the code lives", "Doc maintenance" and
"Building it through the loop" decisions and user stories 48 and 66.

**Blocked by:** None (can start immediately)

**Status:** done

**Type:** task

- [ ] The package source holds the doc-maintenance logic and exports what the
      loop and the handlers need from it: outcome classification, the retry
      wrapper, the Documenter leg, the reconciler gate, the reconciler prompt
      arguments, the reconciler leg and the backstop ticket.
- [ ] Outcomes, retry counts, scope warnings, the gate and the two legs
      behave exactly as the original does.
- [ ] The backstop ticket is written with `Status: ready-for-agent` and
      without a `Type:` line, and is still committed on its own.
- [ ] The doc-upkeep effort is resolved under the configured tracker root;
      doc scope stays the project's context file plus its docs directory.
      Neither is configurable.
- [ ] The existing doc-maintenance tests import the package copy by path and
      pass, adjusted only for the two differences above. No test imports the
      original any more.
- [ ] Nothing in the project's sandcastle directory (`.sandcastle/`), the
      `/to-sandcastle` skill or the agent docs (`docs/agents/`) is added,
      edited or removed.
- [ ] The package typechecks strict and the full test suite passes.

## Comments

Completed by Sandcastle.
