# 06: One run at a time, and stranded commits are rescued

**What to build:** A run elsewhere cannot be wiped by a second one started
against the same run directory, and commits left in the run copy by a
launcher that was killed before pushing are never destroyed by the next
refresh. See the spec's "Start of a run" steps 3 and 4 and user stories 25 to
27 (`../spec.md`).

**Blocked by:** 05

**Status:** done
**Labels:** Sandcastle

- [ ] The launcher holds a lock in the run directory from before the refresh
      until after the landing, and releases it on every way out, including a
      loop that throws and a refusal.
- [ ] Starting a run while another holds the lock is refused before the run
      copy is touched; the message names the process holding it.
- [ ] A lock whose process no longer exists is taken over without any action
      from the user, and the run proceeds.
- [ ] `kastellan run land` and `kastellan run discard` refuse while a run
      holds the lock.
- [ ] At the start of a run, when the run copy's checked-out branch holds
      commits reachable neither from the main repo's source branch nor from
      its result branch, those commits are pushed to the result branch before
      the copy is reset.
- [ ] After such a rescue the run stops with the waiting-result refusal of
      ticket 05, so the user lands or discards the rescued work first.
- [ ] A run copy with no stranded commits is refreshed with no rescue and no
      extra output.

## Comments

Completed by Sandcastle.
