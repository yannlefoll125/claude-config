# Research: consumption channels for kastellan

Resolves `.scratch/kastellan/issues/01-consumption-channel-options.md`.
Researched 2026-12-08 against primary sources (npm CLI docs, GitHub changelog,
pnpm docs, GitHub Packages docs, Verdaccio docs). Decision itself is locked in
ticket 04.

## Constraints recap

- kastellan lives in a **subdirectory of the public claude-config repo**
  (decision 2); audience is **private — the user's own projects** (decision 3).
- Consuming projects install in a **fresh Sandbox holding no credential of any
  kind**; only the Host holds the git (and any publish) credential
  (CONTEXT.md: Host/Sandbox). So install must work **anonymously**.
- Consumers already pull `@ai-hero/sandcastle` from the public npm registry
  (decision 4), so anonymous registry access is already assumed.

## The landscape shifted: npm 12 (July 2026) blocks "exotic" sources by default

This dominates the comparison. Per GitHub's npm v12 breaking-changes
announcement ([changelog, 2026-06-24](https://github.blog/changelog/2026-06-24-upcoming-breaking-changes-for-npm-v12/))
and the [npm v12 config docs](https://docs.npmjs.com/cli/v12/using-npm/config):

- **`allow-git` defaults to `none`** — "will no longer resolve Git
  dependencies (direct or transitive) unless explicitly allowed via
  `--allow-git`". Values `none|root|all`; opt-in "per project (in `.npmrc`)
  or per command". A committed project `.npmrc` with `allow-git=root` works,
  but every consuming project must carry it.
- **`allow-remote` defaults to `none`** — remote URL tarball dependencies
  (e.g. GitHub release assets, gitpkg URLs) no longer resolve without the same
  per-project opt-in.
- **`allowScripts` defaults to off** — and explicitly: "`prepare` scripts from
  git, file, and link dependencies are blocked the same way". This breaks the
  classic prepare-script build-on-install workaround unless the dep is
  allowlisted in the consumer's `package.json` (`allowScripts` field).
- **`allow-file` and `allow-directory` defaults are unchanged** (`all`) —
  local tarballs and local directories keep working with zero config.

So on stock current npm, the only channels that install with **zero
per-consumer configuration** are the public registry and local `file:`
sources.

## Options

### 1. Public scoped package on the npm registry (`@scope/kastellan`)

- **Mechanics**: `npm publish --access public` from the package subdirectory
  (scoped packages default to private/restricted, so the flag is required);
  publishing needs an npm account plus 2FA or a granular access token with
  2FA bypass ([npm docs: scoped public packages](https://docs.npmjs.com/creating-and-publishing-scoped-public-packages)).
  All of that lives on the **Host** — exactly where CONTEXT.md already puts
  the credentialed push step. Living in a subdirectory is a non-issue: `npm
  publish` runs from the package dir; the monorepo location can be declared as
  metadata via `repository.directory`
  ([npm RFC 0010, implemented](https://github.com/npm/rfcs/blob/latest/implemented/0010-monorepo-subdirectory-declaration.md)).
- **Fresh Sandbox, no credentials**: plain `npm install @scope/kastellan`.
  Anonymous, zero config, unaffected by every npm 12 default. Identical to how
  `@ai-hero/sandcastle` is already consumed.
- **Upgrade ergonomics**: best in class — semver ranges, `npm update`,
  `npm outdated`, `npm install @scope/kastellan@latest`.
- **Lockfile**: normal registry entry — `resolved` tarball URL + `integrity`
  sha512 ([package-lock.json docs](https://docs.npmjs.com/cli/v11/configuring-npm/package-lock-json)).
  Reproducible `npm ci`.
- **Cost**: the package name and code are world-visible — but the source repo
  is already public, and decision 3 only waives public-grade *polish*, it
  doesn't demand secrecy. Publishing is an extra Host-side release step per
  version.

### 2. Git dependency on the claude-config repo

- **The subdirectory problem**: npm git deps install the **repo root**; there
  is no official subdirectory syntax — a years-old open request
  ([npm/npm#2974](https://github.com/npm/npm/issues/2974)), never implemented.
  The [package.json docs](https://docs.npmjs.com/cli/v11/configuring-npm/package-json)
  only know `repository.directory` as metadata. (pnpm *does* support
  `repo#path:/sub/dir` natively — [pnpm package sources](https://pnpm.io/package-sources) —
  but that binds the channel to pnpm-only consumers.)
- **Workarounds**:
  - *`prepare` script at repo root* that builds/hoists the subpackage: npm
    clones to a temp dir, installs devDependencies, runs `prepare`, packs
    ([npm scripts docs](https://docs.npmjs.com/cli/v11/using-npm/scripts)) —
    but npm 12 **blocks `prepare` from git deps by default**, so each consumer
    must allowlist it *and* set `allow-git`. Also makes the whole claude-config
    repo npm-installable, polluting its root `package.json` with kastellan
    build machinery.
  - *gitpkg* ([gitpkg.vercel.app](https://gitpkg.vercel.app/)): a third-party
    web service that serves a subfolder as a tarball URL — now doubly blocked
    (`allow-remote=none`) and adds an unaccountable third party to the supply
    chain. Rejected.
  - *`git subtree split` / committed dist branch*: Host-side script publishes
    the built subpackage to a branch (e.g. `kastellan-dist`) whose root *is*
    the package; consumers depend on
    `git+https://github.com/<user>/claude-config.git#kastellan-dist` or a
    `#semver:` tag. This cleanly solves the subdirectory problem with no
    third parties and anonymous https clone — but still needs `allow-git` in
    every consumer, plus dist-branch hygiene (tags per release for semver).
- **Fresh Sandbox**: anonymous `git clone` over https of a public repo needs
  no credential, but needs `git` present and the per-project `allow-git`
  opt-in; with any build step, also an `allowScripts` entry.
- **Upgrade ergonomics**: mediocre. Branch refs pin to a commit SHA in the
  lockfile and need `npm update` to re-resolve; real ranges require
  `#semver:` against git *tags* — tag discipline on a dist branch.
- **Lockfile**: `resolved` is "the full git url with commit sha"; no registry
  integrity ([package-lock docs](https://docs.npmjs.com/cli/v11/configuring-npm/package-lock-json)).
  Reproducible, but the npm security rationale for blocking git deps (a git
  dep's `.npmrc` overriding the git executable) is why npm now treats this
  class as risky.

### 3. Committed / released `npm pack` tarball

Two sub-variants with very different fates:

- **URL tarball (GitHub release asset)**: anonymous download, but
  `allow-remote=none` blocks it by default in npm 12 — per-consumer `.npmrc`
  opt-in again. No semver resolution (a URL is one artifact).
- **Committed tarball, `file:` dep**: Host runs `npm pack` and commits
  `vendor/kastellan-x.y.z.tgz` into *each consuming repo* (or the consumer
  vendors it some other way). `allow-file` default is unchanged (`all`), so a
  fresh Sandbox installs with **zero config and zero network beyond the repo
  checkout itself**. Lockfile records the path + tarball `integrity`.
  - *Gotchas*: upgrades are manual (copy new tarball, edit `package.json`
    path, reinstall); binary blobs accrete in consumer git history; replacing
    a tarball in place with the same filename trips the recorded `integrity`
    (npm treats mismatches as errors/cache misses — see
    [pacote/EINTEGRITY behavior](https://classic.yarnpkg.com/en/package/pacote)
    and npm cache self-healing notes in
    [npm-cache docs](https://docs.npmjs.com/cli/v7/commands/npm-cache)), so
    the version-in-filename discipline is mandatory.

### 4. Workspace / `file:` path dependency (same machine)

- Points at a live checkout of claude-config next to the consumer. npm
  records it as a link; "If this is present, no other fields are specified"
  in the lockfile ([package-lock docs](https://docs.npmjs.com/cli/v11/configuring-npm/package-lock-json));
  the [package.json docs](https://docs.npmjs.com/cli/v11/configuring-npm/package-json)
  warn local-path deps are for "local offline development" and don't get their
  own deps installed on plain path linking.
- **Fresh Sandbox**: fails the constraint structurally — the Sandbox would
  need a sibling checkout of claude-config at a known relative path, and the
  lockfile hard-codes that path, breaking any consumer cloned elsewhere.
  Fine as a *development* mode on the Host while hacking on kastellan itself;
  not a distribution channel.

### 5. Private registries

- **GitHub Packages npm registry**: disqualified outright — "You need an
  access token to publish, install, and delete private, internal, and
  **public** packages"
  ([GitHub Packages docs](https://docs.github.com/en/packages/working-with-a-github-packages-registry/working-with-the-npm-registry)).
  A credential-less Sandbox can never install from it.
- **Verdaccio**: "a lightweight private npm proxy registry built in Node.js"
  you self-host ([verdaccio.org](https://verdaccio.org/docs/what-is-verdaccio/)).
  Every Sandbox would need network reach to a server the user must run,
  patch, and back up — pure operational overhead to hide a package whose
  source is already public. Overkill, as the ticket suspected.

## Comparison

| Channel | Credential-less Sandbox install | Per-consumer config | Upgrades | Lockfile |
|---|---|---|---|---|
| Public npm scoped pkg | yes, zero config | none | semver, `npm update` | resolved+integrity |
| Git dep + dist branch | yes (anon https) | `.npmrc allow-git` | `#semver:` needs tag discipline | commit SHA, no integrity |
| Git dep + prepare script | yes but fragile | `allow-git` + `allowScripts` | poor | commit SHA |
| gitpkg | blocked (`allow-remote`) + 3rd party | `.npmrc allow-remote` | poor | URL |
| URL tarball (release) | blocked by default | `.npmrc allow-remote` | manual URL bump | URL+integrity |
| Committed `file:` tarball | yes, zero config | none (vendored blob) | manual copy+edit | path+integrity |
| `file:` path / workspace | no (needs sibling checkout) | path coupling | n/a | link entry |
| GitHub Packages | **no — token always required** | token | — | — |
| Verdaccio | only if server reachable | registry + server ops | good | registry-like |

## Recommendation

**Publish kastellan as a public scoped package on the npm registry**
(`npm publish --access public` from the subdirectory, run on the Host — the
one credentialed place, matching the existing Host/Sandbox model exactly).
It is the only channel that is simultaneously: anonymous and zero-config in a
fresh Sandbox, untouched by npm 12's `allow-git`/`allow-remote`/`allowScripts`
lockdown, semver-upgradable, and integrity-locked. The "private audience"
decision waives polish, not visibility — and the source already lives in a
public repo, so publishing leaks nothing new. npm's own guidance for the v12
changes points the same way: publish to a registry rather than spraying
`allow-git` opt-ins across consumers.

- **Runner-up** (if the user vetoes any npm publishing): committed
  `npm pack` tarballs vendored into each consuming repo via `file:` — the
  only other zero-config channel — accepting manual upgrades and blobs in
  history.
- **Explicitly rejected**: GitHub Packages (token required even for public
  packages — fails the credential-less Sandbox constraint by definition),
  gitpkg (third-party service + blocked by default), Verdaccio (server to
  operate, for no gain).
- **Orthogonal dev mode**: a `file:` path / workspace link on the Host while
  developing kastellan itself; never in a consumer's committed manifest.

## Sources

- npm v12 breaking changes — [GitHub changelog 2026-06-24](https://github.blog/changelog/2026-06-24-upcoming-breaking-changes-for-npm-v12/), [2026-06-09](https://github.blog/changelog/2026-06-09-upcoming-breaking-changes-for-npm-v12/)
- npm config (`allow-git`, `allow-remote`, `allow-file`, `allow-directory`, `allowScripts`) — [docs.npmjs.com cli/v12 config](https://docs.npmjs.com/cli/v12/using-npm/config)
- Dependency specifiers, git URLs, `file:` — [package.json docs](https://docs.npmjs.com/cli/v11/configuring-npm/package-json)
- Git-dep `prepare`/`prepack` lifecycle — [npm scripts docs](https://docs.npmjs.com/cli/v11/using-npm/scripts)
- Lockfile `resolved`/`integrity`/`link` — [package-lock.json docs](https://docs.npmjs.com/cli/v11/configuring-npm/package-lock-json)
- Subdirectory install request (open, unimplemented) — [npm/npm#2974](https://github.com/npm/npm/issues/2974); metadata-only RFC — [npm RFC 0010](https://github.com/npm/rfcs/blob/latest/implemented/0010-monorepo-subdirectory-declaration.md)
- pnpm `#path:` subdirectory syntax — [pnpm package sources](https://pnpm.io/package-sources)
- Scoped public publishing — [npm docs](https://docs.npmjs.com/creating-and-publishing-scoped-public-packages)
- GitHub Packages token requirement — [GitHub docs](https://docs.github.com/en/packages/working-with-a-github-packages-registry/working-with-the-npm-registry)
- Verdaccio — [verdaccio.org](https://verdaccio.org/docs/what-is-verdaccio/)
- gitpkg — [gitpkg.vercel.app](https://gitpkg.vercel.app/)
