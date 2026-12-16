# 04: A release points to the publish step

**What to build:** After cutting a release, the user is told that publishing
is the step after the commit, and the project instructions say who publishes.
The release script's closing report gains one line naming
`npm run kastellan:publish`; the script itself still never publishes. The
project instructions' section on the kastellan release pin describes the
release as two manual steps (cut and commit, then publish) and says that
publishing is the user's own step, never the loop's or an agent's.

Spec: `.scratch/npm-publish/spec.md` (Implementation Decisions: "Release
script", "Docs"). Decision record:
`docs/adr/0014-kastellan-releases-are-also-published-to-the-public-npm-registry.md`.

**Blocked by:** 02

**Status:** done
**Labels:** Sandcastle

- [ ] The release script's closing report, on a successful release, names the
      publish command as the step that follows the commit.
- [ ] The release script makes no call to `npm publish`, and a failed or
      refused release prints no such line.
- [ ] The release script's tests assert the new line on a successful release.
- [ ] The project instructions' kastellan release section states: each
      release is also published to the public npm registry with
      `npm run kastellan:publish`; it publishes the committed tarball of the
      pinned version; it is run by the user after the release commit, on the
      machine where releases are cut; the loop and agents never run it; this
      repo's pin stays a `file:` dependency. It points to ADR 0014.
- [ ] The root README's statement that there is no registry (about Install
      and Push) is left as it is.

## Comments

Completed by Sandcastle.
