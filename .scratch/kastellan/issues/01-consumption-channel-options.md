# Research: consumption-channel options for a private kastellan package

Type: research
Status: resolved

## Question

How can the user's own projects consume kastellan, given it lives in a
subdirectory of the public claude-config repo and the audience is private
(own projects only — decision 3)? Compare at least:

- Publishing a scoped package to the public npm registry anyway.
- Git dependency — including the subdirectory problem (npm git deps install
  the repo root) and its workarounds: `prepare` scripts, gitpkg, git
  subtree/split, a committed dist branch.
- Committed or released `npm pack` tarball (`file:`/URL dependencies).
- Workspace / `file:` path dependency for same-machine installs.
- Private registries (Verdaccio, GitHub Packages) — and whether they are
  overkill here.

Facts needed per option: what install requires in a fresh Sandbox with no
credentials (CONTEXT.md: Sandboxes hold no credential; only the Host pushes),
upgrade ergonomics, lockfile behavior. End with a recommendation; the decision
itself is locked in ticket 04.

Write findings to `.scratch/kastellan/research/consumption-channels.md`.

## Answer

Full findings: [../research/consumption-channels.md](../research/consumption-channels.md)
(researched 2026-12-08 against npm docs, the GitHub npm-v12 changelog, pnpm
docs, GitHub Packages docs, Verdaccio docs).

The deciding fact is npm 12 (July 2026): `allow-git` and `allow-remote` now
default to `none`, and `prepare` scripts from git/file/link deps are blocked
by default — so git dependencies (and every subdirectory workaround: prepare
scripts, gitpkg, URL tarballs) require per-consumer `.npmrc`/`allowScripts`
opt-ins on top of their existing pain (npm git deps install the repo root;
only a dist branch via `git subtree split` solves that cleanly, at the cost
of tag discipline and SHA-pinned lockfiles without integrity). GitHub
Packages is disqualified outright: it requires a token to install even
*public* packages, which a credential-less Sandbox can never satisfy.
Verdaccio means operating a server to hide already-public source — overkill.
Committed `npm pack` tarballs (`file:` deps, `allow-file` unchanged) are the
only other zero-config channel, but upgrades are manual and blobs land in
consumer history. Workspace/`file:` path deps need a sibling checkout —
dev-mode only.

**Recommendation**: publish kastellan as a public scoped package on the npm
registry (`npm publish --access public` from the subdirectory, run on the
Host — the one credentialed place, matching the Host/Sandbox model). It is
the only channel that is anonymous and zero-config in a fresh Sandbox,
untouched by the npm 12 lockdown, semver-upgradable, and integrity-locked —
and it matches how consumers already pull `@ai-hero/sandcastle`. Decision 3
waives polish, not visibility; the source is already public. Runner-up if
npm publishing is vetoed: vendored `npm pack` tarballs via `file:`.
Decision locked in ticket 04.
