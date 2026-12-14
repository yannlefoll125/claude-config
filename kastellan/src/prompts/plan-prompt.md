# TICKETS

Pipelines selected for this run (for information): {{PIPELINES}}

## Work list

Each ticket is its path followed by its content. A ticket's **id is its path**. These are the only tickets you may plan: they are open, released and unblocked by their explicit `Blocked by:` lines already.

<work-list>

{{WORK_LIST}}

</work-list>

## Context

Other open tickets, for information only. Never plan them.

<context>

{{CONTEXT}}

</context>

# TASK

Plan only tickets from the work list. Explicit `Blocked by:` edges are already applied: every work-list ticket is unblocked by them. Infer further edges, among work-list tickets and from context tickets: a ticket B is **blocked by** a ticket A if:

- B requires code or infrastructure that A introduces
- B and A modify overlapping files or modules, making concurrent work likely to produce merge conflicts
- B's requirements depend on a decision or API shape that A will establish

A work-list ticket blocked by an open context ticket is not workable yet. A work-list ticket blocked by another work-list ticket waits for it.

A ticket is **unblocked** if it has no remaining blocking dependency.

For each unblocked ticket, derive the branch name from its path: `sandcastle/` + the directory segments between `.scratch/` and `/issues/` joined with `-`, plus `-` and the ticket's number. Example: `.scratch/review-fix/issues/02-dogfood-acceptance.md` → `sandcastle/review-fix-02`. This must be deterministic so that re-planning the same ticket always produces the same branch name and accumulated progress is preserved.

# OUTPUT

Output your plan as a JSON object wrapped in `<plan>` tags:

<plan>
{"issues": [{"id": ".scratch/review-fix/issues/02-dogfood-acceptance.md", "title": "Dogfood acceptance", "branch": "sandcastle/review-fix-02"}]}
</plan>

Include only unblocked work-list tickets. If every work-list ticket is blocked, include the single highest-priority candidate (the one with the fewest or weakest dependencies); you may override inferred edges for this, never explicit ones, and you pick only from the work list.

Always emit the `<plan>` tags, even when there is nothing to do: `<plan>{"issues": []}</plan>`.
