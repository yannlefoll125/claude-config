# Grilling: lock the consumption channel and in-repo package layout

Type: grilling
Status: resolved
Blocked by: 01

## Question

Given the findings in ticket 01: which channel do the user's projects use to
consume kastellan, and what layout does that imply inside this repo (npm
workspace package? dist branch? tarball directory?)? Also settle how install
behaves in a credential-less Sandbox. HITL — grilling + domain-modeling.

## Answer

Grilled 2026-12-08, on ticket 01's findings:

- **Channel**: public scoped package on the npm registry, `npm publish
  --access public` run from the Host (the one credentialed place). Vendored
  `npm pack` tarballs stay the documented fallback if registry publishing is
  ever vetoed.
- **In-repo layout**: this repo becomes an npm workspace root; kastellan is a
  workspace package in its own subdirectory with its own `package.json` and
  version. Publish runs from that directory on the Host.
- **Name**: `@ylefoll/kastellan`.
