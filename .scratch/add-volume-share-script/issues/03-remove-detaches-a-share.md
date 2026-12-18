# 03: `remove` detaches a share and prints the guest clean-up

**What to build:** A user runs `agentctl-share remove <sandbox> <name>` and
the share is detached from the Sandbox's domain, at once and for every later
start when the domain is running, for the next start when it is shut off. The
command then prints, on standard output, the commands to paste into the
Sandbox to clean up: unmount, delete the fstab line, remove the empty mount
point. With all three subcommands in place, the README gets its usage
section.

Spec: `.scratch/add-volume-share-script/spec.md` (Implementation Decisions:
"`remove`", "Guest half", "Exit status"; Testing Decisions; Further Notes on
live detach and on the workspace share). Decisions:
`.scratch/add-volume-share-script/decisions.md` (Q7, Q9).

**Blocked by:** 02

**Status:** done
**Labels:** Sandcastle

- [ ] `remove` resolves the Sandbox and picks the connection exactly as `add`
      does.
- [ ] For a share in the persistent definition, the command detaches a device
      definition rebuilt from what the domain holds (same name, same host
      directory): live and persistent in one call on a running domain,
      persistent only on a shut-off one.
- [ ] When the live-and-persistent detach is refused, the command detaches
      persistent only, says on standard error that the share goes away at the
      next restart of the Sandbox, prints the clean-up commands and exits 0.
      When the persistent detach fails as well, it shows libvirt's message
      and exits non-zero.
- [ ] A name that is not in the persistent definition makes no detach call,
      gives a note on standard error and exits 0.
- [ ] Standard output holds only the guest clean-up commands: unmount
      `/workspaces/<name>`, delete the fstab line that `add` printed for this
      name and no other line, remove the empty mount point.
- [ ] `remove` applies no special rule to agentctl's workspace share. The
      spec leaves a guard undecided; this ticket does not add one.
- [ ] The README has a short usage section for the command: what it is for,
      one `add` example with the guest half it prints, `list` and `remove`,
      that it runs on the Host of the Linux machine only, and that a share
      must be added again after agentctl recreates a Sandbox.
- [ ] These behaviours are tested through the CLI with the fake `virsh`,
      extended to refuse a live detach.

## Comments

Completed by Sandcastle.
