# 08: This repo's loop runs elsewhere, once a release with the launcher is pinned

**What to build:** This repo's own loop uses the launcher. The thin entry
imports the pinned kastellan release, so this can only be done after the user
has cut and pinned a release that contains tickets 01 to 07; that release is
the user's manual step between loop runs and is not part of this ticket. This
ticket stays out of the loop. See the spec's "Order of delivery" note
(`../spec.md`).

**Blocked by:** 01, 02, 03, 04, 05, 06, 07

**Status:** done
**Type:** manual

- [ ] Precondition checked first: the pinned kastellan release exports the
      launcher. If it does not, stop and say so.
- [ ] This repo's thin entry wraps its loop start in the launcher and still
      has no logic.
- [ ] This repo's ignore file lists the settings file
      `.sandcastle/.kastellan.env`.
- [ ] The project instruction file explains, in its kastellan section, how to
      run the loop elsewhere on the Windows machine (the settings file, the
      run directory on the WSL native filesystem, the land and discard
      commands) and that the Linux machine needs nothing.
- [ ] The part of ADR 0013 that lists what the thin entry holds mentions the
      wrapping call.
- [ ] With no run directory set, `npm run sandcastle` on an empty work list
      ends cleanly as before.
- [ ] On the Windows machine, from WSL, with a run directory on the native
      filesystem: `npm run sandcastle` prints the run-location line, works a
      released ticket in the run copy and lands it on the source branch.

## Comments

Done by hand. The four edits are in `7f67d12` (thin entry, ignore file,
project instruction file, ADR 0013), against the pinned release 0.8.0. The
user checked the in-place run on an empty work list. The run elsewhere was
checked on 2026-12-16 from WSL with the run directory on the native
filesystem: the loop worked suite-elsewhere tickets 01 to 03 in the run copy
and its nine commits landed on `master` (`a1480fd` to `ca5a621`).

Found by that run: the loop's own audit commit failed in the run copy, which
has no git identity of its own. The audit lines were copied over by hand
(`42c7a15`). Not fixed here.
