# Spec: Cap the loop's parallel ticket sandboxes

Status: ready-for-agent

Written 2026-12-17 from the grilling session of the same day. The nine
decisions and the facts they rest on are in
`.scratch/parallel-cap/decisions.md`; this spec references them as Q1 to Q9
and does not restate their reasoning.

Terms used here:

- **Ticket sandbox**: a Sandcastle sandbox a handler opens to work a ticket,
  with its own worktree and branch. This is not the glossary's **Sandbox**
  (the environment Claude Code runs in); the spec always says "ticket sandbox"
  for the first and never uses the bare word for it.
- **Cap**: the largest number of ticket sandboxes the loop lets be open at the
  same time.
- **Slot**: one unit of the cap. An open ticket sandbox holds one slot.
- **Settings file**: the gitignored per-machine file `.sandcastle/.kastellan.env`.
- **Thin entry**: the project's own `.sandcastle/main.mts`.

## Problem Statement

The loop starts every ticket the planner returns for a cycle at the same time.
Each one opens a ticket sandbox: a git worktree, a copy of `node_modules`, a
dependency install, then agents that edit, run tests and call the model. When
I release ten independent tickets, ten of these run at once. The machine slows
to a crawl or runs out of disk, and ten agents draw on my account's rate and
session limits together. I have no way to say "at most three at a time", and my
two machines do not have the same capacity.

## Solution

The loop accepts a cap. With a cap of N, at most N ticket sandboxes are open at
any moment, whatever handler opened them. Tickets beyond the cap stay in the
same cycle and wait for a slot; the loop prints when one waits and when it
starts. The cycle still has one planner run and one merge.

I set the cap in the thin entry for the project, or per machine through a
command-line flag, an environment variable or a line in the settings file. With
no cap set anywhere, the loop behaves exactly as it does today.

## User Stories

1. As a loop user, I want to cap how many ticket sandboxes are open at once, so that a large release does not overload my machine.
2. As a loop user, I want the same cap to limit how many agents draw on my account at once, so that a large release does not exhaust my rate or session limit in one burst.
3. As a loop user, I want tickets beyond the cap to wait inside the same cycle, so that capping costs no extra planner run and no extra cycle.
4. As a loop user, I want every planned ticket of a cycle to still be worked in that cycle, so that a cap changes the pace and not the outcome.
5. As a loop user, I want the merge to happen once, after all tickets of the cycle are done, so that the merge phase works as it does today.
6. As a loop user, I want the cap to count ticket sandboxes from every handler together, so that the number I set is the real total on my machine.
7. As a loop user, I want the documentation handler's ticket sandbox to count as one slot, so that documentation work does not push the total over the cap.
8. As a loop user, I want the planner, the merger and the reconciler to run whatever the cap is, so that a low cap never blocks the loop's own steps.
9. As a loop user, I want a slot freed as soon as a ticket sandbox closes, so that the next waiting ticket starts without delay.
10. As a loop user, I want a slot freed when a ticket fails or its ticket sandbox cannot be created, so that one failure does not shrink the cap for the rest of the cycle.
11. As a loop user, I want waiting tickets to get slots in the order they asked, so that the planner's order is the order of work.
12. As a loop user, I want the loop to stay unlimited when I set no cap, so that upgrading kastellan changes nothing for me.
13. As a project owner, I want to set the cap in the thin entry next to the cycle limit, so that the project has a tracked default.
14. As a user of two machines, I want to set a different cap per machine in the settings file, so that each machine runs what it can carry without my editing a tracked file.
15. As a loop user, I want an environment variable to override the settings file, so that I can change the cap for one shell session.
16. As a loop user, I want a command-line flag to override everything else, so that I can change the cap for one run.
17. As a loop user who runs the loop elsewhere, I want the cap I set in the main repo's settings file to apply to the loop in the run copy, so that running elsewhere needs no second setting.
18. As a loop user, I want the loop to print the cap in force and where it came from when it starts, so that I know which setting won.
19. As a loop user, I want the loop to print nothing about a cap when none is set, so that an uncapped run reads as it does today.
20. As a loop user, I want a line when a ticket waits for a slot, with the number running and the cap, so that a capped loop does not look stalled.
21. As a loop user, I want a line when a waiting ticket gets its slot, so that I can follow progress in the console.
22. As a loop user, I want the loop to refuse to start on a cap of zero, a negative number, a fraction or a non-number, so that a typo never silently removes the protection.
23. As a loop user, I want that refusal to name the source of the bad value, so that I know which setting to fix.
24. As a loop user, I want that refusal to come before the planner runs, so that a bad setting costs no model call.
25. As a handler author, I want the cap enforced by the loop and not by my handler, so that my handler needs no code for it.
26. As a handler author, I want the handler interface documentation to say that holding one ticket sandbox while opening a second can stall at a cap of one, so that I do not write a handler that deadlocks.
27. As a new kastellan user, I want the entry that `kastellan init` generates to show the cap option as a commented line, so that I discover it without reading the source.
28. As a consumer of the published package, I want the new option to be optional in the loop's options type, so that my existing thin entry still typechecks.
29. As a reader of the release notes, I want the new option, flag and variable listed, so that I know they exist after upgrading.
30. As a dashboard user, I want the dashboard to keep working unchanged, so that this change carries no risk for it.

## Implementation Decisions

- **Where the cap is enforced (Q3).** In the loop, around the function it hands to handlers for creating a ticket sandbox. A slot is taken before the ticket sandbox is created and freed when it is closed. Handlers and the handler interface's signature do not change.
- **The limiter is a deep module.** One small module with one job: given a cap, hand out slots first-come and let callers wait. Its interface is "acquire a slot, get back a release function"; it knows nothing of Sandcastle, tickets or handlers. With no cap it is absent or a pass-through.
- **Freeing a slot.** Closing the ticket sandbox frees its slot. A failed creation frees the slot before the error reaches the handler. Closing twice, or closing and disposing, frees the slot once.
- **What counts.** Every ticket sandbox a handler opens through the handler context. A one-shot run a handler makes through the handler context without opening a ticket sandbox also holds a slot for its duration; no shipped handler does this today (see Further Notes). The loop's own planner, merger and reconciler runs never take a slot.
- **Queue inside the cycle (Q2).** The plan is not cut. All planned tickets are dispatched as today; those that find no free slot wait. Handlers still run concurrently with each other and the task handler still starts all its tickets at once; the waiting happens at the creation of the ticket sandbox.
- **Order (Q8).** Slots are granted in the order they were asked for.
- **The option (Q5).** An optional loop option named `maxParallelSandboxes`, beside the cycle limit. Absent means no cap from the thin entry.
- **Resolution (Q6).** First match wins: the `--max-parallel` flag on the loop's command line, then the `KASTELLAN_MAX_PARALLEL` environment variable, then the loop option. The settings file is not read by the loop: the run-elsewhere launcher already loads the file's `KASTELLAN_*` lines into the environment without overriding a set variable, so a `KASTELLAN_MAX_PARALLEL=` line arrives as the environment variable. This gives the chain flag, environment, settings file, thin entry. A thin entry that does not wrap the loop in the launcher gets no settings-file support.
- **The flag.** Read from the same argument list as the pipeline selection flag, in both the two-argument and the `=` form. It must not disturb the pipeline selection flag or the launcher's run-directory flag.
- **Validation (Q8).** The resolved value must be a positive integer. Anything else (`0`, `-1`, `2.5`, `abc`, an empty string, a flag with no value) is a refusal of the kind the loop already raises for a bad pipeline selection: raised before the planner runs, with a message that states the value and its source (the flag, the variable, or the thin entry's option). Only the winning source is validated. There is no value that means "unlimited".
- **Default (Q4).** No cap from any source means no limiter and today's behaviour, including today's console output.
- **Console output (Q7).** With a cap: one line at start stating the cap and its source; one line each time a request has to wait, naming the branch, the number of open ticket sandboxes and the cap; one line when a waiting request gets its slot. A request that gets a slot at once prints nothing new.
- **Dashboard and recorder (Q7).** Unchanged. A waiting ticket has no agent record until its ticket sandbox starts.
- **Init template (Q9).** The loop template's thin entry gains one commented line showing the option, next to the cycle limit. No file sets a value: not the template, not this repo's thin entry.
- **Documentation.** The package's README gains the option, the flag, the variable and the settings-file line where it describes the loop options and the per-machine settings. The handler interface documentation gains the stall warning of story 26. The release notes gain an entry under "Unreleased"; it is not a breaking change.
- **Reaching this repo's loop.** The change is in the package source, so this repo's loop gets it only when the pin advances (ADR 0013). The package version is not touched by the ticket.

## Testing Decisions

- A good test here starts the loop as a thin entry does and asserts on what a user can observe: how many ticket sandboxes were open at once, the order they opened in, the console lines, the refusal message, whether the planner ran. It does not reach into the limiter.
- **Main seam (existing): the loop's start function driven with the scripted fake Sandcastle**, as the loop tests do today in a temporary git repository with a fixture tracker. The fake needs two additions: a scripted run that holds until the test releases it, and a record of the peak number of ticket sandboxes open at once (its log already records each creation and close).
- Behaviours to cover at the main seam:
  - no cap: all tickets open at once, and the output has no cap line;
  - cap below the ticket count: the peak never exceeds the cap, every ticket is still worked, and the cycle merges once;
  - a cap of 1 runs tickets strictly one after another, in plan order;
  - a slot is freed by a ticket that fails and by a ticket sandbox whose creation fails;
  - two handlers in one cycle share the cap;
  - the planner and the merger run under a cap of 1;
  - precedence: flag over variable over loop option, each proven by the start line's stated source;
  - the flag in both forms, together with the pipeline selection flag;
  - each bad value refuses before the planner runs and names its source;
  - the waiting line and the got-a-slot line appear for a waiting ticket and not for one that starts at once.
- **Second seam (existing): the `kastellan init` command line** in a throwaway project, as the init tests do. One assertion: the generated thin entry contains the commented option line.
- **Third seam (existing): the typecheck-only consumer fixture.** The fixture thin entry sets the option, proving it is part of the published options type; a fixture without it keeps compiling.
- **No new seam.** The settings-file leg needs no test of its own: that the launcher passes the settings file's `KASTELLAN_*` lines to the loop's environment, and that a set variable wins, is already covered by the run-elsewhere tests with a placeholder variable.
- Prior art: the loop tests and their driver (stub handlers, the scripted fake, a JSON summary on the last line), the refusal tests for the pipeline selection flag, the init tests, the consumer fixtures.
- The implementer runs only the tests covering the change: the loop tests, the init tests and the consumer typecheck. The full suite runs at the release gate.

## Out of Scope

- Showing waiting tickets on the dashboard as queued (recorder, `status.json`, the page).
- Per-handler or per-pipeline caps, and any key in the pipeline table.
- Cutting the plan to the cap and deferring the rest to the next cycle.
- Limiting how many branches merge per cycle, or any other change to merge-conflict handling.
- A value meaning "unlimited", and any way for a machine to lift a cap set in the thin entry other than a larger number.
- Reading the settings file from the loop itself.
- Setting a cap in this repo's thin entry or settings files; each machine's value is the user's to set after the pin advances.
- Advancing the pin and publishing the release.

## Further Notes

- One point was settled while writing this spec and not in the grilling: a one-shot run made by a handler through the handler context also holds a slot. It follows from Q1 (the cap counts what loads the machine and the account, and such a run opens a ticket sandbox of its own) and no shipped handler is affected. If the user disagrees, drop that sentence; nothing else depends on it.
- The stall of story 26 is real only for a handler that opens a second ticket sandbox, or makes a one-shot run, while holding a slot. Neither shipped handler does.
- Because slots are taken at creation, the per-ticket set-up (worktree, `node_modules` copy, install) is capped too, which is the larger part of the machine load.
- After the pin advances, the per-machine set-up is one line, `KASTELLAN_MAX_PARALLEL=<n>`, in each machine's settings file.
