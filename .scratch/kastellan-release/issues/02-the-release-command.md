# 02: The release command

**What to build:** One command cuts and pins a kastellan release, or stops
and leaves the tree as it found it. On a clean tree with a green suite it
bumps the version, names the release in the release notes, packs the
tarball into the releases directory, installs it so the pin and the
lockfile move, checks the install, and reports what to commit. It never
commits. At this stage the gate always runs the suite; reuse of a test
report comes with ticket 04, and the remaining refusals with ticket 03. See
the spec's "Shape", "Sequence", "Failure and interruption", "The gate
command", "Version and notes convention" and "What it replaces" decisions,
and user stories 1 to 12, 14, 16 to 19, 34, 41 to 61 (`../spec.md`).

**Blocked by:** None (can start immediately)

**Status:** done
**Labels:** Sandcastle

The command

- [ ] The root manifest has a release script entry taking one optional
      argument, the bump level (patch, minor, major; default minor). An
      unknown level stops with usage and its own exit code.
- [ ] The script works on the project in the current directory, lives with
      the package's other maintenance scripts, is plain Node with no new
      dependency, and is in neither the package's packed file set nor the
      Payload.
- [ ] A dirty working tree is refused before anything else, naming the
      dirty paths.
- [ ] The gate runs the project's standard test command, which the root
      manifest gains and which runs the existing suite runner. Its output
      is passed through. There is no option to skip it.
- [ ] A red gate stops the release with a non-zero exit and no file
      changed.
- [ ] On a green gate: the package version is bumped (no git tag); the
      release notes' "Unreleased" section becomes the section of the new
      version, or, when there is none, a section for the version is added
      above the previous release saying nothing was recorded, with a
      warning printed; the tarball is packed into the releases directory;
      the tarball is installed at the root, moving the pin and the
      lockfile.
- [ ] The result is verified: the installed package reports the new
      version; its shipped files are identical to the source's; the
      tarball's file list includes the release notes and every shipped
      prompt; the installed command line runs one harmless command
      successfully.
- [ ] The final report names the version, the tarball, the changed files,
      a suggested commit message and the way back. Exit 0. No commit, no
      tag, no push. Earlier tarballs are left in place.

Failure

- [ ] A failure or an interrupt after the first change restores every
      tracked file the script changed, removes the new tarball and, when
      the install had started, reinstalls from the restored lockfile. The
      message names the step that failed; exit is non-zero.

What it replaces, and the docs

- [ ] The old bump-and-pack manifest script is removed. The snapshot script
      and its entry stay unchanged.
- [ ] The pin how-to in the project instruction file is rewritten around
      the one command, then committing the tarball, the lockfile, both
      manifests and the release notes together. It keeps the statements
      that advancing the pin is a manual step between loop runs and never
      something the loop or a ticket does.
- [ ] The instruction file gains the ticket rule: never change the package
      version; record breaking changes to the entry's imports, the pipeline
      table format or the handler interface under "Unreleased" in the
      release notes. ADR 0013 is not edited.

Tests and limits

- [ ] Tests drive the script's command line in a fixture project in a temp
      directory: a git repository with its own identity, a tiny
      dependency-free package, release notes, a releases directory holding
      the tarball of the current version, and a root manifest that pins it
      and carries a test script. Real git, real pack and real install run
      there, with no network.
- [ ] Covered: a release at each level and at the default; a red gate with
      the tree unchanged; notes with and without an "Unreleased" section;
      a failure after the bump with everything restored and the new
      tarball gone; a dirty tree; an unknown level; that no commit is
      made.
- [ ] Checked against this repo's own files without running a release: the
      test script runs the suite runner, the release entry exists, the old
      entry is gone, and the release script is not in the package's packed
      file list.
- [ ] The suite never runs the real release against this repo, and the
      fixture's gate never calls this repo's suite.
- [ ] This ticket cuts and pins no release and does not change the package
      version. The first real run of the script is the maintainer's.
- [ ] The full suite passes.

## Comments

Completed by Sandcastle.
