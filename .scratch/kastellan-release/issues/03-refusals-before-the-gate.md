# 03: Refusals before the gate

**What to build:** The release command refuses early, before the suite
starts, whenever a release could not be trusted or could not be undone, and
each refusal says what is wrong and what to do about it. It also refuses
when the source moved while the gate ran. See the spec's "Sequence"
decisions (steps 2 and 4) and user stories 20 and 35 to 40 (`../spec.md`).
The dirty-tree refusal already exists from ticket 02.

**Blocked by:** 02

**Status:** done
**Labels:** Sandcastle

- [ ] Refused when the loop has work in flight: the repository has a linked
      git worktree. The message says how to clear a worktree left behind by
      a crashed run.
- [ ] Refused when the source version differs from the pinned version,
      naming both.
- [ ] Refused when a tarball of the target version already exists in the
      releases directory. No existing tarball is ever overwritten.
- [ ] Refused when the installed packages do not match the lockfile, naming
      the reinstall command. The check uses the package manager's own
      listing and does not reinstall.
- [ ] All of these, and the dirty-tree refusal, are checked before the
      suite starts; a refused release never runs the suite.
- [ ] After the gate, the release is refused when the current commit is no
      longer the commit the gate started on, or the tree is no longer
      clean.
- [ ] Every refusal exits non-zero and leaves the tree unchanged.
- [ ] Tests, in the fixture project of ticket 02: one per refusal, each
      checking the message, the exit code, that the suite did not run
      (except for the after-gate case, where a test script changes the
      source while it runs) and that the tree is unchanged.
- [ ] This ticket cuts and pins no release and does not change the package
      version.
- [ ] The full suite passes.

## Comments

Completed by Sandcastle.
