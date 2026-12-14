# Issue tracker: Local Markdown

Issues and specs for this repo live as markdown files in `.scratch/`.

## Conventions

- One feature per directory: `.scratch/<feature-slug>/`
- The spec is `.scratch/<feature-slug>/spec.md`
- Implementation issues are one file per ticket at `.scratch/<feature-slug>/issues/<NN>-<slug>.md`, numbered from `01` — never a single combined tickets file
- Triage state is recorded as a `Status:` line near the top of each issue file (see `triage-labels.md` for the role strings)
- A finished implementation ticket is closed by setting its `Status:` to `done` (`resolved` stays reserved for answered wayfinder questions)
- Comments and conversation history append to the bottom of the file under a `## Comments` heading
- `Blocked by:` lines reference ticket numbers within the same `issues/` directory

## Sub-efforts

A big effort addressed incrementally (e.g. a large Jira story used as an umbrella) may hold **sub-efforts**: self-contained buildable chunks nested one level below it. Sub-efforts don't recurse, and plain feature directories are untouched — nesting is opt-in for umbrella efforts only.

- Layout: `.scratch/<effort>/<sub-effort>/` with its own `spec.md` and `issues/<NN>-<slug>.md`, following the same conventions as a feature directory.
- Each sub-effort is self-contained: ticket numbering, blocking edges, and the frontier are scoped to its own `issues/` directory. A blocking edge that crosses sub-efforts is a sign the split is wrong; merge or re-cut instead.
- The sub-effort's spec references the parent's material (decision log, story, map) by path rather than restating it.
- Spin a sub-effort only for a chunk whose decisions have cleared enough to spec and build; the parent effort keeps absorbing ad-hoc work and open questions directly.

## When a skill says "publish to the issue tracker"

Create a new file under `.scratch/<feature-slug>/` (creating the directory if needed). When working a sub-effort, the sub-effort directory is the target.

Implementation tickets are published at `Status: ready-for-human` — this is this repo's "unless instructed otherwise" for `/to-tickets`' triage label. `ready-for-agent` is not a publishing status here; it means *released to the AFK loop*, and only `/to-sandcastle` sets it.

Implementation tickets also carry `Type: task` (added 2026-12-08). Both `/to-sandcastle` and the Sandcastle planner filter on it strictly, so wayfinder tickets (`Type: research`/`prototype`/`grilling`) can share an effort's `issues/` directory with implementation tickets. Tickets published before the `Type:` line existed are never released or planned as-is — add `Type: task` before re-releasing one.

## The AFK loop (Sandcastle)

`npm run sandcastle` works tickets whose `Status:` is `ready-for-agent` and whose `Type:` is `task`, and nothing else. The flow around it:

1. `/to-tickets` publishes at `ready-for-human`.
2. The user reviews, then `/to-sandcastle <effort>` releases tickets to `ready-for-agent`.
3. The Sandcastle merge phase closes each merged ticket: `Status: done` plus a closing comment.

For automation, a ticket's **id is its repo-relative path** (e.g. `.scratch/<feature>/issues/03-<slug>.md`) — numbers alone are only unique per effort. Its work branch is `sandcastle/` + the path segments between `.scratch/` and `/issues/` joined with `-`, plus the ticket number: `.scratch/review-fix/issues/02-dogfood.md` → `sandcastle/review-fix-02`.

## Standing effort: doc-upkeep

`.scratch/doc-upkeep/` is a standing effort that collects doc findings the Documenter and Reconciler must not act on (term-level glossary changes, ADR-worthy contradictions). Roles are defined in `doc-maintenance.md`.

- Tickets live at `.scratch/doc-upkeep/issues/NN-<slug>.md`, with the usual `NN-` numbering.
- Published at `Status: ready-for-human` with `Type: task`. The planner ignores them until the user releases one.
- Exception: the orchestrator backstop ticket is written at `Status: ready-for-agent` with no `Type` line.
- Writers: parallel Documenters (on their ticket branches), the serialized Reconciler, and the orchestrator backstop when the Reconciler leg fails.
- Accepted race: parallel Documenters may pick the same `NN`. Ids are paths, so nothing breaks; the user's review is where duplicates get deduped.

## When a skill says "fetch the relevant ticket"

Read the file at the referenced path. The user will normally pass the path or the issue number directly.

## Wayfinding operations

Used by `/wayfinder`. The **map** is a file with one **child** file per ticket.

- **Map**: `.scratch/<effort>/map.md` — the Notes / Decisions-so-far / Fog body.
- **Child ticket**: `.scratch/<effort>/issues/NN-<slug>.md`, numbered from `01`, with the question in the body. A `Type:` line records the ticket type (`research`/`prototype`/`grilling`/`task`); a `Status:` line records `claimed`/`resolved`.
- **Blocking**: a `Blocked by: NN, NN` line near the top. A ticket is unblocked when every file it lists is `resolved`.
- **Frontier**: scan `.scratch/<effort>/issues/` for files that are open, unblocked, and unclaimed; first by number wins.
- **Claim**: set `Status: claimed` and save before any work.
- **Resolve**: append the answer under an `## Answer` heading, set `Status: resolved`, then append a context pointer (gist + link) to the map's Decisions-so-far in `map.md`.
