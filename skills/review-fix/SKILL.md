---
name: review-fix
description: Work a code review's findings — verify and auto-apply the ones that need no decision, walk the judgment calls one by one; deferrals become tickets.
argument-hint: "optional findings source (file, PR, commit) — omit to work the findings already in context"
disable-model-invocation: true
---

Work the findings of a code review the user has already looked over: fix what needs no decision, walk what does. Findings are format-agnostic — a finding is a location, a claim, and usually a proposed fix, whatever produced it (a review skill, an ultra review, a pasted PR review). Instructions for this skill in the project's CLAUDE.md override any default below. Committing stays with the commit flow: leave every applied fix uncommitted.

1. **Gather.** No arguments: work the findings list already in the conversation. Arguments: treat them as the findings source — read the file, PR, or commit they name — and work that list. Announce the count in your first line. Neither yields findings → say so and stop.
2. **Split** each finding into *auto* or *walk*. Indicators that a finding needs no decision: the defect is confirmed at the quoted location; there is one obvious repair; the repair preserves every public API, documented behavior, spec intent, and test expectation. Weigh the indicators with judgment — they are guidelines, not a checklist gate. One hard rule: when in doubt, walk it.
3. **Auto pass.** For each auto finding, re-verify the evidence at its quoted location: it holds → apply the fix; the defect is gone → report the finding as obsolete and leave the code alone. After the pass, run the project's known cheap checks (tests, build) and report the result either way. Summarize the pass in a few lines of chat; the diff is the only record of applied fixes.
4. **Judgment walk.** Drive the walk findings through the `one-by-one` skill — each point presents the finding's evidence with its proposed fix as the recommended option. Map the decision: a chosen fix → apply it immediately, that turn, so later points are decided against the current tree; "fine as is" → record wontfix with the user's reason; "not now" → defer (step 5). The walk's Adapt rule covers a decision that invalidates an already-applied fix; its Finish step persists the decisions.
5. **Defer.** File each "not now" finding as a ticket per the project's issue-tracker conventions (`docs/agents/issue-tracker.md` where present; otherwise one markdown file per finding under `.scratch/<slug>/issues/`), in the reviewed feature's existing directory; when no feature directory serves the review, create one under a slug named for the review.

Done when every finding is fixed, reported obsolete, wontfixed with a reason, or deferred to a ticket.
