# 07: The dashboard shows the run copy's status and logs

**What to build:** The loop's status file and logs stay in the run copy,
where the loop writes them. When a run directory is set, the dashboard
started in the main repo reads them from the run copy, so the user watches a
run elsewhere from the usual place. See the spec's "Dashboard" and user
stories 37, 38 and 40 (`../spec.md`).

**Blocked by:** 02

**Status:** done
**Labels:** Sandcastle

- [ ] With a run directory set by the process environment or by the settings
      file, the dashboard started in the main repo shows the status and the
      logs written in the run copy.
- [ ] The dashboard resolves the run directory with the shared function from
      ticket 02, so the two can never disagree.
- [ ] The tracker the dashboard shows stays the main repo's.
- [ ] With no run directory set, the dashboard behaves exactly as today.
- [ ] A run directory that is set but does not exist yet shows the same empty
      state as a project whose loop has never run, with no error.
- [ ] Covered at the existing dashboard test seam.

## Comments

Completed by Sandcastle.
