# Grilling: the tracker interface — board data model + prompt partials

Type: grilling
Status: resolved
Blocked by: 02

## Question

Pin the tracker interface (decision 12: a tracker = code adapter + agent-facing
prompt fragment, shipped together):

- Is today's board data model (lanes/cards/columns; `Status:`/`Type:`/
  `Blocked by:` parsing in `board/server.mts`) the frozen v1 contract an
  adapter must produce, or does it change shape first?
- What are the named prompt partials a tracker ships (plan / implement /
  merge conventions), and how do they reach template prompts: placeholder,
  include mechanism, or `promptArgs`?
- Should the interface align with upstream's `--issue-tracker` model, per
  ticket 02's findings — i.e. is local-md a kastellan-only concept or an
  upstream-shaped tracker?

HITL — grilling + domain-modeling.

## Answer

Grilled 2026-12-08, on ticket 02's findings. The tracker interface has two
halves (decision 12), now pinned:

- **Agent-facing half**: upstream's `--issue-tracker custom` seam, adopted
  as-is — a tracker is three shell commands (list-open-tasks-as-JSON,
  view <id>, close <id>) substituted into prompts at init. Local-md implements
  them as a small CLI shipped in the kastellan package (reading this repo's
  `.scratch` conventions; `close` writes `Status: done` + closing comment).
  The list command's JSON carries what the planner needs beyond ids — status
  and `Blocked by:` edges — exact JSON shape is spec detail.
- **Board-facing half**: today's board data model (lanes/cards/columns,
  Status/Type/Blocked-by parsing, counts, activity, spec/map ref) is frozen as
  the v1 adapter contract; evolve by versioning only when a tracker can't
  express something.
- **Prompt wiring**: init-time placeholder substitution, upstream's own
  mechanism — kastellan builds no runtime include/partial system; re-running
  init (or the skill) refreshes prompts.
