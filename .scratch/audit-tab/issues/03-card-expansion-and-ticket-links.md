# 03: Card expansion and ticket links

**What to build:** Clicking a card on the Audit Records tab expands it in
place to show everything the title leaves out, as a readable key/value
layout: start and end timestamps, branch, base commit, the four-way token
breakdown (input, output, cache read, cache write), per-model tokens, cost
with its basis, completion (signaled vs iterations exhausted), inner
iterations, commit SHAs, reviewer lines changed, Claude Code CLI version,
and the per-iteration pointers (Claude session ids and transcript paths,
rendered as text, not links). Below the key/value layout, the raw JSON
record appears in a preformatted block, so fields from newer schema
versions stay visible before the tab learns to render them. Every optional
field renders only when present — a sparse or newer-schema record still
expands cleanly. A card's ticket name links to the existing card side
panel, the way the live Sandcastle tab's rows already do. Clicking an
expanded card collapses it again; expansion state survives the polling
refresh.

**Blocked by:** 02 (session grouping and totals — shares the card markup;
sequenced to avoid parallel edits to the same rendering code).

**Status:** done

- [ ] Clicking a card toggles an inline detail area; the toggle survives
      the 3-second polls.
- [ ] The detail area shows the remaining known fields as key/value pairs,
      each rendered only when present in the record.
- [ ] The raw JSON record renders in a preformatted block below the
      key/value layout.
- [ ] Transcript paths and session ids render as plain text.
- [ ] A card's ticket opens the existing card side panel, like the live
      Sandcastle tab's ticket links.
- [ ] A record missing optional fields, or carrying an unknown schema
      version, still expands without error, its unknown fields visible in
      the raw JSON.

## Comments

Completed by Sandcastle.
