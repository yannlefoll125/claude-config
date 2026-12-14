# 03: Effective type and `kastellan pipelines`

**What to build:** Kastellan understands ticket types and knows which
pipelines a project defines. A ticket's **effective type** is its `Type:`
line read the way `Status:` is read (bold markers and surrounding whitespace
stripped) and lowercased, with no alias map; a ticket with no `Type:` line
gets the value of the new `tracker.untyped` config key, default `task`. An
empty `tracker.untyped` means such a ticket has no type. The new command
`kastellan pipelines [file]` prints the pipeline names one per line: the keys
under `pipelines:` in the pipeline table (default location
`.sandcastle/pipelines.yaml`, or the path given). A missing file prints
exactly `task`; a file that exists but cannot be parsed, or has no
`pipelines` object, is an error, never a fallback. Kastellan reads only the
key names. The same answer is available as a library query exported from the
package entry point. Dashboard cards and `kastellan tracker list` entries
carry the effective type. See the spec's "Ticket reading", "Library queries"
and "Configuration" decisions and user stories 29 to 32, 38 to 41 and 51.

**Blocked by:** 02

**Status:** done

**Type:** task

- [ ] `**Type:** Documentation`, `Type: documentation` and
      `Type:  DOCUMENTATION ` all yield the type `documentation`.
- [ ] A ticket with no `Type:` line has type `task` by default, the value of
      `tracker.untyped` when set, and no type when that key is an empty
      string.
- [ ] `tracker.untyped` follows the config loader's rules (default, file,
      environment override).
- [ ] `kastellan pipelines` prints the table's keys one per line; with no
      table it prints exactly `task`; with a path argument it reads that
      file.
- [ ] An unparseable table, or one without a `pipelines` object, exits
      non-zero with a message naming the file.
- [ ] The pipeline-names query is exported from the package entry point and
      returns the same set the command prints.
- [ ] `kastellan tracker list` entries carry `type` as the effective type
      (the list's meaning is otherwise unchanged in this ticket).
- [ ] Dashboard cards carry the effective type, so the type badge shows the
      same text for `**Type:** Task` and `Type: task`.
- [ ] A YAML parser is added as the package's runtime dependency for reading
      the table.
- [ ] Tests at the CLI seam cover normalization, the untyped default and its
      empty value, and `pipelines` with a table present, missing,
      unparseable and at a custom path; the dashboard server seam covers the
      normalized type on cards; the driver-script seam covers the new config
      key and the library query.
- [ ] The package typechecks strict and the full test suite passes.

## Comments

Completed by Sandcastle.
