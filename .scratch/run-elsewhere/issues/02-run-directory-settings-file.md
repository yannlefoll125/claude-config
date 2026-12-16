# 02: Run directory from an ignored settings file

**What to build:** The user sets the run directory once per checkout, in a
git-ignored settings file beside the loop's configuration in the main repo,
instead of passing a flag or exporting a variable for every run. The same
file accepts the other kastellan environment overrides. One shared function
resolves the run-directory setting, so that the dashboard can use it later.
See the spec's "Run-directory setting" and user stories 29 to 33
(`../spec.md`).

**Blocked by:** 01

**Status:** done
**Labels:** Sandcastle

- [ ] A `KASTELLAN_RUN_DIR` line in `.sandcastle/.kastellan.env` in the main
      repo makes the loop run elsewhere with no flag and no exported variable.
- [ ] Precedence is: the `--run-dir` flag, then the process environment, then
      the settings file. A test covers each pair.
- [ ] Every `KASTELLAN_*` line of the file is loaded into the launcher's
      environment without overriding a variable that is already set, and
      reaches the wrapped loop, except `KASTELLAN_RUN_DIR`, which is removed
      before the loop starts.
- [ ] The settings file is never copied into the run copy.
- [ ] When the settings file is tracked by git, the launcher prints a warning
      that names the file and continues.
- [ ] An absent settings file is not an error: with no flag and no variable
      the loop runs in place.
- [ ] The run-directory setting is resolved by one function that the launcher
      uses and that other parts of the package can call.

## Comments

Completed by Sandcastle.
