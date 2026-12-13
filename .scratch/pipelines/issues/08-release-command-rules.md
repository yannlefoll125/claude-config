# Release command rules

Type: grilling

## Question

`kastellan tracker release <effort or ticket>` adds the `Sandcastle` label and
is the manual gate (planner pre-filtering answer, item 10); `/to-sandcastle`
becomes a thin wrapper over it (label-gate migration answer, item 1), so every
rule the skill enforces today must either move into the CLI or be dropped.
Decide what the command does:

- Given an effort, which tickets does it label: every open ticket, or only
  those whose type a pipeline handles (wayfinder research/prototype/grilling
  tickets share `issues/` directories)?
- Does it look at `Status:` at all beyond closed tickets (today's skill flags
  `needs-triage`/`needs-info`), given kastellan is meant to be independent of
  the triage vocabulary?
- Blocked tickets: label them anyway (today's rule: the gate decides scope,
  the planner enforces blocking)?
- With no argument: list what is releasable, or refuse?
- Is there an inverse (`unrelease`), and what does the report look like so
  the wrapper can relay it?
- Sub-efforts: does an umbrella path leave its sub-efforts untouched, as
  today?
