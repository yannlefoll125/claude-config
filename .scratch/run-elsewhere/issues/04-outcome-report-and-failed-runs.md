# 04: Failed and interrupted runs still push, with an outcome report

**What to build:** However the loop ends in the run copy, the work it
committed leaves the copy and the user is told what the run did. The launcher
pushes the result whether the loop returned, threw or was interrupted, writes
and prints an outcome report, and passes the loop's result or error on. See
the spec's "The run", "End of a run" steps 1, 2 and 4 and user stories 14,
15, 28, 39 and 42 (`../spec.md`).

**Blocked by:** 01

**Status:** done
**Labels:** Sandcastle

- [ ] When the wrapped loop throws after committing, its commits are pushed
      to the result branch and landed as after a normal run, and the error is
      then rethrown so the process ends with a failure.
- [ ] When the process receives an interrupt signal during the loop, the
      commits made so far are pushed and the report is printed before the
      process ends.
- [ ] The outcome is `complete` when the loop returned, `failed` when it
      threw, `interrupted` after an interrupt signal.
- [ ] The outcome report gives: the outcome, the run directory, the commits
      the run added over the source tip it started from, the tickets whose
      status the run set to `done`, and the path of the logs in the run copy.
- [ ] The report is printed at the end of every run elsewhere and written to
      an untracked file in the run copy, replacing the previous run's.
- [ ] When the push fails, or the landing does not complete, the process ends
      with a non-zero status even though the loop succeeded, and the output
      says which step failed.
- [ ] An in-place run prints no report and writes no report file.

## Comments

Completed by Sandcastle.
