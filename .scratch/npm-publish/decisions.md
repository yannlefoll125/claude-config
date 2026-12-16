# Publishing kastellan to npm: decisions

Grilling of 2026-12-16. Question numbers are the grilling's own.

## Facts at the time

- `@ylefoll/kastellan` is not on the npm registry (404 on `npm view`).
- `kastellan/package.json` already has `publishConfig.access: "public"`.
- The package ships TypeScript source; `bin` is `src/cli.ts` with an `npx tsx`
  shebang. Node refuses to strip types under `node_modules`, so consumers must run
  it through `tsx`, which is not in kastellan's `dependencies`.
- ADR 0013 lists "publishing to a registry" under considered and rejected ("one
  consumer"); `.scratch/kastellan/issues/04-consumption-channel-choice.md` chose a
  public scoped npm package. These decisions side with the latter for outside
  consumers, so ADR 0013's rejection note needs amending.
- Not verified: whether the GitHub repo is public today (ADR 0001 says it is).

## Decisions

1. **Q1 Driver**: the registry is for other projects and their Sandboxes, so they
   can `npm install` without copying a tarball. It does not change how this repo
   runs its own loop.
2. **Q2 Visibility**: public. Private (npm paid plan or GitHub Packages) was
   declined: it needs a read token in every Sandbox, against ADR 0008.
3. **Q3 Scope**: keep `@ylefoll/kastellan`. The user created the npm
   account `ylefoll` on 2026-12-16. No rename.
4. **Q4 Artifact**: publish the exact gated tarball,
   `npm publish releases/ylefoll-kastellan-<version>.tgz`, never a re-pack from
   `kastellan/`.
5. **Q5 Publish step**: separate and manual, run by the user on the Host after the
   release commit. Never run by the release script, the loop or an agent.
6. **Q6 This repo's pin**: stays `file:releases/…tgz` (follows from Q1; not asked
   separately).
7. **Q7 TypeScript source**: ship the source as it is and add `tsx` to kastellan's
   `dependencies`. No compile-to-JS build for now.
8. **Q8 First published version**: the next release, the one that adds `tsx`.
   0.3.0 to 0.9.0 stay unpublished.

## Settled when the spec's test seams were agreed (2026-12-16)

9. **Publish step is a guarded script**, `npm run kastellan:publish`, not a bare
   documented command. Tested through its command line in a fixture project with a
   stand-in `npm` on `PATH`; no test reaches the registry.
10. **`tsx` dependency test**: one check beside the existing package checks
    (`tests/package-docs.sh`) that `tsx` is in kastellan's `dependencies`. No
    install-into-a-fresh-project test.

Fact added the same day: with npm 11.17, a `tsx` declared by a package is hoisted and
linked into the consumer project's `.bin`, and the `npx tsx` shebang finds it offline
with an empty npx cache (checked with a throwaway package in a scratch project).
