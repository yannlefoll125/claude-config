# Draft: reviewer runs die at sandbox setup in parallel Sandcastle cycles

Status: needs-triage
Date: 2026-12-11
Author: Claude (session: intent-migration release)

## What happens

In a cycle that runs several tickets in parallel, a reviewer run sometimes fails
in under 110 ms, before the agent starts: its log stops at "Setting up sandbox".
The pipeline is rejected, the branch is left out of that cycle's merge, and a
later cycle re-plans the ticket, re-runs an implementer that finds nothing to do,
and reviews it then. Nothing merges unreviewed; the cost is one or two extra
cycles per affected ticket.

Seen on 2026-12-11 (`intent-migration` 02 twice, 05 once) and on 2026-12-08
(`kastellan` 09). Counted from `.sandcastle/audit.jsonl` over both sessions:

| Reviewer position in a parallel cycle | Outcome |
|---|---|
| First pipeline to reach review | 6 of 6 succeeded |
| Any later pipeline | 4 of 7 failed, all in under 110 ms |

## Cause

Confirmed from the orchestrator's console output of the 2026-12-11 run and the
sandcastle 0.19.0 bwrap provider's code. The console lines were:

    ✗ …/02-apply-reports-residue.md (sandcastle/intent-migration-02) failed: ExecError: Command failed (exit 1): git config --global --add safe.directory "…/worktrees/sandcastle-intent-migration-02"
    bwrap: Can't find source path /workspaces/claude-config/.git/worktrees/sandcastle-one-by-one-checkpoint-01: No such file or directory

- When a sandbox is created, the bwrap provider fixes its mount list for the
  sandbox's whole life. To protect git's control files it mounts, for **every**
  worktree registered in the repository at that moment, that worktree's
  bookkeeping directory under `.git/worktrees/` — siblings included.
- When a sibling pipeline finishes, its sandbox is closed and its worktree is
  removed, and that bookkeeping directory disappears.
- Every command the surviving sandbox starts afterwards launches a new bwrap
  process with the old mount list, and bwrap refuses to start because a mount
  source is gone. An agent already running is not affected, which is why the
  implementer finishes and it is the next run in that sandbox — the reviewer —
  that dies on its first command.
- Whether a sandbox is exposed depends on creation order: it only lists siblings
  whose worktrees already existed when it was created. That is why later
  reviewers fail only some of the time.
- A failed pipeline closes its sandbox too, so one failure can cause the next:
  on 2026-12-11 ticket 05's reviewer failed on the missing directory of ticket
  02, whose pipeline had just failed for the same reason.

## Facts gathered for a fix (2026-12-11)

- No upgrade fixes it: 0.19.0 is the latest published version of the library.
- The exposure is wider than siblings. The provider lists every worktree
  registered in the repository when a sandbox is created, so removing any of
  them while Sandcastle runs — an agent worktree created outside the loop, for
  example — breaks the sandboxes that listed it. Closing siblings late does not
  cover that case; retrying the failed leg in a fresh sandbox would.
- Closing later does not affect carrying work across cycles. A closed sandbox's
  worktree is removed when it has no uncommitted changes, and the next cycle
  recreates it from the branch, as happens today.
- The orchestrator's main file is a top-level script with no test that drives
  it; its ported copy under the tests is typecheck-only. The scripted fake of
  the library used by the kastellan tests already records each sandbox's close.
  Prior art for making orchestration testable is the doc-maintenance module,
  which was extracted from the main file and is tested through that fake.

## Open questions for triage

- **Cheapest fix on our side:** close a cycle's sandboxes only after every
  pipeline of the cycle has settled, instead of in each pipeline's own cleanup.
  All sibling directories then exist for as long as any sandbox can start a
  command. Check it against the reuse of a branch's worktree across cycles.
- This is a defect in the library's bwrap provider and worth reporting upstream:
  a sandbox should not fail because an unrelated worktree was removed.
- Record the rejection reason in the audit record or a session log. It took the
  terminal scrollback to diagnose this; nothing on disk had the error text.
- The merge-per-finished-pipeline idea in `cycle-join-latency.md` would make
  this worse unless the sandbox lifetime is fixed first.
