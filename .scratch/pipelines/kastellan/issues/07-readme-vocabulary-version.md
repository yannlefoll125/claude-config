# 07: README, vocabulary and version bump

**What to build:** A reader of the package documentation can use everything
this effort added without reading the source, and a consumer upgrading knows
what breaks. The package README describes the release gate (the label,
`tracker release` and `unrelease`, their targets and report), the work list
(`listReady`, the open-ticket query, `tracker list` and `--types`),
`kastellan pipelines`, the `tracker.label` and `tracker.untyped` keys
including their empty-string meaning and that it is set in the config file,
and the dashboard under its new names. It defines **Kastellan Dashboard**,
**board**, **tracker board** and **work list**. It calls out the breaking
changes: `tracker list` now prints the work list, and the `board` names are
gone with no alias. The package version gets a minor bump. See the spec's
"Documentation and vocabulary" and "Release" decisions and user stories 53
to 55.

**Blocked by:** 05, 06

**Status:** done

**Type:** task

- [ ] The README documents each new or changed command with its arguments,
      flags, output and exit codes, matching the shipped behaviour.
- [ ] The README documents the config keys `tracker.label`,
      `tracker.untyped` and `dashboard.port`, with defaults and environment
      variable names.
- [ ] The four terms are defined once and used consistently in the README.
- [ ] A breaking-changes section lists the new `tracker list` meaning and
      every renamed name, old next to new.
- [ ] No README passage still describes the old list meaning or uses an old
      `board` name for the web app.
- [ ] The package version in `kastellan/package.json` is bumped by one minor.
      Do not pack or pin a release: the root `package.json` pin, `releases/`
      and the lockfiles stay unchanged (see `docs/adr/0013-the-loop-runs-a-pinned-kastellan-release.md`).
- [ ] The package typechecks strict and the full test suite passes.

## Comments

Completed by Sandcastle.
