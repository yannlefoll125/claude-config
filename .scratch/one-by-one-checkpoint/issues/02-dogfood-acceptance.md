# 02: Dogfood acceptance in the Config Repo

**What to build:** Nothing new — the spec's acceptance evidence. Run real walks
in this repo with the edited skill installed and confirm each ending behaves as
specified. Interactive by nature: a walk needs the user answering, so this
cannot run AFK and is never released to Sandcastle — it carries no `Type:` line
for that reason.

The installed skill may serve a stale cached body once after the sync: if the
old Checkpoint still appears, compare against the text on disk and retry in a
fresh session before judging.

**Blocked by:** 01 (Remove the Checkpoint from the one-by-one skill)

**Status:** done

- [x] A standalone walk of two or three points ended with the recap, the decisions on disk, and a named next step — the agent started no follow-up work
- [x] No final question appeared and the agent made no transcript read to measure context
- [x] "Reopen point N" after the recap brought back the one-point prompt with its marker, and the walk ended in a second recap with the decisions file updated
- [ ] A walk driven by the code-review fix skill, with one finding deferred, went on to file the deferred ticket without a prompt in between — waived at close: no review-fix run was made; the user files a bug if review-fix misbehaves

## Comments

2026-12-11 — First dogfood walk: standalone, three points, run in the session
that grilled this effort. The skill body served was the edited one (two-step
Finish), not a stale cached copy. The walk was restarted once from point A at
the user's request; the decisions below are from the second pass.

- **A** — `.sandcastle/audit.jsonl` has 42 uncommitted lines from the Sandcastle
  runs: **leave it**; the user commits it later.
- **B** — session-start drift on `.scratch/inbox/claude-config-refresh-claim.md`
  is a false positive (marker lines quoted in a code fence are read as a real
  Managed Block): **skipped, no action** — no ticket filed, note not edited.
- **C** — which review feeds the `review-fix` leg of this dogfood: **skipped** —
  no review chosen, so the last box above stays unexercised.

The boxes are left for the user to tick.

2026-12-11 — Reopen check: after the recap the user typed "reopen point A". The
one-point prompt came back with its marker (3/~3), and the walk ended through
Finish a second time. Decisions after the reopen:

- **A** — reopened, answered **skip**: no action, `.sandcastle/audit.jsonl`
  stays uncommitted. Replaces the earlier "leave it"; the outcome is the same.
- **B**, **C** — unchanged (both skipped).

2026-12-11 — Closed by the user ("wrap up"): the three exercised boxes ticked, the
review-fix box waived as noted on it.
