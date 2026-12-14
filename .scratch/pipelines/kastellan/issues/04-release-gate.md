# 04: Release gate: `tracker release` and `unrelease`

**What to build:** Kastellan owns the release gate. A ticket is **released**
when it carries the gate label on a `Labels:` line (read like `Status:`,
comma-separated, label text keeping its case, the gate label matched
case-insensitively). The label name is the new `tracker.label` config key,
default `Sandcastle`; an empty string means the tracker is ungated.

`kastellan tracker release [targets...] [--json]` adds the label. A target is
an effort slug relative to the tracker root, an effort directory path, or a
ticket file path; several may be given; an effort covers only its own
`issues/` directory, never its sub-efforts. A ticket is labelled when it is
open and its effective type is one of the pipeline names; `Status:` is
otherwise ignored, and blocked tickets are labelled. With no target the
command lists each effort with its count of releasable tickets and changes
nothing. `kastellan tracker unrelease <targets...> [--json]` takes the same
targets and removes the label from every ticket carrying it, whatever its
type or status. In ungated mode both commands refuse. See the spec's "CLI"
and "Configuration" decisions and user stories 1 to 24; the rules come from
the release command rules answer (`../../issues/08-release-command-rules.md`).

**Blocked by:** 03

**Status:** done

**Type:** task

- [ ] Releasing a ticket path labels that ticket; releasing an effort (by
      slug or by directory path) labels every eligible ticket in its own
      `issues/` directory and none in a sub-effort's.
- [ ] Each ticket gets one outcome: `released`, `already-released`, `closed`
      (status `done`, `resolved` or `wontfix`), or `skipped` with a reason
      (type not handled by any pipeline, or no type). A ticket of an
      unhandled type is skipped even when named by path.
- [ ] A ticket with any open status, including `needs-triage` and
      `needs-info`, is released; a blocked ticket is released.
- [ ] The text report has one line per ticket with outcome, ticket path,
      status and a note, then a count line; the note marks a blocked ticket
      and names its blockers that are not themselves released.
- [ ] `--json` prints the same entries as a JSON array.
- [ ] With no target, release prints each effort with its count of
      releasable tickets (open, pipeline type, not yet labelled) and writes
      nothing.
- [ ] Writing the label: appended to an existing `Labels:` line; otherwise a
      `Labels:` line is inserted directly after the `Status:` line in the
      same style (bold or plain), or after the title when there is no
      `Status:` line. Nothing else in the file changes, and other labels are
      preserved.
- [ ] `unrelease` removes the gate label with outcomes `unreleased` and
      `not-released`, keeps other labels, and removes the `Labels:` line when
      the gate label was the only one.
- [ ] Exit code is 0 when nothing changed and non-zero only when a target
      does not exist, with a message naming it.
- [ ] `tracker.label` renames the gate label; when it is an empty string both
      commands exit non-zero with a message saying the tracker is ungated
      and every open ticket of a pipeline type is already plannable.
- [ ] A label written in a different case than the configured name counts as
      the gate label.
- [ ] Tests at the CLI seam (fixture tracker tree, asserting on stdout, exit
      code and the resulting files) cover every outcome, effort scope versus
      sub-efforts, several targets, bold and plain `Status:` styles, an
      existing `Labels:` line, last-label removal, the bare listing,
      `--json`, the missing-target exit, the renamed label and the ungated
      refusal; the driver-script seam covers the new config key.
- [ ] The package typechecks strict and the full test suite passes.

## Comments

Completed by Sandcastle.
