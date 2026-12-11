---
status: accepted
---

# A Migration reads Residue, and the Intent holds only what Apply converges

Amends [ADR-0010](./0010-setup-decides-and-a-deterministic-apply-writes.md). Three things
ADR-0010 set are changed, all for the same reason: the **Intent** is a long-term record,
and it was costing more to keep than it should.

**Setup reads Residue during a Migration.** ADR-0010 rejected synthesising an Intent from
observed state as guesswork, so an existing Subscriber gained its Intent from the standard
answers and lost every choice the user did not remember to restate — an armed hook was
disarmed, kept notifications were turned off. Now **Setup**'s first run on a Target that
has **Residue** but no Intent is a **Migration**: it checks a candidate Intent against the
Target, proposes an Intent that preserves what the Target already does, and writes nothing
until the user confirms. **Apply** still never synthesises an Intent: without one it
touches nothing. It only reports that Residue exists, and compares a candidate it is
handed. The guess ADR-0010 feared is replaced by evidence plus a confirmation.

**The mattpocock answers leave the Intent.** ADR-0010 had Setup record every choice there.
Apply never read those answers and nothing checked them against the docs they produced,
which are tracked while the Intent is usually excluded. The docs are the record;
`install-mattpocock` owns its answers and reads them back from the docs. The Intent is
then exactly what Apply converges.

**`model` gains a policy value.** A concrete model in every Intent meant a new model was
an edit per Target. `"suite-default"` is resolved by Apply from one value shipped in the
Payload, and is Setup's standard answer. Apply still writes an explicit model into the
project's settings, so the pin [ADR-0004](./0004-setup-deploys-project-local-and-leaves-no-git-trace.md)
wants — visible from the Host, independent of a Sandbox's home — stays.

## Considered Options

- **Treating the Intent as a one-time seed** — rejected. It would still write the model
  into project settings and still shadow the user-level choice, while giving up the
  record and the drift check.
- **Leaving `model` unmanaged** so the user-level setting governs — rejected. It gives up
  the project-level pin.
- **Setup inferring the Intent by reading settings itself** — rejected in favour of
  Apply's check against a candidate: detection stays deterministic and tested, and the
  agent only presents it.
- **Standard answers winning in a Migration** unless the user objects — rejected. A
  missed line would silently drop a deliberate choice; the point of a Migration is that a
  plain "yes" changes nothing the Target does.

## Consequences

`model` is the one key where the existing value does not win in a Migration: the proposal
says `suite-default`, or every old Subscriber would stay pinned to the model the earlier
Setup wrote. A policy cannot be read back from an outcome, so `permissionMode` is never
taken from Residue either.

An absent setting is evidence too. The earlier Setup wrote notifications off and the
statusline by default, so their absence in Residue means the user declined them.

Docs the earlier mattpocock setup wrote carry no markers and stay forked through a
Migration. Bringing them under management is a separate, explicit step.

A Target that already has an Intent naming a concrete model stays pinned until its user
switches it. Nothing rewrites an Intent unasked.
