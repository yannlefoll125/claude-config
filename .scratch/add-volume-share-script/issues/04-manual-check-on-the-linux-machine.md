# 04: Manual check against a real Sandbox on the Linux machine

**What to build:** Nothing is built. The tests of tickets 01 to 03 run
against a fake `virsh`, so they cannot show that a real libvirt accepts what
the command sends. The user runs the command on the Host of the Linux machine
against a real Sandbox and records what happened. An agent in a Sandbox
cannot do this: there is no `virsh` there.

Spec: `.scratch/add-volume-share-script/spec.md` (Testing Decisions, last
point; Further Notes).

**Blocked by:** 03

**Type:** manual

**Status:** ready-for-agent

- [ ] After `make install`, `agentctl-share` is on the `PATH`.
- [ ] `agentctl-share list <sandbox>` shows the workspace share. This
      confirms that the `virsh` option ticket 02 used to read the shares
      exists in the Host's libvirt version.
- [ ] `agentctl-share add <sandbox> <host-directory>` on a running Sandbox
      succeeds without a restart; after pasting the printed commands into the
      Sandbox, the directory's files are visible under `/workspaces/<name>`
      and a file written there appears on the Host.
- [ ] The share is still mounted after the Sandbox is stopped and started
      again through agentctl.
- [ ] Running the same `add` again changes nothing and prints the commands.
- [ ] `agentctl-share remove <sandbox> <name>` while the share is still
      mounted in the guest: record whether libvirt refuses the live detach
      (the command then falls back to the next start) or performs it and
      leaves a dead mount. In the second case, open a follow-up so that
      `remove` says to run the guest clean-up first.
- [ ] After the printed clean-up commands, the mount point and the fstab line
      are gone, and `list` no longer shows the share.
- [ ] Decide whether `remove` should refuse agentctl's workspace share
      (spec, Further Notes, "Not decided"); open a follow-up if so.
- [ ] Anything that did not behave as the spec says is recorded as a comment
      on this ticket or as a new ticket in this effort.
