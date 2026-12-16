# 11: A failed audit commit shows in the outcome report

**What to build:** When a run elsewhere ends with its audit lines not
committed, the outcome report says so. Today the loop logs the failed commit
in the middle of the output and the report that follows reads
`Outcome: complete` with nothing about it, so the user learns of it only by
reading the scroll-back. The report is the one place the user reads after a
run elsewhere; it names the problem and what happens to the lines.

Decision taken with this ticket: the outcome word does not change. A run
whose loop returned stays `complete`, and the process status is not made
non-zero by this alone; the audit log is a record of the run, not its work.

**Blocked by:** None (can start immediately)

**Status:** done
**Labels:** Sandcastle

- [ ] At the end of a run elsewhere, when the run copy's audit log still has
      uncommitted changes, the outcome report carries one more line saying
      that the audit log was not committed and where it is.
- [ ] The line is in both the printed report and the report file.
- [ ] The outcome word and the process status are what they would have been
      without the line.
- [ ] A run whose audit commit succeeded, or that wrote no audit lines, has
      no such line: the report is exactly as today.
- [ ] The line appears whatever the outcome (`complete`, `failed`,
      `interrupted`).
- [ ] An in-place run is unchanged: no report, the existing error message
      only.

## Comments

- Done: `outcomeReport` adds `Audit log not committed: <run>/.sandcastle/audit.jsonl (...)` when the run copy's audit log is still dirty; not a failure, so outcome word and exit status are unchanged. Tests: two new in tests/run-elsewhere.sh (FAKE_AUDIT in the driver).

Completed by Sandcastle.
