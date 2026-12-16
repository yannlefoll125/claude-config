# The release installs from the lockfile — decisions

Walk of 2026-12-16, after the 0.6.0 release. Request: "kastellan:release
should run npm ci". The user's reasoning: dependencies are refreshed before
anything is built or tested on them.

These decisions replace three parts of `spec.md`: user story 38, the last
pre-gate refusal in "Sequence" step 2, and the "Stale-install check" note
("checked with the package manager's own listing, not by reinstalling").

1. **When `npm ci` runs**: always, right before the suite, but only when the
   suite actually runs. A reused gate (a full green report of the current
   commit) runs no `npm ci`: the report was produced on whatever was
   installed then, so a reinstall would refresh dependencies for nothing.
   - Background: the package ships its source as is, so packing uses no
     installed dependency. Dependencies matter to the suite and to the
     verify step's check of the installed command.
2. **The stale-install refusal** (`npm ls --all`, "the installed packages do
   not match the lockfile"): dropped entirely, on both paths. When the suite
   runs, `npm ci` makes it moot. When the gate is reused, the tarball
   install brings the installed packages in line with the lockfile and the
   verify step still checks the result. A failing `npm ci` is the refusal
   that remains.
3. **Rollback**: the reinstall after a failed or interrupted install step
   uses `npm ci` instead of `npm install`. It installs exactly the restored
   lockfile and cannot rewrite it.
4. **Messages**: the printed way back and the other hints name `npm ci`
   instead of `npm install`.
5. **Granularity**: one ticket, `issues/05`.
