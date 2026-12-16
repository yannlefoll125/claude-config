# 02: Run the suite elsewhere and import its report

**What to build:** A user types one command in the main repo, working name
`npm run test:elsewhere`, to run the test suite in the run copy at the last
commit. The output streams as for an in-place run, and the report line of
that run is appended to the main repo's test report history, marked with the
run directory it ran in. With no run directory set the command runs the suite
in place. `npm test` itself is unchanged. The command reaches kastellan
through the source, as the dashboard script does. See the spec's "This repo:
the standalone suite-elsewhere command" and "Source, not pinned release", and
user stories 1 to 12 (`../spec.md`).

**Blocked by:** 01

**Status:** done
**Labels:** Sandcastle

- [ ] With a run directory set and a clean main repo, the command runs the
      suite in the run copy through `kastellan run exec` and shows its output
      live.
- [ ] It accepts the suite runner's optional name filter and passes it on.
- [ ] Its exit status is the suite's.
- [ ] With uncommitted changes in the main repo it refuses before anything
      runs; the message says the suite elsewhere only tests commits: commit
      first, or run the suite in place.
- [ ] With no run directory set it runs the suite in place, exactly as
      `npm test`, and imports nothing.
- [ ] After a completed run elsewhere, every report line that run appended to
      the run copy's history is appended to the main repo's history with one
      added field holding the absolute run directory. This holds for a green
      run, a red run and a filtered run.
- [ ] Lines that were already in the run copy's history before the run are
      not imported again.
- [ ] After an interrupted run nothing is imported.
- [ ] When `kastellan run exec` did not run the suite, its message and its
      reserved status are passed on and nothing is imported.
- [ ] The report line keeps its schema version; a line without the added
      field is still valid and still read as before.
- [ ] `npm test` still runs in place on the working tree.
- [ ] Tests run where the suite runner's reports are tested today, in a
      fixture repository with a copy of the runner and a tiny test file. They
      never touch this repo's real history.

## Comments

Done: `scripts/test-elsewhere` (`npm run test:elsewhere [filter]`) reaches kastellan through the source (tsx). No run dir: `exec tests/run`. Else refuses on a dirty tree, runs `kastellan run exec -- tests/run`, imports the lines added to the run copy's history with a `runDir` field (skipped for status 125 and >=128). Tests: `tests/test-report.sh` `test_elsewhere_*` (7). `npm test` unchanged.

Completed by Sandcastle.
