# 08: Workspace root + kastellan package skeleton

Type: task
Status: done

Spec: `../spec.md` (read it first; decisions ledger `../decisions.md` is the
authority behind it).

**What to build:** This repo becomes an npm workspace root, and
`@ylefoll/kastellan` exists as a workspace package in its own subdirectory
with its own `package.json`, version, and strict typecheck. The repo takes a
workspace dependency on the package and imports a trivial smoke export, so
every later ticket lands into a resolvable, consumable package. Publishing
stays a Host-only manual step — nothing here publishes.

**Blocked by:** None (can start immediately).

- [ ] `npm install` at the repo root resolves the workspace; the package is
      importable from repo code via its scoped name
- [ ] The package typechecks strictly on its own (`tsc --strict` clean)
- [ ] `npm run sandcastle` and `npm run board` behave exactly as before
- [ ] The existing bash test suite (`tests/run`) is green
- [ ] Package metadata is publish-ready for a public scoped package
      (`access public`), but no publish step is added anywhere

## Comments

Completed by Sandcastle.
