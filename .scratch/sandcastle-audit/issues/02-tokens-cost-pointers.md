# 02: Token totals, estimated cost, and primary-source pointers

**What to build:** Each audit record gains true token totals and a flagged
cost estimate, parsed from the final stream-json `result` line of every
inner Claude call via the per-agent stream-event hook the entrypoint already
uses. Never use the library's returned `usage` field (last assistant message
only, not a total). Summed per agent run: token counts by type (input,
output, cache read, cache write) and by model; estimated cost in USD with an
explicit basis field marking it a Claude-Code-reported estimate; the Claude
Code CLI version; and, per inner iteration, the Claude session id and
transcript path so an auditor can re-derive everything from primary sources.

Spec: `.scratch/sandcastle-audit/spec.md`.

**Blocked by:** 01 (Audit log walking skeleton).

**Status:** done

- [ ] Records from a real session carry summed token usage by type and by
      model, `estimated_cost` with its basis field, the CLI version, and
      session id + transcript path pointers for every inner iteration.
- [ ] Seam test feeds fabricated raw stream lines (several `result` lines
      per agent, multiple models) and asserts: correct sums, per-model
      breakdown, cost present and flagged, version captured, pointers
      collected in order.
- [ ] Malformed, partial, or missing `result` lines degrade the record
      (fields absent or partial) without throwing or failing the run.

## Comments

Completed by Sandcastle.
