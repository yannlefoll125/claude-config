# 01: The loop honours a cap set in the thin entry

**What to build:** A project owner sets `maxParallelSandboxes` in the thin
entry, next to the cycle limit, and the loop never has more than that many
ticket sandboxes open at once, whatever handler opened them. Tickets beyond
the cap stay in the same cycle and wait for a slot, in the order they asked;
the loop prints the cap at start, a line when a ticket waits and a line when
it gets its slot. The cycle still has one planner run and one merge. With no
cap set, the loop behaves and prints exactly as it does today. A value that is
not a positive integer makes the loop refuse to start before the planner runs.

The cap is enforced by the loop, around the function it hands to handlers for
creating a ticket sandbox; handlers do not change. The limiter is its own small
module that knows nothing of Sandcastle or tickets.

Spec: `.scratch/parallel-cap/spec.md` (Implementation Decisions, all entries
except "Resolution" and "The flag", which are ticket 02; Testing Decisions).
Decisions: `.scratch/parallel-cap/decisions.md` (Q1 to Q5, Q7 to Q9). The spec
defines "ticket sandbox", "cap" and "slot".

**Blocked by:** None (can start immediately)

**Status:** done
**Labels:** Sandcastle

- [ ] The loop's options accept an optional `maxParallelSandboxes`; a thin
      entry without it still typechecks, and the typecheck-only consumer
      fixture sets it.
- [ ] With a cap below the number of planned tickets, the peak number of
      ticket sandboxes open at once never exceeds the cap, every planned
      ticket is still worked in the cycle, and the cycle merges once.
- [ ] With a cap of 1, tickets run strictly one after another, in plan order.
- [ ] Ticket sandboxes opened by two different handlers in one cycle share the
      cap.
- [ ] A one-shot run a handler makes through the handler context holds a slot
      for its duration.
- [ ] The planner, the merger and the reconciler run under a cap of 1.
- [ ] A slot is freed when a ticket sandbox closes, when a ticket fails, and
      when the creation of a ticket sandbox fails; closing twice frees it once.
- [ ] With a cap, the loop prints one line at start stating the cap and that
      it comes from the thin entry's option; one line when a request waits,
      naming the branch, the number open and the cap; one line when a waiting
      request gets its slot. A request served at once prints nothing new.
- [ ] With no cap, all tickets open at once and the output contains no cap
      line.
- [ ] `0`, a negative number and a fraction each make the loop refuse to
      start, before the planner runs, with a message stating the value and
      naming the thin entry's option as its source.
- [ ] The scripted fake Sandcastle can hold a run until the test releases it
      and reports the peak number of ticket sandboxes open at once; the
      behaviours above are tested through the loop's start function with it.
- [ ] The thin entry that `kastellan init` generates from the loop template
      shows the option as a commented line next to the cycle limit, and the
      init tests assert it. No file sets a value: not the template, not this
      repo's thin entry.
- [ ] The package README describes the option. The handler interface
      documentation says that a handler holding one ticket sandbox while
      opening a second, or making a one-shot run, can stall at a cap of 1.
- [ ] The release notes list the option under "Unreleased", not as a breaking
      change. The package version is not changed.
- [ ] The dashboard, the recorder and `status.json` are unchanged.

## Comments

Completed by Sandcastle.
