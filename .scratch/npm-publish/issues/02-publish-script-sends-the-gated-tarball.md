# 02: A publish command sends the pinned release's tarball

**What to build:** `npm run kastellan:publish`, run by the user after a
release commit, publishes the current release to the npm registry: the gated
tarball of the version the root manifest pins, by path, and nothing else. It
refuses when the local state is not a committed release. This ticket is the
tracer: the local checks, the publish call and the report. The registry-side
checks and the dry run come in ticket 03.

Spec: `.scratch/npm-publish/spec.md` (Implementation Decisions: "Publish
script", "What it sends", checks 1 to 3, "Exit codes", "Interaction",
"Report"; Testing Decisions: seam 1). Decision record:
`docs/adr/0014-kastellan-releases-are-also-published-to-the-public-npm-registry.md`.

The script sits beside the release script and follows its conventions
(messages prefixed with the script's name, exit codes, never commits). It is
never run by the loop or an agent against the real registry: no test and no
verification step in this ticket may reach the registry or run the script
against this repo. Tests run it in a fixture project, the same fixture shape
as the release script's tests, with a stand-in `npm` first on `PATH` that
records the calls it receives.

**Blocked by:** None (can start immediately)

**Status:** done
**Labels:** Sandcastle

- [ ] The root manifest has a `kastellan:publish` script entry that starts the
      publish script.
- [ ] In a fixture with a clean tree and a committed tarball of the pinned
      version, the script calls `npm publish` with exactly that tarball's
      path, exits 0 and ends with one line naming the package, the version
      and the tarball path.
- [ ] The version published is the one the root manifest pins; the script
      takes no version argument.
- [ ] A dirty working tree is refused with a message listing the dirty paths.
- [ ] A package source version that differs from the pinned version is
      refused with a message naming both versions.
- [ ] A pinned tarball that is missing, untracked, or differs from the
      committed file is refused with a message naming the tarball.
- [ ] Every refusal exits 1, makes no `npm publish` call and leaves the tree
      as it was.
- [ ] An unknown argument stops with a usage line and exit 2, with no npm
      call.
- [ ] When `npm publish` itself fails, the script exits 1 and says the
      publish failed.
- [ ] The publish call inherits the terminal (so npm can prompt for a
      one-time password).
- [ ] The script makes no commit, tag or push.
- [ ] The publish script is not in the package's packed file list (checked
      the way the release script already is).
- [ ] The new tests pass with no network access.

## Comments

Completed by Sandcastle.
