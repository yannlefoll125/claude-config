# Draft: the Manifest's file list is ordered by the installing environment's locale

Status: needs-triage
Date: 2026-12-11
Author: Claude (session: intent-migration release)

## What happens

An Install writes the Manifest's file list through a plain `sort`, which follows
the environment's collation. The content-hash stamp is computed separately with
a fixed C-locale sort, so the stamp is stable — but the list below it is not.
Two environments with different locales write the same files in a different
order, and each Install after the other leaves a diff that changes nothing.

Seen on 2026-12-11: the Manifest committed by the Sandcastle loop lists
`skills/install-mattpocock/SKILL.md` before
`skills/install-mattpocock/issue-tracker-sub-efforts.md`; an Install run in a
session with `LANG=en_US.UTF-8` swapped the two lines. The stamp line did not
change. The working tree was left dirty by that two-line swap, and Sandcastle
refuses a dirty tree.

## Open questions for triage

- Sort the file list in the C locale, as the hash already does, so every
  environment writes the same Manifest. One line in the installer plus a test.
- The stale-file deletion compares the old and new lists after sorting both, so
  it is unaffected — confirm when fixing.
