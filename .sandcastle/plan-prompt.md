# TICKETS

Here are this repo's tickets, each as its repo-relative path followed by its content (tracker conventions: `docs/agents/issue-tracker.md`):

<tickets>

!`find .scratch -path '*/issues/*.md' -print -exec cat '{}' \;`

</tickets>

A ticket's **id is its path**. Work only tickets whose `Status:` line is `ready-for-agent` AND whose `Type:` line is `task`; every other status (`ready-for-human`, `done`, `needs-triage`, ...) and every other or missing type (`research`, `prototype`, `grilling` — wayfinder tickets) is out of scope — treat those tickets as context, never as work.

# TASK

Analyze the in-scope tickets and build a dependency graph. An explicit `Blocked by:` line is authoritative — its numbers name tickets in the same `issues/` directory. Add inferred edges on top: a ticket B is **blocked by** ticket A if:

- B requires code or infrastructure that A introduces
- B and A modify overlapping files or modules, making concurrent work likely to produce merge conflicts
- B's requirements depend on a decision or API shape that A will establish

A blocker that is out of scope (e.g. still `ready-for-human`) still blocks: its dependent is not workable yet.

A ticket is **unblocked** if it has zero blocking dependencies on other non-`done` tickets.

For each unblocked ticket, derive the branch name from its path: `sandcastle/` + the directory segments between `.scratch/` and `/issues/` joined with `-`, plus `-` and the ticket's number. Example: `.scratch/review-fix/issues/02-dogfood-acceptance.md` → `sandcastle/review-fix-02`. This must be deterministic so that re-planning the same ticket always produces the same branch name and accumulated progress is preserved.

# OUTPUT

Output your plan as a JSON object wrapped in `<plan>` tags:

<plan>
{"issues": [{"id": ".scratch/review-fix/issues/02-dogfood-acceptance.md", "title": "Dogfood acceptance", "branch": "sandcastle/review-fix-02"}]}
</plan>

Include only unblocked tickets. If every in-scope ticket is blocked, include the single highest-priority candidate (the one with the fewest or weakest dependencies).

Always emit the `<plan>` tags, even when there is nothing to do. If there are no tickets to work on at all, output `<plan>{"issues": []}</plan>` so the run can exit cleanly.
