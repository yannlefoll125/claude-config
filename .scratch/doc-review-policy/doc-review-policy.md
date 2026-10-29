# Upstream changes: doc-review skill pair (claude-config repo)

Gathered 2026-10-12 in product-configurator during the J-2427 doc-review
walk. The claude-config repo is not mounted in this VM, so the changes are
collected here for Yann to apply upstream; the local copies under
`.claude/skills/` pick them up on the next `claude-config-install` run.
Insertion anchors use section headings of the deployed copies — verify
against upstream HEAD before applying.

## Motivation

Two policy gaps surfaced while working a full-sweep backlog:

1. **Living docs vs. records.** The sweep held closed specs and decision
   logs to HEAD and filed line-level staleness tickets against them. A
   closed spec is a record: valuable *because* it is frozen. Holding its
   body current is wasted effort; the only real defect is a reader being
   unable to tell it's historical. (Evidenced by the walk's own rulings:
   "annotate once, don't rewrite 11 historical lines"; "supersession
   banner, not a body update".)
2. **Fix for the future.** Docs that pin themselves to codebase state —
   line numbers, counts, incidental file/method/script names the reader
   doesn't act on — WILL go stale again. Correcting such a reference just
   re-arms the trap; the fix is to drop the specificity. Operational
   specificity (commands, config keys, setup steps a reader executes)
   stays.

## Change 1 — doc-review-gather: new section "Living docs vs. records"

Insert between "The doc set" and "Defect taxonomy":

> ## Living docs vs. records
>
> Sort every in-scope doc into one of two kinds before checking claims:
>
> - **Living docs** describe the present system — README, AGENTS.md /
>   CLAUDE.md, CONTEXT.md, guides under docs/, anything a reader acts on
>   at HEAD. The full taxonomy applies; staleness is a defect.
> - **Records** capture a decision or effort at a point in time — closed
>   specs, decision logs, ADRs, closed issue files, post-mortems. A record
>   is valuable *because* it is frozen: its body is never held to HEAD,
>   and drift from current code is not a defect there. The only staleness
>   a record can have is a missing marker: it was superseded or closed and
>   a reader can't tell. File that (one ticket per record, proposing a
>   status line or supersession pointer) and skip the body's claims.
>
> Classify by function, not location: a spec driving current work is
> living and becomes a record when it closes; an ADR is a record from
> birth.

## Change 2 — doc-review-gather: over-specificity paragraph

Append after the "Defect taxonomy" category list:

> Over-specificity is a defect even while the text is still true: line
> numbers, element counts, and incidental file/method/script names the
> reader doesn't act on WILL go stale. File it as **noise** when the
> detail carries no load, or fold it into the stale/wrong ticket it
> decorates — either way the proposed fix is to drop the specificity, not
> refresh it. Operational specificity stays: commands, config keys, setup
> steps a reader executes.

## Change 3 — doc-review-fix: future-proofing principle

Insert after the skill's opening paragraph (before step 1):

> Fixes aim to make the doc more future-proof, not merely true at today's
> HEAD. When a defective claim hinges on an over-specific reference — a
> line number, a count, an incidental file/method/script name, a pointer
> to an example file — drop the specificity rather than correct it; keep
> the specificity readers act on (commands, config keys, setup steps). A
> record (closed spec, decision log, ADR) never gets its body rewritten:
> its fix is a status line or supersession pointer at the top.

## Follow-up once applied

- Re-triage any open backlog against the new policy: record-body staleness
  tickets close as wontfix-by-policy; proposed fixes that "correct" brittle
  references become de-specifications.
- The product-configurator memory `docs-prefer-despecified-references`
  becomes redundant with the skill text once deployed there.
