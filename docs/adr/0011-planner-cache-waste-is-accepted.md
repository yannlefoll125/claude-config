---
status: accepted
---

# Planner prompt-cache waste is accepted at current scale

An audit of `.sandcastle/audit.jsonl` (2026-12-08, 3 loop sessions, 35 records) found the
Sandcastle planner accounts for ~74% of the loop's estimated spend (~$0.59–0.94 per run,
API-equivalent) while producing a few hundred output tokens per cycle. The cause is
structural prompt-cache waste, fully diagnosed below. We decided to change nothing: the
loop runs a few sessions a day on a Max subscription, well inside the plan's Fable share,
and this project is not expected to scale. The diagnosis and the ranked fixes are recorded
so nobody has to re-derive them.

## Diagnosis (verified against transcripts and official docs, 2026-12-08)

- Each planner run is a fresh single-turn `claude -p` session on `claude-fable-5`: one
  ~57 KB prompt in, one short answer out. A cache write on a single-turn session can never
  pay off within the session; the only possible payoff is cross-session.
- Cross-session reuse never happens: every run cache-reads exactly the ~15.5k-token static
  core (system prompt + tools) and re-writes ~28–45k tokens at the 1h-TTL premium
  (2× input price; the arithmetic reproduces the recorded `estimatedCost` to the third
  decimal). The harness's own prompt is ~94% byte-stable between cycles (only ticket
  `Status:` lines flip), so the invalidator sits in Claude Code's dynamic context region —
  chiefly the **git status snapshot**, which necessarily changes every cycle because the
  loop commits. The docs name this exact failure mode: "Sequential sessions share the
  prefix only when the git status snapshot taken at startup matches"
  (code.claude.com/docs/en/prompt-caching.md, Cache scope).

## Considered options (deferred, ranked by effort-to-payoff)

Per-run figures scale from the measured $0.59 baseline; all are per-planner-spawn env
changes in the harness unless noted.

1. **`CLAUDE_CODE_DISABLE_GIT_INSTRUCTIONS=1`** on the planner spawn (~$0.33/run, ~45%
   off). Removes the git status snapshot (and built-in commit/PR instructions — free for
   the planner, which never commits; do not set it for implementer/merger). Verify by
   watching `cacheRead` in cycle-2+ planner audit records jump from 15,514 to ~29k; the
   docs don't document default breakpoint placement, so this needs the empirical check.
2. **`CLAUDE_CODE_PROMPT_CACHE_TTL=5m`** on the planner spawn (~36% off alone, ~63%
   stacked with 1). Drops the write premium from 2× to 1.25×; harmless while cross-cycle
   reuse is broken. Planner-only — implementers run up to 11 min and would lose cache to
   a 5m TTL. `DISABLE_PROMPT_CACHING=1` also exists but is strictly worse (~24%): it
   forfeits the static-prefix read discount.
3. **Resume one planner session per loop run** (`--resume`, cycle-1 full backlog then
   per-cycle deltas; ~$0.08/run, ~85% off). Biggest lever, but makes the planner stateful
   (anchoring on earlier cycles), puts a completeness burden on the deltas, and breaks the
   audit writer's one-session-per-record assumption. Scope to one loop run — never across
   runs (TTL expiry, compaction risk).
4. **`--system-prompt-file` with `__SYSTEM_PROMPT_DYNAMIC_BOUNDARY__`** (v2.1.275+): full
   control of the prefix and explicit cache-breakpoint placement, at the cost of owning
   the planner's entire prompt. Reserve option.

Independent of caching: the ticket dump re-sends closed tickets in full (trimming them
shrinks every rewrite), and the planner's job — pick the next unblocked ticket — likely
doesn't need Fable at all (Sonnet would cut the same waste ~5×).

## Revisit when

The loop runs often enough that `/usage` shows Fable-share pressure on the Max plan, or
planner cost per run grows past ~$1 (it scales with repo context: already $0.59 → $0.94
as context grew). Note: how subscription limits weight cache writes/reads is undocumented;
all dollar figures are API-equivalent proxies from `estimatedCost`.
