# self-handoff scopes — design decisions

Extension of the `self-handoff` skill to handle parallel trains of work via
user-named scopes (jira keys, effort slugs, …). Decided in a one-by-one walk
on 2026-10-16; feeds `/to-spec`.

## Decisions

1. **Global train = peer default scope.** The global train is simply the
   unnamed scope, isolated like any scoped train. No umbrella index to keep
   in sync; continue mode discovers trains by listing handoff files on disk.

2. **File layout: root siblings.** Scoped handoffs live as
   `SELF_HANDOFF.<scope>.md` next to the global `SELF_HANDOFF.md` at the repo
   root. One glob finds all trains; one exclude pattern (`SELF_HANDOFF*.md`)
   in `.git/info/exclude` covers them; no migration of existing handoffs.

3. **Scope on create: sticky + explicit.** A session continued from a scoped
   handoff writes back to that scope by default; arguments can name a
   different scope; otherwise the global file. Protects the global train from
   accidental overwrite at the end of a scoped session.

4. **Continue with multiple trains, no scope named: roster.** Glob
   `SELF_HANDOFF*.md`; if more than one exists, present a roster (scope, date,
   one-line status from each header) and let the user pick. Exactly one file →
   continue it without asking. A named scope always continues that train.

5. **Lifecycle: finish deletes; flag stale; never auto-prune.** Finishing a
   train (nothing session-relevant left to hand off) deletes its file, as the
   skill does today. The continue roster flags trains that look stale (old
   date, referenced commits far behind HEAD). Deletion of abandoned trains is
   always a user decision.

## Context

- Current skill: `skills/self-handoff/SKILL.md` — single `SELF_HANDOFF.md`
  slot, overwritten on every create; that's what makes parallel trains
  impossible today.
- Unchanged by this extension: step 1 (durable knowledge to long-term docs
  first), the doc-review touched-files section, secret redaction, the
  orient-don't-act continue stance.
