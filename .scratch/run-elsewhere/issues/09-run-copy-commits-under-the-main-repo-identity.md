# 09: The run copy commits under the main repo's identity

**What to build:** A commit the loop makes itself in the run copy succeeds on
a machine whose only git identity is the main repo's own. Today the run copy
is a clone and does not carry the main repo's local `user.name` and
`user.email`; with no global identity, the loop's audit commit
(`sandcastle-audit: record session`) fails with "Author identity unknown" and
the audit lines stay uncommitted in the run copy. Seen on the first run that
landed work (2026-12-16, see the comments of ticket 08). The launcher gives
the run copy the identity that the main repo commits under.

**Blocked by:** None (can start immediately)

**Status:** done
**Labels:** Sandcastle

- [ ] Each time the launcher creates or refreshes the run copy, for a loop
      run or for a command run in the run copy, it writes the identity that
      is effective in the main repo (name and email, wherever the main repo
      gets them from) into the run copy's own git configuration.
- [ ] An identity changed in the main repo between two runs is the one the
      next run uses.
- [ ] With an identity set only in the main repo's own configuration and no
      global or system identity, a run elsewhere whose loop writes audit
      lines ends with the audit commit made in the run copy, pushed and
      landed on the source branch, authored under that identity.
- [ ] When the main repo has no effective identity, the launcher writes none,
      prints nothing about it and the run proceeds as today.
- [ ] Commits made by the agents under their own identities are unchanged.
- [ ] An in-place run is unchanged.
- [ ] The test covering this runs with the global and system git
      configuration hidden, so it fails without the fix on any machine.

## Comments

Completed by Sandcastle.
