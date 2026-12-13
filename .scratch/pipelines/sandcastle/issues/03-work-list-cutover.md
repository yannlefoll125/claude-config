# 03: Cut over to the work list and the label gate

**What to build:** The loop works exactly the tickets kastellan says are
ready, and this repo releases tickets the way any kastellan project does.
This is one change on purpose: the orchestrator, the plan prompt, the
release skill and the docs must switch together, or the loop finds nothing
to work.

Requires the kastellan half merged
([`../../kastellan/spec.md`](../../kastellan/spec.md)): `listReady`, the
open-ticket query and `kastellan tracker release`.

Each cycle the orchestrator takes one snapshot through the kastellan
library: the **work list** (`listReady` for the selected pipelines) and the
open tickets. An empty work list ends the run cleanly without starting the
planner. Otherwise the planner receives the work list and the context set
(open tickets minus the work list) as prompt arguments, each ticket as its
path followed by its content, plus the selected pipeline names. The plan
prompt is rewritten: it no longer lists tickets itself or applies status and
type rules; it plans only work-list tickets, treats explicit blockers as
already applied, infers further dependencies among work-list tickets and
from context tickets, and its all-blocked fallback may override inferred
edges only. The orchestrator refuses a plan naming any id outside the
snapshot's work list: it names the id and stops the run with a non-zero
exit. Each planned ticket's type comes from its work-list entry and selects
its handler.

`/to-sandcastle` becomes a thin wrapper: it passes its arguments to
`kastellan tracker release`, relays the report, and invokes the commit skill
scoped to the tickets the report marks released, skipping the commit when
there are none; with no argument it relays the releasable listing and asks
which to release. Tickets are published at stock `ready-for-agent` and wait
for the label; the `Type: task` requirement is dropped. See the spec's
"Cycle" and "Release path cutover" decisions and user stories 12 to 22, 25
and 41 to 48; the rules come from `../../issues/03-planner-prefiltering.md`
and `../../issues/06-label-gate-migration.md`.

Dogfooding hazard: this ticket rewrites the plan prompt, which a running
loop reads on every cycle. Do not let a loop that reads its prompts from
this checkout build it; see the spec's Further Notes.

**Blocked by:** 02

**Status:** ready-for-human

**Type:** task

- [ ] A released, open, unblocked ticket of a selected pipeline is planned;
      an unreleased ticket, a ticket with an open explicit blocker, and a
      ticket of an unselected pipeline are not.
- [ ] An untyped released ticket is worked by the `task` pipeline.
- [ ] With an empty work list the run ends with exit code 0 and no planner
      run.
- [ ] The planner's prompt arguments carry the work list and the context
      set, both from the same snapshot; closed tickets appear in neither.
- [ ] The plan prompt contains no shell listing and no status or type rule;
      it still emits the same plan shape inside the same tag.
- [ ] A plan naming an id outside the work list stops the run with a
      non-zero exit and a message naming that id; no sandbox is created.
- [ ] `/to-sandcastle` edits no ticket itself: it runs the release command,
      relays its report, commits only the released tickets, and skips the
      commit when none was released. Its source and installed copy change in
      the same commit.
- [ ] The hand-written publishing-status rule, the tracker doc's publishing
      and AFK-loop sections, and the doc-maintenance doc describe: publish at
      `ready-for-agent`, release with the label, work by pipeline, close.
      The `Type: task` rule is removed. The release-commit rule stays.
- [ ] The Documenter and Reconciler prompts publish doc-upkeep tickets under
      the stock status, without the label.
- [ ] The agent docs define **work list**.
- [ ] Tests through the module's driver script cover the guard and the
      grouping of planned tickets by type; the entry seam covers the clean
      exit on an empty work list.
- [ ] The repo's strict typecheck, the skill lint and the full test suite
      pass.
