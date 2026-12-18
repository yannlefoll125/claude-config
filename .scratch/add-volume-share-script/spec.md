# Spec: agentctl-share, a host command that shares a directory into a Sandbox

Status: ready-for-agent

Written 2026-12-18 from the grilling session of the same day. The eleven
decisions and the facts they rest on are in
`.scratch/add-volume-share-script/decisions.md`; this spec references them as
Q1 to Q11 and does not restate their reasoning.

Terms used here:

- **Host**, **Sandbox**, **Payload**, **Config Repo**: as in the glossary.
- **Domain**: what libvirt calls a virtual machine. On the Linux machine each
  agentctl Sandbox is one domain.
- **Share**: a Host directory made visible inside a domain through a virtiofs
  device. A share has a **host directory** and a **name**.
- **Name**: the share's virtiofs mount tag. It is also the last part of the
  place the share is mounted in the guest, `/workspaces/<name>`.
- **Guest half**: the commands run inside the Sandbox to mount a share that
  the Host has attached, or to clean up after one that was removed.
- **Persistent definition**: the domain's stored configuration, the one that
  applies at its next start, as opposed to the state of a running domain.

## Problem Statement

A Sandbox sees one Host directory, the project it was created for. When work
in that Sandbox needs a second repository (to read it, or to change both
together), the user attaches it by hand: write a libvirt device file such as
`share.xml`, remember the `virsh` call and its flags, remember that the
domains are on the system connection, then log into the Sandbox and write the
mount point, the fstab line and the mount command from memory. Each step is
easy to get slightly wrong, and nothing shows afterwards which directories a
Sandbox has been given.

agentctl itself cannot take this over: a volume feature there would have to
work on every operating system it supports (Q1).

## Solution

A Host command, `agentctl-share`, delivered by the Config Repo next to
`claude-config-install`. Given a Sandbox name and a Host directory, it
attaches the directory to the Sandbox's domain, at once when the domain is
running and for every later start, then prints the exact commands to paste
into the Sandbox to mount it under `/workspaces/<name>`. The same command
lists the shares of a Sandbox and removes one.

## User Stories

1. As a user, I want to add a Host directory to a Sandbox with one command, so that I no longer write a libvirt device file by hand.
2. As a user, I want to name the Sandbox the way agentctl names it (`claude-config`), so that I do not have to type the `agentctl-` prefix of its domain.
3. As a user, I want to give a full domain name instead, so that the command also works for a domain agentctl did not create.
4. As a user, I want an unknown Sandbox name to fail with the list of existing domains, so that I can see the name I meant.
5. As a user, I want the command to look on the system connection by default, so that it finds the agentctl domains without my setting anything.
6. As a user, I want `LIBVIRT_DEFAULT_URI` to override that connection, so that I can target a domain elsewhere without a new flag.
7. As a user, I want the share's name to default to the directory's last path component, so that the common case needs only two arguments.
8. As a user, I want to choose another name, so that two directories with the same last component can both be shared.
9. As a user, I want to pass a relative directory, so that I can run the command from the parent of the repository I want to share.
10. As a user, I want the share to appear in a running Sandbox without a restart, so that the session running in it is not ended.
11. As a user, I want the share to survive a restart of the Sandbox, so that I add it once.
12. As a user, I want a share added to a shut-off Sandbox to be there at its next start, so that I can prepare a Sandbox before using it.
13. As a user, when the running Sandbox refuses the hot-plug, I want the share kept for the next start and a message saying a restart is needed, so that the command still does the useful part.
14. As a user, I want the command to print the guest half (create the mount point, add the fstab line, mount), so that I paste it instead of remembering it.
15. As a user, I want the printed fstab line to match the one agentctl wrote for the workspace (`defaults,nofail`), so that a Sandbox whose share has gone still boots.
16. As a user, I want the printed commands to be the only thing on standard output, so that I can pipe them or copy them without picking them out of messages.
17. As a user, I want running the same `add` twice to change nothing and print the guest half again, so that I can get the commands back when I lost them.
18. As a user, I want `add` refused when the name is already used for another directory, so that an existing share is never silently repointed.
19. As a user, I want `add` refused when the Host directory does not exist, before the domain is touched, so that I do not end up with a share that cannot start.
20. As a user, I want a name that would break the device definition or the fstab line refused, so that a typo cannot corrupt either.
21. As a user, I want to list the shares of a Sandbox, so that I see which Host directories it can reach.
22. As a user, I want the list to include the workspace share agentctl made, so that the list is the whole truth about what the Sandbox sees.
23. As a user, I want to remove a share by its name, so that a Sandbox stops seeing a directory it no longer needs.
24. As a user, I want `remove` to print the guest clean-up (unmount, drop the fstab line, remove the mount point), so that no stale fstab line is left behind.
25. As a user, I want removing a share that is not there to succeed with a note, so that a clean-up script can run twice.
26. As a user, when the running Sandbox refuses the hot-unplug, I want the share removed for the next start and told so, so that the removal still takes effect.
27. As a user, I want libvirt's own error shown when it refuses something the command did not foresee, so that I am not left with a bare "failed".
28. As a user, I want a usage message for a missing or unknown subcommand or argument, so that I can correct the call without opening the script.
29. As a user on a machine without `virsh` (the Windows machine, or inside a Sandbox), I want the command to stop with a message saying it needs libvirt on the Host, so that the failure explains itself.
30. As a user, I want `make install` to put the command on my `PATH` beside the two existing ones, and `make uninstall` to take it away, so that it arrives the way the others did.
31. As a user, I want the README to say what the command does and show one example, so that I find it again in three months.
32. As a maintainer, I want the command's behaviour covered by tests that never need libvirt, so that the suite keeps running inside the Sandbox.
33. As a maintainer, I want the generated device definition for the `lotusfx` example checked against the file the user has attached by hand until now, so that the command is known to produce what already works.

## Implementation Decisions

- **One new Host command**, a bash script at the root of the Config Repo like the two existing ones, with no dependency beyond `virsh` and standard shell tools. It is tooling, not Payload: an Install never copies it and the manifest hash does not change (Q2). The Makefile's install and uninstall targets gain it; the README's tooling sentence and install comment name it and it gets a short usage section; the line in the project instructions that says what `make install` links is corrected.
- **Interface** (Q5, Q6, Q7, Q10): three subcommands.
  - `add <sandbox> <host-directory> [<name>]`
  - `remove <sandbox> <name>`
  - `list <sandbox>`
- **Resolving the Sandbox** (Q6): the argument is looked up among all domains of the connection, running or not, first as `agentctl-<argument>`, then as the argument itself. The first that exists is used. With neither, the command fails and prints the existing domain names.
- **Connection** (Q11): every `virsh` call carries the system connection explicitly, unless `LIBVIRT_DEFAULT_URI` is set and non-empty, in which case the command passes no connection and lets `virsh` use it.
- **Name** (Q5): defaults to the last component of the resolved Host directory. Allowed characters are letters, digits, dot, underscore and hyphen; anything else is refused. This keeps the device definition and the fstab line free of quoting problems.
- **Host directory**: made absolute before use, without requiring the caller's working directory to be the project. It must exist and be a directory. In the device definition it is XML-escaped.
- **Device definition** (Q5, Q8): generated by the command as a virtiofs filesystem device with passthrough access mode, the Host directory as source and the name as target, read-write. For the `lotusfx` example the result is equivalent to the effort's seed file `share.xml`.
- **What counts as "already there"** (Q9): the domain's persistent definition. `add`, `remove` and `list` all read the filesystem devices from it, never from the running state alone. Reading uses `virsh`'s own output; prefer its XPath option to a new dependency, and check that the libvirt version on the Linux machine has it.
- **`add`** (Q4, Q9), in this order:
  1. Refuse a missing Host directory or an invalid name. Nothing has been asked of the domain yet beyond reading.
  2. Same name and same Host directory already in the persistent definition: change nothing, print the guest half, exit 0.
  3. Same name with a different Host directory: refuse, naming the directory it currently points to. Exit non-zero.
  4. Otherwise attach. Domain running: attach live and persistent in one call; if libvirt refuses, attach persistent only and say on standard error that the share appears after a restart of the Sandbox. Domain not running: attach persistent only. If the persistent attach fails, show libvirt's message and exit non-zero.
  5. Print the guest half, exit 0.
  The same Host directory under a second name is allowed.
- **`remove`** (Q7, Q9): a name absent from the persistent definition gives a note on standard error and exit 0. Otherwise the command rebuilds the device definition from what the domain holds and detaches it, with the same live-then-persistent-only fallback as `add`, then prints the guest clean-up.
- **`list`** (Q7): one line per virtiofs share in the persistent definition, name then Host directory, tab-separated, no header. It lists every such share, including the workspace share agentctl created. A domain with none prints nothing and exits 0.
- **Guest half** (Q3): printed to standard output as plain shell lines that work when pasted into a Sandbox shell as the `agent` user, using `sudo`. For `add`: create `/workspaces/<name>`, append the fstab line (`<name> /workspaces/<name> virtiofs defaults,nofail 0 0`) only if it is not already present, reload systemd's view of fstab, mount. For `remove`: unmount, delete that fstab line, remove the empty mount point. Everything that is not a guest command (progress, notes, errors) goes to standard error.
- **Exit status**: 0 when the requested state holds at the end (including the no-op cases and the persistent-only fallback), non-zero for refusals, an unknown Sandbox, bad usage, a missing `virsh` and any libvirt failure that left the request unmet.
- **No `virsh`**: the command checks for it first and stops with one line saying it must run on a Host with libvirt.
- **ADR 0009** (Host/Sandbox-agnostic Artifacts) is not engaged: the command persists nothing into a Target. What it changes lives in libvirt on the Host.

## Testing Decisions

- **One seam: the command's own CLI, with a fake `virsh` first on `PATH`.** Tests run the real script and assert only what a user can observe: exit status, standard output, standard error, and the calls the fake received (subcommand, flags, connection, and the content of the device file handed to it). No test reaches into the script's functions.
- The fake `virsh` is a stub written by each test from a small description of the world: which domains exist, whether one is running, the filesystem devices in its persistent definition, and whether a live attach or detach is refused. It is built on the existing `stub` helper, as the publish tests fake `npm` and the plugin tests fake `claude`.
- A new test file in the CLI-seam suite, picked up by the suite runner like the others. Cases to cover:
  - resolution: `agentctl-<name>` preferred, bare name as fallback, neither found lists the domains and fails;
  - connection: system connection passed by default, none passed when `LIBVIRT_DEFAULT_URI` is set;
  - `add` on a running domain attaches live and persistent; on a shut-off domain persistent only;
  - hot-plug refused: persistent-only retry, restart message, exit 0;
  - generated device definition for the `lotusfx` example equals the seed `share.xml` (compared modulo whitespace), which moves into the test tree as the fixture;
  - default name from the directory, explicit name, relative directory made absolute;
  - idempotent re-run: no attach call, guest half printed, exit 0;
  - refusals: name in use for another directory, missing directory, invalid name, each with no attach call;
  - standard output of `add` and `remove` contains only the guest commands;
  - `list`: several shares, none;
  - `remove`: present share, absent share, hot-unplug refused;
  - usage errors and missing `virsh`.
- The Makefile change needs no test of its own.
- What the tests cannot show is that a real libvirt accepts the calls. The ticket that delivers the command ends with a manual check on the Linux machine, by the user: add a directory to a running Sandbox, paste the guest half, see the files, list, remove, and confirm the share is gone after the clean-up.

## Out of Scope

- Running the guest half for the user, over SSH or through a script in the Payload (Q3).
- A hand-written device file as input (Q5).
- Read-only shares (Q8).
- Re-adding shares automatically after agentctl recreates a Sandbox (Q1). The user runs `add` again.
- The Windows machine: its Sandboxes run under Hyper-V, where the command does not apply.
- Any change to agentctl.
- A skill or agent-facing wrapper. An agent in a Sandbox cannot run the command.

## Further Notes

- **Not confirmed on the Host**: that the libvirt version there offers XPath output from `virsh`, and how a live detach behaves while the guest still has the share mounted. If the detach is refused, the fallback above applies; if it succeeds and leaves the guest with a dead mount, `remove` should say to run the guest clean-up first. The manual check settles both.
- **Not decided**: `remove` does not treat agentctl's workspace share differently from any other. Removing it by name would cut the Sandbox off from its project. A guard is cheap to add if wanted.
- **The mount point cannot be checked from the Host.** A name equal to the Sandbox's own project directory would mount over the workspace. The command does not detect this.
- **Permissions**: the system connection needs the user to be allowed to manage libvirt (group membership or polkit). The command shows libvirt's refusal as it is.
- **Domains without shared memory backing** cannot take a virtiofs device. agentctl's domains have it; for another domain libvirt's error is passed through.
