# Draft: run the agentctl sandbox under libvirt inside WSL2

Status: needs-triage
Date: 2026-12-16
Author: Claude (session: kastellan-release ticket 05, suite timing)

**Marked unlikely by the user (2026-12-16).** Recorded so the idea is not
lost, not because it is expected to be built.

## Problem it would solve

On the Windows machine agentctl is installed on Windows, so the repo has to
live on a Windows drive. The sandbox gets it over SMB (no symlinks), and the
loop and the suite run from WSL through `/mnt/d`, where the full suite takes
about ten minutes against three and a half on the Linux machine
(`suite-speed.md`; 344 tests in 3 min 26 s on the Linux machine,
2026-12-16).

## Idea

Run agentctl's Linux backend (libvirt) inside WSL2 instead of the Hyper-V
backend on Windows. The repo would then live on the WSL filesystem and be
shared with the sandbox over virtiofs, as on the Linux machine: one
checkout, working symlinks, for the sandbox, the loop and the release gate
alike.

## What it needs, from memory, none of it tested

- Windows 11, where WSL2 has nested virtualization on by default
  (`nestedVirtualization` in `.wslconfig`).
- `/dev/kvm` inside WSL (`ls -l /dev/kvm` is the one-line test) and the user
  in the `kvm` group.
- systemd in the distro (`[boot] systemd=true` in `/etc/wsl.conf`), because
  `libvirtd` runs as a service.

## Why it is unlikely

- The guest would be a VM nested inside the WSL utility VM; the cost of the
  nesting is unknown.
- WSL shuts its VM down when idle and takes the guests with it
  (`vmIdleTimeout`).
- Reaching a guest from the Windows side needs extra forwarding, and guests
  share the WSL memory cap.
- Whether agentctl's Linux build runs under WSL at all is unknown.

## Alternative discussed in the same session

A mirror clone on the WSL filesystem that runs the loop and the release
gate, synced with the Windows checkout through git. Not decided either. It
has its own costs: getting results back into a checked-out branch, a second
`.sandcastle/.env`, `node_modules` and test report history, the dashboard
running from the mirror, and two checkouts that can drift.

## First step for either

Time the suite on the WSL filesystem, to confirm that `/mnt/d` is the slow
part: clone into the WSL home, `npm ci`, `time npm test`.
