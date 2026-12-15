# 01: The suite runner shows progress on each line

**What to build:** Every result line printed by the suite runner (`npm
test`) starts with a counter `[N/TOTAL]`, so that someone watching a long run
can see how far along it is. Today the lines carry only `ok` or `FAIL`, the
test file and the test name, and the only way to judge progress is to know
the suite by heart.

Example of the new output:

```
[ 43/301] ok   kastellan test_dropin_full_cycle_matches_instrument_with_env_variant
[ 44/301] FAIL kastellan test_x
     | <captured output of the failing test>
...
300 passed, 1 failed
```

**Blocked by:** None (can start immediately)

**Status:** done
**Labels:** Sandcastle

- [ ] Each result line starts with `[N/TOTAL] `, followed by the line as it
      is today (`ok` or `FAIL`, the test file, the test name).
- [ ] TOTAL is the number of tests this run will execute, counted before the
      first test starts. With a name filter it is the number of tests that
      match the filter.
- [ ] N counts from 1 in execution order and equals TOTAL on the last line.
      It counts passed and failed tests alike.
- [ ] N is right-aligned to the width of TOTAL, so the result lines stay in
      columns for the whole run.
- [ ] The captured output shown under a failing test, the final
      `N passed, M failed` line and the exit status are unchanged.
- [ ] A run in which no test matches the filter prints no result line and
      behaves as it does today.
- [ ] The order in which tests run is unchanged.
- [ ] The test report written at the end of a run (its fields and values) is
      unchanged, so the release gate keeps reading it as before.
- [ ] The runner's existing output tests are updated to the new format, and
      new tests cover: a filtered run shows the filtered total; the counter
      is padded when the total has more digits than N; a failing test still
      advances the counter.

## Comments

Completed by Sandcastle.
