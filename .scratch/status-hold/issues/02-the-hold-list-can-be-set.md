# 02: The hold list can be set per project

**What to build:** A project with another status vocabulary, or one that wants
status to play no part, sets its own hold list. In the config file
`tracker.hold` is a JSON array of status strings that replaces the default; an
empty array switches the hold off, which restores the behaviour before ticket
01. The `KASTELLAN_TRACKER_HOLD` environment variable sets the list for one
run or one machine as a comma-separated list. A malformed value is refused
with a message naming the key, so a typo cannot silently disable the hold.

Spec: `.scratch/status-hold/spec.md` (Implementation Decisions: "Config key",
"Environment variable", "Validation"; Testing Decisions, the config cases).

**Blocked by:** 01

**Status:** done
**Labels:** Sandcastle

- [ ] A `tracker.hold` array in the config file replaces the default list:
      a ticket at a status on the new list is held by release and by the work
      list, and a ticket at `ready-for-human` is released and listed when that
      status is not on it.
- [ ] An empty array switches the hold off: a `ready-for-human` ticket is
      released, counted as releasable and listed.
- [ ] `KASTELLAN_TRACKER_HOLD` replaces the list from the file and the
      default. Entries are trimmed and empty entries dropped. An empty
      variable means "not set", as for the other settings.
- [ ] A `tracker.hold` value in the config file that is not an array, or an
      array with a non-string entry, is refused with a message naming the key.
- [ ] `kastellan config` prints the list in force, from the file and from the
      variable.
- [ ] The other settings behave as before in the file merge and in the
      environment overlay.
- [ ] These behaviours are tested through the kastellan command line, beside
      the existing config tests and the tests of ticket 01.
- [ ] The package README's configuration table lists `tracker.hold`, its
      default, its variable and the meaning of an empty array, and says the
      hold is switched off in the config file, not through an empty variable.
- [ ] The "Unreleased" release note of ticket 01 gains what to change: set
      `tracker.hold` to an empty array to keep the old behaviour. The package
      version is not changed.

## Comments

Completed by Sandcastle.
