# 10: Audit lines left uncommitted in the run copy survive the next refresh

**What to build:** Audit lines that a run wrote in the run copy but never
committed are not destroyed by the next run's refresh. A run can end without
its audit commit (the commit failed, or the process was killed before it);
the refresh then resets the run copy and the lines are lost without a word.
The in-place loop already covers this case: its dirty-tree guard commits a
leftover audit log at the next start. The run copy gets the equivalent: at
the next start, before the refresh, a leftover audit log is committed in the
run copy and then follows the existing path for stranded commits (spec,
"Start of a run", step 4 in `../spec.md`).

**Blocked by:** 09

**Status:** done
**Labels:** Sandcastle

- [ ] At the start of a run elsewhere, when the run copy's audit log has
      uncommitted changes (staged or not) and nothing else tracked is
      modified, the launcher commits it in the run copy before the refresh,
      with the message the in-place guard uses for a leftover log.
- [ ] That commit is then handled as stranded commits are today: pushed to
      the result branch, reported in the output, and the run ends in the
      same refusal until the user lands or discards.
- [ ] After the user lands, the audit lines are on the source branch and the
      next run starts normally.
- [ ] The commit is made under the identity ticket 09 gives the run copy; it
      succeeds with no global or system identity.
- [ ] When that commit cannot be made, the run is refused before the refresh
      with a message naming the run copy and the audit log; the lines are
      still there afterwards.
- [ ] Other uncommitted changes to tracked files in the run copy are
      discarded by the refresh as today; a leftover audit log beside them is
      still committed first, alone.
- [ ] A run copy with a clean audit log is refreshed with no extra output.

## Comments

- Done: `commitLeftoverAudit` in `kastellan/src/run-elsewhere.mts` commits a leftover audit log alone (identity copied first) before the stranded-commit rescue; a failed commit refuses naming the run copy and audit log. Two tests added in `tests/run-elsewhere.sh`.

Completed by Sandcastle.
