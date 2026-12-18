# 01: `add` attaches a share and prints the guest half

**What to build:** A user on the Host runs
`agentctl-share add <sandbox> <host-directory> [<name>]` and the Host
directory is attached to the Sandbox's libvirt domain as a virtiofs share: at
once and for every later start when the domain is running, for the next start
when it is shut off. The command then prints, on standard output, the commands
to paste into the Sandbox to mount the share under `/workspaces/<name>`.

This is the first ticket of the effort, so it also creates the command itself
(a bash script at the root of the Config Repo, tooling and not Payload),
wires it into `make install` and `make uninstall`, and sets up the test file
with its fake `virsh`.

This ticket covers the clean path only. What `add` does when the share is
already there, when the name is taken, when the directory is missing or when
the hot-plug is refused belongs to ticket 02; until then `add` attaches
without looking at what the domain already holds.

Spec: `.scratch/add-volume-share-script/spec.md` (Implementation Decisions:
"One new Host command", "Interface", "Resolving the Sandbox", "Connection",
"Name", "Host directory", "Device definition", "Guest half", "Exit status",
"No `virsh`"; Testing Decisions). Decisions:
`.scratch/add-volume-share-script/decisions.md` (Q2 to Q6, Q10, Q11).

**Blocked by:** None (can start immediately).

**Status:** done
**Labels:** Sandcastle

- [ ] `agentctl-share add claude-config <dir>` acts on the domain
      `agentctl-claude-config` when it exists, and on the domain
      `claude-config` when only that one exists. With neither, it exits
      non-zero and prints the existing domain names; nothing is attached.
- [ ] Every `virsh` call carries the system connection, unless
      `LIBVIRT_DEFAULT_URI` is set and non-empty, in which case no connection
      is passed.
- [ ] On a running domain the device is attached live and persistent in one
      call; on a shut-off domain persistent only.
- [ ] The device definition handed to `virsh` for the host directory
      `/data/scoop/git/lotusfx` equals the effort's seed file `share.xml`,
      whitespace aside. The seed file moves into the test tree as the fixture
      for this check.
- [ ] The name defaults to the last component of the host directory; a third
      argument replaces it. A relative host directory is made absolute.
- [ ] Standard output holds only the guest commands: create
      `/workspaces/<name>`, append the fstab line
      `<name> /workspaces/<name> virtiofs defaults,nofail 0 0` unless it is
      already there, reload systemd's view of fstab, mount. Progress and
      errors go to standard error.
- [ ] A missing or unknown subcommand, or a wrong number of arguments, prints
      a usage message and exits non-zero.
- [ ] Without `virsh` on `PATH`, the command stops with one line saying it
      needs a Host with libvirt.
- [ ] A libvirt failure of the attach shows libvirt's message and exits
      non-zero.
- [ ] `make install` links the command beside the two existing ones and
      `make uninstall` removes the link. The README's tooling sentence and
      install comment name it, and the project instructions' line about what
      `make install` links is corrected.
- [ ] The behaviours above are tested through the command's CLI with a fake
      `virsh` first on `PATH`, built on the suite's existing stub helper, in a
      new test file that the suite runner picks up. No test needs libvirt.

## Comments

Completed by Sandcastle.
