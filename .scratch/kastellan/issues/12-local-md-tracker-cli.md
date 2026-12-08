# 12: local-md tracker CLI (list / view / close)

Type: task
Status: done

Spec: `../spec.md` (Implementation Decisions: tracker interface, agent-facing
half). Conventions it reads: the local markdown tracker described in this
repo's agent docs (feature directories with per-ticket files, `Status:` /
`Type:` / `Blocked by:` lines, comments appended under a Comments heading).

**What to build:** The three agent-facing tracker commands as a CLI shipped
in the package, runnable inside a sandboxed worktree against the project's
markdown tickets: list open tasks as JSON (at least id, title, status, and
blocked-by edges — id is the ticket's repo-relative path), view one ticket by
id, close one ticket by id (set the done status and append a closing
comment). The tracker root comes from the shared config (default `.scratch`).
These are the exact strings `kastellan init` later substitutes into prompts
(ticket 14), so each must be a single shell command.

**Blocked by:** 08 (workspace + package skeleton).

- [ ] Each command runs as one shell invocation of the package CLI
- [ ] List emits a JSON array of open (not done/resolved) tickets with id,
      title, status, and blocked-by edges; tickets without a status line are
      surfaced, not hidden
- [ ] View prints the ticket body; close writes the done status and a closing
      comment, idempotently
- [ ] Bash-suite tests run the CLI against a fixture tracker tree (prior art:
      the board test's fixture) and assert on JSON output and file mutations,
      including bold-vs-plain status lines
- [ ] Tracker root is overridable via config/env (`KASTELLAN_TRACKER_ROOT`)

## Comments

Completed by Sandcastle.
