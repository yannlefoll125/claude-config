# Spec: Publish kastellan releases to npm

Status: ready-for-agent

Written 2026-12-16 from the grilling session of the same day. The eight
decisions and the facts they rest on are in
`.scratch/npm-publish/decisions.md`; this spec references them as Q1 to Q8 and
does not restate their reasoning. The architectural decision is recorded in
`docs/adr/0014-kastellan-releases-are-also-published-to-the-public-npm-registry.md`,
which supersedes one point of ADR-0013.

Terms used here:

- **Release**: a kastellan version cut by the release script: a tarball
  committed under `releases/` and pinned by the root manifest.
- **Gated tarball**: that committed tarball, the file the release gate tested.
- **Publish script**: the new command this spec adds, `npm run kastellan:publish`.
- **Registry**: the public npm registry.
- **Consumer project**: a project other than this repo that installs kastellan.

## Problem Statement

Kastellan is meant to be used by other projects, but the only way to get it is
to copy a tarball out of this repo's `releases/` directory, by hand, for every
release. A consumer project and its Sandbox cannot `npm install` it by name.
The package is not on the registry, and nothing in the repo says how it would
get there, who would do it, or what stops a wrong file from being published
under a version number that can never be reused.

The package also does not run on its own once installed. It ships TypeScript
source and runs through `tsx`, but does not declare `tsx`; the README tells
each consumer project to install it separately.

## Solution

Each release is also published to the registry as the public package
`@ylefoll/kastellan`. The user publishes it with one command, run by hand after
the release commit, on the machine where releases are cut. The command
publishes the gated tarball of the pinned version and refuses anything else.

The package declares `tsx` as a dependency, so installing kastellan is enough
to run its command line. The first version on the registry is the first
release that carries this change.

This repo keeps running its own loop from the `file:` pin. Nothing about how
the loop starts, or how a release is cut, changes.

## User Stories

1. As a maintainer of a consumer project, I want to run `npm install @ylefoll/kastellan`, so that I get kastellan without copying a tarball from another repo.
2. As a maintainer of a consumer project, I want a new kastellan version to arrive through `npm update`, so that upgrading is the same as for any other dependency.
3. As an agent in a Sandbox of a consumer project, I want `npm ci` to install kastellan with no credential, so that the Sandbox holds no token.
4. As a maintainer of a consumer project, I want `npx kastellan` to work right after installing the package, so that I do not have to find out that `tsx` is needed too.
5. As a maintainer of a consumer project working offline after install, I want `npx kastellan` to run without downloading anything, so that an offline Sandbox can use it.
6. As a maintainer of a consumer project, I want the set-up steps in the README to match what I have to type, so that the install line is not longer than needed.
7. As a maintainer of a consumer project, I want the registry page to show the README and the release notes shipped in the package, so that I know what each version breaks.
8. As the user, I want one command that publishes the current release, so that I do not have to remember the tarball's file name.
9. As the user, I want the publish command to take the version from the pin, so that I cannot publish a version other than the one this repo runs.
10. As the user, I want the publish command to send the committed tarball byte for byte, so that the registry holds exactly what the gate tested.
11. As the user, I want the publish command to refuse a dirty working tree and name the paths, so that I never publish around uncommitted changes.
12. As the user, I want the publish command to refuse when the tarball is not committed, so that I cannot publish a release I could still abandon.
13. As the user, I want the publish command to refuse when the source version and the pinned version differ, so that a half-finished release is not published.
14. As the user, I want the publish command to refuse when that version is already on the registry, and say so plainly, so that a second run is harmless.
15. As the user, I want the publish command to refuse when I am not logged in to npm and tell me to run `npm login`, so that the failure is not a raw npm error.
16. As the user, I want the publish command to stop when the registry cannot be reached, so that it never guesses whether the version exists.
17. As the user, I want every refusal to leave the tree and the registry untouched, so that I can fix the cause and run it again.
18. As the user, I want the publish command to let npm ask me for a one-time password, so that two-factor authentication works.
19. As the user, I want a dry run that performs every check and shows what would be sent, so that I can rehearse a step that cannot be undone.
20. As the user, I want the publish command to say which version and which file it published, so that I have a record in the terminal.
21. As the user, I want the publish command never to commit, tag or push, so that it does one thing.
22. As the user, I want the release script's closing report to name publishing as the step after the commit, so that I do not forget it.
23. As the user, I want the release script itself never to publish, so that a rolled-back release cannot burn a version number.
24. As the user, I want the loop and agents never to publish, so that the npm credential stays out of every Sandbox.
25. As the user, I want versions 0.3.0 to 0.9.0 to stay off the registry, so that no published version lacks the `tsx` dependency.
26. As the user, I want this repo's loop to keep running the tarball in `releases/`, so that it starts offline and a bad release is undone by reverting one commit.
27. As the user, I want the project instructions to describe the two-step release (cut and commit, then publish), so that a later session knows the rule.
28. As an agent working a ticket, I want the instructions to say that publishing is the user's step, so that I never try it.
29. As a contributor, I want the test suite never to contact the registry, so that tests pass offline and cannot publish anything.
30. As a contributor, I want a test that fails if `tsx` leaves kastellan's dependencies, so that the package does not silently stop running for consumer projects.

## Implementation Decisions

- **Publish script.** A new script beside the release script, started with
  `npm run kastellan:publish` from the root manifest. It is not part of the
  packed file set, like the release script. It takes no version argument: the
  version is the one the root manifest pins (Q4).
- **What it sends.** The gated tarball of the pinned version, by path, to the
  registry. The package's own manifest already sets public access (Q2); the
  script adds nothing that would change the tarball or its metadata.
- **Checks, in order, before anything is sent.** Each failure stops with a
  message naming the cause, a non-zero exit, and nothing changed:
  1. the working tree is clean (the message lists the dirty paths);
  2. the version in the package source equals the pinned version;
  3. the pinned tarball exists and is committed on the current commit,
     unmodified;
  4. the user is logged in to the registry (the message names `npm login`);
  5. the version is not already on the registry. "Not found" for the version or
     for the whole package means go ahead; any other failure to get an answer
     (network, registry error) is a refusal, never a go-ahead.
- **Exit codes.** 0 on success and on a completed dry run, 2 for a usage error
  (unknown argument), 1 for every refusal and failure, matching the release
  script.
- **Dry run.** A `--dry-run` flag runs all five checks, then asks npm for a dry
  run of the same publish. It is the only argument.
- **Interaction.** The publish call inherits the terminal, so npm's one-time
  password prompt works (Q5: a person runs this).
- **Report.** On success, one closing line with the package name, the version
  and the tarball path. The script makes no commit, tag or push.
- **Release script.** Its closing report gains one line naming the publish
  command as the step after the commit. It gains no publish behaviour (Q5).
- **`tsx` dependency.** `tsx` is added to the kastellan package's dependencies
  (Q7). The command line's shebang stays as it is: verified 2026-12-16 with npm
  11.17 that a `tsx` installed as the package's dependency is hoisted, linked
  into the consumer project's `.bin`, and found by the `npx tsx` shebang
  offline with an empty npx cache. No compiled build is added.
- **Docs.** The package README's set-up section drops `tsx` from the install
  line and says the package brings it. The steps that
  `kastellan init` prints change the same way if they name `tsx` in an install
  line. The project instructions' release section describes the second step:
  publish after the release commit, by the user, never by the loop or an agent.
  The root README's claim that there is no registry concerns Install and Push
  of the Payload and stays true; it is not edited.
- **Release notes.** An "Unreleased" entry records the `tsx` dependency as
  added, not breaking: a consumer project that already installs `tsx` keeps
  working.
- **First published version.** The release that carries the `tsx` change (Q8).
  Cutting that release and publishing it are the user's manual steps and are
  not tickets. So is logging in to npm as `ylefoll` on the machine where
  releases are cut (Q3; the user created the account on 2026-12-16).
- **This repo's pin** stays a `file:` dependency on the tarball (Q6). No ticket
  touches the pin or the package version.

## Testing Decisions

- A good test drives a script through its command line and asserts what a
  person would see: the exit code, the message, the state of the tree, and the
  call that reached npm. It does not assert on internal functions or the order
  of internal steps beyond what the messages show.
- **Seam 1, the publish script's command line** (agreed with the user). Tests
  run the script in a fixture project: a git repo with a tiny package, a
  committed tarball and a root manifest that pins it, the same fixture shape as
  the release script's tests. A stand-in `npm` placed first on `PATH` answers
  the login and version queries from the test's settings and records the
  publish call. No test reaches the registry and none runs against this repo.
  Cases: the happy path sends exactly the pinned tarball's path; each of the
  five refusals, with its message, exit 1, no publish call and a clean tree;
  version-not-found and package-not-found both proceed; a registry error
  refuses; the dry run reaches npm as a dry run and nothing else; an unknown
  argument exits 2; a failed publish exits 1 and says so.
- **Seam 2, the existing package checks** (agreed with the user). One added
  check beside the ones that already read the package manifest and the dry-run
  pack list: `tsx` is in the kastellan package's dependencies. The release
  script's existing smoke check keeps covering that the installed command line
  runs.
- Checked against this repo's own files, as the release tests already do for
  the release entry: the root manifest has the publish entry, and the publish
  script is not in the packed file list.
- The release script's tests gain one assertion: the closing report names the
  publish command.
- Prior art: the release script's tests (fixture project, refusals with
  message, exit code and unchanged tree), the run-elsewhere tests for stand-in
  commands on `PATH`, and the package-docs tests for manifest and pack-list
  checks.
- Per the standing rule, a ticket's agent runs only the tests covering its
  change. The full suite runs at the release gate.

## Out of Scope

- A compile-to-JavaScript build of the package.
- Private publishing, GitHub Packages, or any registry other than npm.
- Publishing from CI, from the release script, from the loop or by an agent.
- Publishing or backfilling versions 0.3.0 to 0.9.0.
- Git tags for releases, provenance attestations, and npm dist-tags other than
  the default.
- Switching this repo's pin to the registry version.
- Moving kastellan to its own repository.
- Creating the npm account or org, logging in, cutting the release and running
  the first publish: the user's manual steps.

## Further Notes

- The grilling left one choice open that was settled when the test seams were
  agreed: the manual publish step is a guarded script, not a bare documented
  `npm publish` command.
- The user created the npm account `ylefoll` on 2026-12-16, so the scope
  `@ylefoll` is theirs and no rename is needed.
- npm allows unpublishing a version for 72 hours and never allows reusing its
  number, so a bad published version is followed by a new release, not
  replaced.
- "Publish" is listed under _Avoid_ for the glossary term Push. Here it means
  only sending a kastellan release to the registry; the glossary has no term
  for it yet, and adding one is left to doc upkeep.
- A consumer project that pins its own, incompatible `tsx` version gets
  kastellan's copy nested instead of hoisted. That project has a `tsx` of its
  own in `.bin`, which the shebang then uses.
