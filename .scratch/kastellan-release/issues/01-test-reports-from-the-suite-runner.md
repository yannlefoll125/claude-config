# 01: Test reports from the suite runner

**What to build:** Every completed run of the test suite leaves a record of
what ran and how it ended, however the run was started. The records form a
history, one per run, kept out of git. Nothing reads them yet; ticket 04
makes the release gate reuse them. See the spec's "Test report" decisions
and user stories 21 to 27 and 30 to 32 (`../spec.md`).

**Blocked by:** None (can start immediately)

**Status:** done
**Labels:** Sandcastle

- [ ] A completed run appends one record to a history file in the project
      the runner belongs to: a full run and a filtered run, a green run and
      a red run alike. Earlier records stay.
- [ ] A record holds: the commit at the start of the run and at its end;
      whether the working tree was clean at the start and at the end; the
      filter the run was started with (empty for a full run); the counts of
      passed and failed tests; the names of the failed tests; start and end
      time.
- [ ] The history is one record per line, in the style of the loop's audit
      log, at a fixed location that the ticket's notes name for ticket 04.
      The file is gitignored.
- [ ] An interrupted run writes no record.
- [ ] The runner's exit code and its summary line are the same as before.
      A record that cannot be written is reported on standard error and
      does not fail the run.
- [ ] Tests drive a copy of the runner in a small fixture git repository
      with its own tiny test files and read the record it leaves: a full
      green run; a full run with a failure (failed names recorded, exit
      code unchanged); a filtered run; a dirty tree; a commit made while
      the run is under way (start and end commits differ); two runs leaving
      two records. The fixture sets its own git identity and writes its
      history inside the fixture, never into this repo's history file.
- [ ] No release is cut or pinned and the package version is not changed.
- [ ] The full suite passes.

## Comments

Done (notes for ticket 04): `tests/run` appends one JSON line per completed run
to `.test-reports/history.jsonl` at the repo root (gitignored). Fields:
`schemaVersion`, `startCommit`, `endCommit`, `startClean`, `endClean` (booleans),
`filter` (empty for a full run), `passed`, `failed`, `failedNames`
(`"<file> <test>"`), `startedAt`, `endedAt` (UTC ISO). Interrupted runs (INT/TERM)
write nothing; a write failure warns on stderr only. Tests: `tests/test-report.sh`.

Completed by Sandcastle.
