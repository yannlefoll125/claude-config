# 02: The cap can be set per machine and per run

**What to build:** A user with machines of different capacity sets the cap
without editing a tracked file. The loop takes the cap from the first of: the
`--max-parallel` flag on its command line, the `KASTELLAN_MAX_PARALLEL`
environment variable, the thin entry's option. A `KASTELLAN_MAX_PARALLEL=`
line in the settings file (`.sandcastle/.kastellan.env`) works through the
run-elsewhere launcher, which already loads that file's `KASTELLAN_*` lines
into the environment without overriding a set variable; the loop itself does
not read the file. The start line and the refusal message name the source
that won.

Spec: `.scratch/parallel-cap/spec.md` (Implementation Decisions: "Resolution",
"The flag", "Validation"; Testing Decisions). Decisions:
`.scratch/parallel-cap/decisions.md` (Q6, Q8).

**Blocked by:** 01

**Status:** done
**Labels:** Sandcastle

- [ ] The flag wins over the variable, and the variable wins over the thin
      entry's option; each case is proven by the source stated in the start
      line.
- [ ] The flag works in both forms (`--max-parallel 2` and
      `--max-parallel=2`) and together with the pipeline selection flag and
      the launcher's run-directory flag, without disturbing either.
- [ ] With the flag or the variable set and no option in the thin entry, the
      cap is in force.
- [ ] A bad value from the flag or the variable (`0`, `-1`, `2.5`, `abc`, an
      empty string, a flag with no value) makes the loop refuse to start
      before the planner runs, with a message stating the value and naming
      the flag or the variable as its source.
- [ ] Only the winning source is validated: a bad value in the thin entry's
      option does not refuse a run whose flag carries a valid cap.
- [ ] The loop does not read the settings file. No new test covers the
      settings-file leg: the run-elsewhere tests already cover that the
      file's lines reach the loop's environment and that a set variable wins.
- [ ] These behaviours are tested through the loop's start function with the
      scripted fake Sandcastle, beside the tests of ticket 01.
- [ ] The package README describes the flag, the variable, the settings-file
      line and the order of precedence, and says that a thin entry which does
      not wrap the loop in the launcher gets no settings-file support.
- [ ] The release notes list the flag and the variable under "Unreleased".
      The package version is not changed.

## Comments

Completed by Sandcastle.
