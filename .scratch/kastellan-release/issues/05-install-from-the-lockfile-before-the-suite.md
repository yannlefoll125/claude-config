# 05: The release installs from the lockfile before the suite runs

**What to build:** When the release command is about to run the suite, it
first reinstalls the project's dependencies from the lockfile with `npm ci`,
so the gate always tests on exactly what the lockfile says. When the gate is
reused, nothing is reinstalled. The release no longer refuses for a stale
install, and wherever the command reinstalls or tells the maintainer to
reinstall, it uses `npm ci`. The decisions are in `../decisions.md`; they
replace the spec's user story 38, the last pre-gate refusal of "Sequence"
step 2 and the "Stale-install check" note (`../spec.md`).

**Blocked by:** None (can start immediately)

**Status:** done
**Labels:** Sandcastle

- [ ] When no test report is reused, the release runs `npm ci` at the
      project root right before the suite, with its output passed through,
      and says in its own output that it does so. It runs after every
      pre-gate refusal has passed.
- [ ] When `npm ci` fails, the release is refused: the message names the
      failed command, the exit is non-zero, the suite does not run and the
      tree is unchanged.
- [ ] When the gate is reused, `npm ci` does not run.
- [ ] The refusal "the installed packages do not match the lockfile" and
      its check are gone. A release started on a stale install succeeds on
      both paths: with a suite run, and with a reused gate.
- [ ] The re-check after the gate is unchanged: the release is still
      refused when the commit moved or the tree is no longer clean, which
      also covers anything `npm ci` might have changed.
- [ ] After a failure or an interrupt once the install step has started,
      the rollback reinstalls with `npm ci` from the restored lockfile. The
      tree is clean afterwards and the installed package is the previously
      pinned version again.
- [ ] The final report's way back, and any other hint the command prints
      about reinstalling, name `npm ci` and no longer `npm install`.
      Installing the new tarball itself stays as it is: that step has to
      move the pin and the lockfile.
- [ ] The pin how-to in the project instruction file says that the release
      runs `npm ci` before a suite run and not before a reused gate, and
      names `npm ci` for falling back.
- [ ] Tests, in the release fixture project: the test of the stale-install
      refusal is replaced by one showing that a stale install is repaired
      before the suite runs; `npm ci` ran when the suite ran and did not
      run when the gate was reused; a failing `npm ci` refuses the release
      as described above; a rollback after a failed install step leaves the
      previously pinned package installed and the tree clean.
- [ ] There is still no option that skips the gate, and none that forces a
      fresh run.
- [ ] This ticket cuts and pins no release and does not change the package
      version.

## Comments

Completed by Sandcastle.
