# 02: `list`, and `add` knows what is already there

**What to build:** The command reads the virtiofs shares from the domain's
persistent definition. A user sees them with `agentctl-share list <sandbox>`,
and `add` uses the same reading to behave well on anything but the clean
path: running it twice is harmless, a name already used for another directory
is refused, a missing directory or an invalid name is refused before the
domain is touched, and a refused hot-plug still leaves the share in place for
the next start.

Spec: `.scratch/add-volume-share-script/spec.md` (Implementation Decisions:
"What counts as already there", "`add`", "`list`", "Name", "Exit status";
Testing Decisions; Further Notes on the XPath option). Decisions:
`.scratch/add-volume-share-script/decisions.md` (Q4, Q7, Q9).

**Blocked by:** 01

**Status:** done
**Labels:** Sandcastle

- [ ] `list <sandbox>` prints one line per virtiofs share in the persistent
      definition, name then host directory, tab-separated, with no header. It
      includes the workspace share agentctl created. A domain with no share
      prints nothing and exits 0.
- [ ] `list` resolves the Sandbox and picks the connection exactly as `add`
      does.
- [ ] `add` with a name and host directory that are already in the persistent
      definition makes no attach call, prints the guest commands again and
      exits 0.
- [ ] `add` with a name already used for another host directory exits
      non-zero, names the directory the share currently points to, and makes
      no attach call.
- [ ] `add` with a host directory that does not exist or is not a directory
      exits non-zero with no attach call.
- [ ] `add` with a name holding anything but letters, digits, dot, underscore
      and hyphen exits non-zero with no attach call. This holds for a default
      name taken from the directory too.
- [ ] The same host directory under a second name is accepted.
- [ ] When the live-and-persistent attach is refused on a running domain, the
      command attaches persistent only, says on standard error that the share
      appears after a restart of the Sandbox, prints the guest commands and
      exits 0. When the persistent attach fails as well, it shows libvirt's
      message and exits non-zero.
- [ ] The shares are read through `virsh`'s own output, with no new
      dependency. The ticket's closing comment says which `virsh` option was
      used, so that the manual check (ticket 04) can confirm it on the Host.
- [ ] These behaviours are tested through the CLI with the fake `virsh` of
      ticket 01, extended to describe the shares a domain holds and to refuse
      a live attach.

## Comments

Done. `list` added; `add` now refuses (missing dir, bad name, name used for another dir), is idempotent, and falls back to persistent-only when the live attach is refused.
Shares are read with `virsh dumpxml <domain> --inactive --xpath "//devices/filesystem[driver/@type='virtiofs']"` (parsed with awk). Ticket 04 should confirm on the Host that this libvirt supports `--xpath`.
Tests run: `tests/run test_share_` (24 passed; not the full suite).

Completed by Sandcastle.
