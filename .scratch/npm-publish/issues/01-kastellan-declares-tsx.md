# 01: Kastellan brings its own tsx

**What to build:** Installing the kastellan package is enough to run its
command line. Today the package ships TypeScript source and runs through
`tsx` but does not declare it, so the README and the steps `kastellan init`
prints tell each consumer project to install `tsx` separately. After this
ticket the package declares `tsx` as a dependency and the set-up instructions
no longer ask for it.

Spec: `.scratch/npm-publish/spec.md` (Implementation Decisions: "`tsx`
dependency", "Docs", "Release notes"; Testing Decisions: seam 2).

The command line's shebang does not change. Verified 2026-12-16 with npm
11.17: a `tsx` declared by a package is hoisted, linked into the consumer
project's `.bin`, and found by the `npx tsx` shebang offline.

This ticket does not change the package version, the pin, the lockfile at the
repo root or anything under `releases/`.

**Blocked by:** None (can start immediately)

**Status:** done
**Labels:** Sandcastle

- [ ] `tsx` is in the kastellan package's `dependencies`, at the same version
      range the repo root uses.
- [ ] The package README's set-up section no longer lists `tsx` in the install
      line and says in one sentence that the package brings it.
- [ ] The steps `kastellan init` prints when it is done no longer contain a
      step that installs `tsx`; the remaining steps are renumbered and the
      tests of that output are updated.
- [ ] The release notes have an entry under "Unreleased", in the "Added"
      style of earlier releases, saying the package now depends on `tsx` and
      that it is not a breaking change.
- [ ] A check beside the existing package-manifest and pack-list checks fails
      when `tsx` is not in the kastellan package's `dependencies`.
- [ ] The typecheck of the package and the tests covering the changed files
      pass.

## Comments

Completed by Sandcastle.
