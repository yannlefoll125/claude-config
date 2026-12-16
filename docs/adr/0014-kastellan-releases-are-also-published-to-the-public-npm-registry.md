---
status: accepted
---

# Kastellan releases are also published to the public npm registry

Supersedes one point of [ADR-0013](./0013-the-loop-runs-a-pinned-kastellan-release.md): its
rejection of "publishing to a registry". The rest of ADR-0013 stands.

ADR-0013 rejected a registry because the package had one consumer, this repo. The package
is now meant for other projects, and a project that is not this repo has no `releases/`
directory to pin: it would have to copy a tarball by hand for every release. So each
release is also published as `@ylefoll/kastellan` on the public npm registry, where any
project and any Sandbox can install it with no credential.

- **Public, not private.** A private package needs a read token wherever it is installed,
  which would put a credential in every Sandbox
  ([ADR-0008](./0008-no-credential-in-the-sandbox.md)). The source and the tarballs are
  already in this public repository, so private would hide nothing.
- **The registry gets the gated tarball.** What is published is the file committed under
  `releases/`, the one the release gate tested and this repo pins, never a fresh pack of
  `kastellan/`.
- **Publishing is the user's own step, on the Host, after the release commit.** The release
  script, the loop and agents never publish. The npm credential lives only on the Host,
  and a published version number can never be reused, so only a committed release is
  published.
- **This repo keeps its `file:` pin.** The loop here still runs the tarball in `releases/`,
  so ADR-0013's protection and an offline `npm ci` are unchanged. The registry serves other
  projects only.
- **The package ships TypeScript source and depends on `tsx`.** Node refuses to strip
  types under `node_modules`, so the command line and the entry run through `tsx`; the
  package declares it instead of leaving each project to install it. A compiled build is
  not ruled out later.

## Consequences

- The first published version is the first release that declares `tsx`. Releases 0.3.0 to
  0.9.0 stay unpublished; their tarballs remain in `releases/` as this repo's fallback.
- A release is now two manual steps: cut and commit, then publish. A release that is
  committed but not published is invisible to other projects until the second step runs.
- A bad published version cannot be replaced, only followed by a new release (npm allows
  unpublishing for 72 hours, and never reuse of the number).

## Considered and rejected

- **Private on npm or GitHub Packages.** Both need a token to install.
- **Publishing from the release script.** It would publish before the commit exists and
  need the npm login wherever the gate runs.
- **Publishing from CI on a tag.** Adds a workflow, a tagging convention and a token or
  trusted-publisher set-up for one command the user runs after each release.
- **Switching this repo to the registry version.** Makes the loop's start depend on the
  network and gives up the fallback of reverting one commit.
