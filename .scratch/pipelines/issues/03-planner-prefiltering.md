# Planner pre-filtering

Type: grilling

## Question

Should the planner keep receiving all tickets and filtering them itself, or
should `main.mts` pre-filter mechanically via the kastellan tracker? Options:

1. **Status quo** — the plan prompt embeds every ticket (`find | cat`) and the
   planner filters by prose rules. Filtering can drift or hallucinate, but the
   planner sees out-of-scope tickets as context (e.g. a released ticket blocked
   by a still-`ready-for-human` one).
2. **Full mechanical** — `listReady(types)` selects what the plan prompt sees;
   the planner only infers dependencies. No scope hallucination, but blocked-by
   edges that cross into out-of-scope tickets become invisible.
3. **Middle shape** — mechanical work list + the full ticket set embedded as
   read-only context for dependency inference.

Resolve to: one of the three, or defer execution to a later effort (decide
yes/no/defer). Bias recorded at charting: defer if the answer is "yes but
risky".
