# agentctl-share: decisions

Grilling of 2026-12-18 on a script, distributed by claude-config, that adds a host directory as a mount to a libvirt VM. Nothing is built yet.

## Starting point

The agentctl sandbox is a libvirt VM on the Linux machine. The host shares the project into it over virtiofs; the guest mounts it through `/etc/fstab` (`agentworkspace /workspaces/claude-config virtiofs defaults,nofail 0 0`). To give a sandbox a second host directory, the user has so far attached a hand-written device file, `share.xml` in this directory, with `virsh`, and mounted it by hand in the guest. Those attachments persisted, so agentctl does not redefine the domain between recreations.

Facts from the session: the agentctl domains are on `qemu:///system` (the user checked with `virsh -c qemu:///system list --all`). The guest's hostname is `agentctl-claude-config`. The guest has no `virsh`, runs sshd, has no qemu guest agent, and its `agent` user has passwordless sudo.

## Decisions

1. **Premise.** An out-of-band, libvirt-only script beside agentctl. A volume feature in agentctl itself is ruled out: it would have to work on every OS agentctl supports, which is too much work. A share is lost when the sandbox is recreated; the script is then run again.
2. **Distribution.** A host command at the repo root next to `claude-config-install`, symlinked into `~/.local/bin` by `make install`. Not part of the Payload, not a skill.
3. **Scope.** Host half only: the script attaches the device, then prints the exact guest commands to paste (create the mount point, add the fstab line, mount). No SSH into the guest.
4. **Persistence.** Live and persistent together (`virsh attach-device --live --config`) when the VM runs, `--config` alone when it is shut off. If hot-plug is refused, the persistent attachment is kept and the script says a VM restart is needed.
5. **Input.** Arguments, not XML: a host directory and optionally a name. The script generates the `<filesystem>` XML (virtiofs, `accessmode='passthrough'`). The tag and the guest mount point default to the directory's basename, mounted under `/workspaces/<name>`. `share.xml` becomes a test fixture for the expected XML.
6. **Target VM.** A required name argument. The script looks for the domain `agentctl-<arg>` first, then `<arg>`; with neither found it fails and lists the domains.
7. **Operations.** Three subcommands: `add`, `remove`, `list`. `remove` detaches the device and prints the guest clean-up commands. `list` shows each share's host directory and tag.
8. **Write access.** Read-write only, as in `share.xml` and the workspace share. No read-only option.
9. **Re-runs and refusals.** `add` with the same directory and tag already attached changes nothing, prints the guest commands again and exits 0. A tag already used for another directory, or a missing host directory, is refused before the VM is touched, with a non-zero exit. `remove` of a share that is not there exits 0 with a note.
10. **Name.** `agentctl-share`, used as `agentctl-share add|remove|list <vm> ...`.
11. **Connection.** The script passes `-c qemu:///system` to `virsh`, unless `LIBVIRT_DEFAULT_URI` is set, which then wins.

## Assumed, not yet confirmed by the user

- Bash, like the sibling host commands, tested under `tests/` against a fake `virsh` on `PATH`.
- `make uninstall` removes the link, and the README documents the command.
- No support on the Windows machine (Hyper-V backend): without `virsh` the script stops with a clear message.

## Left out on purpose

- Running the guest half for the user (over SSH or a guest script in the Payload).
- A hand-written XML file as input.
- Host-enforced read-only shares (`<readonly/>`): possible later, once the host's libvirt and virtiofsd are known to accept it for virtiofs.
- Replaying shares automatically after a sandbox is recreated.
