# Release command rules

Type: grilling
Status: resolved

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

## Answer

Resolved 2026-12-13 via a one-by-one grilling walk. All rules live in the
CLI; `/to-sandcastle` only relays the report and commits.

1. **Scope**: release labels open tickets whose effective type is a table key
   (the `kastellan pipelines` set; untyped counts as `task`). Tickets of any
   other type are skipped and reported, including one named by explicit
   path, so a label always means "plannable". Wayfinder tickets are never
   labelled.
2. **Status**: beyond skipping closed tickets (`done`, `resolved`,
   `wontfix`), release ignores `Status:`. The report prints each ticket's
   status so a `needs-info` ticket going through is visible. Kastellan knows
   no triage vocabulary; today's `needs-triage`/`needs-info` refusal is
   dropped.
3. **Blocked tickets**: labelled anyway. The label decides scope;
   `listReady` keeps the ticket off the work list until its blockers close.
   The report marks it blocked and names blockers that are not themselves
   released.
4. **No argument**: prints each effort with its count of releasable tickets
   (open, pipeline type, not yet labelled), changes nothing, exits 0. The
   wrapper relays the list and asks which to release.
5. **Inverse**: `kastellan tracker unrelease <effort or ticket>` takes the
   same targets and removes the label from every ticket carrying it,
   whatever its type; it drops the `Labels:` line when that was the only
   label. Same report shape.
6. **Report**: one text line per target,
   `<outcome>  <ticket path>  <status>  <note>`, with outcomes `released`,
   `already-released`, `closed`, `skipped` (with reason), then a count line.
   `--json` prints the same entries as an array. Exit 0 even when nothing
   changed; non-zero only for a target that does not exist.
7. **Targets**: an effort slug (relative to the tracker root), an effort
   directory path, or ticket file paths; several may be given. An effort
   covers only its own `issues/` directory: an umbrella leaves its
   sub-efforts untouched and each is released by its own path.
8. **Ungated mode** (label config set to none): `release` and `unrelease`
   exit non-zero with a message saying the tracker is ungated and every open
   ticket of a pipeline type is already plannable.

Rejected: labelling every open ticket (inert labels on wayfinder tickets); a
configurable status hold list; refusing blocked tickets (an effort would need
repeated releases); releasing everything when called bare; `release --undo`;
recursion into sub-efforts, by default or by flag; a silent no-op in ungated
mode.

Consequence for the spec (inference, not separately grilled): the wrapper
uses the report's `released` entries to scope its commit and skips the commit
when there are none.
