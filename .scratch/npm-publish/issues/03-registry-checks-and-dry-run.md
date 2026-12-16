# 03: The publish command checks the registry first and can rehearse

**What to build:** Before sending anything, `npm run kastellan:publish` asks
the registry two questions and refuses on a bad answer: is the user logged in,
and is this version already published. A `--dry-run` flag runs every check and
then a dry run of the same publish, so the user can rehearse a step that
cannot be undone.

Spec: `.scratch/npm-publish/spec.md` (Implementation Decisions: checks 4 and
5, "Dry run", "Exit codes"; Testing Decisions: seam 1).

The two registry checks run after the three local checks of ticket 02, in the
spec's order. As in ticket 02, tests use a stand-in `npm` on `PATH` that
answers the login and version queries from the test's settings; nothing
reaches the registry.

**Blocked by:** 02

**Status:** done
**Labels:** Sandcastle

- [ ] When the login query fails, the script refuses with a message that
      names `npm login`.
- [ ] When the registry reports the pinned version as existing, the script
      refuses with a message saying that version is already published.
- [ ] When the registry answers "not found" for the version, or for the whole
      package (never published), the script goes on to publish.
- [ ] Any other failure of the version query (network error, registry error)
      is a refusal that says the registry could not be asked; it is never
      treated as "not published".
- [ ] Each refusal exits 1, makes no `npm publish` call and leaves the tree
      as it was.
- [ ] A local refusal from ticket 02 (for example a dirty tree) happens
      before any registry query is made.
- [ ] `--dry-run` runs all five checks, then calls `npm publish` for the same
      tarball as a dry run, exits 0 and says nothing was published.
- [ ] With `--dry-run`, no non-dry-run `npm publish` call is made.
- [ ] `--dry-run` is the only accepted argument; anything else still exits 2.
- [ ] The new tests pass with no network access.

## Comments

Completed by Sandcastle.
