# Spec: Intent migration, scope and model policy

Status: ready-for-human

Decisions record: `decisions.md` beside this spec (2026-12-11 grilling), and
[ADR-0012](../../docs/adr/0012-migration-reads-residue-and-the-intent-holds-only-what-apply-converges.md),
which amends ADR-0010. The glossary terms Residue and Migration are already in the Config
Repo's CONTEXT.md.

## Problem Statement

The Intent is a long-term record, and three things make it cost more to keep than it
should.

Rolling out a new model is an edit per Target. Every Intent names a concrete model, and so
does Setup's standard answer, so a new model means editing the Setup skill, then each
Target's Intent, then running Apply in a session in each one. The user-level model choice
cannot be used instead: the suite pins the model in the project's settings on purpose, so
that it is visible from the Host and does not depend on a Sandbox's home.

An existing Subscriber loses its choices when it gains an Intent. A Target configured
before the Intent existed has Residue but no record of why. Setup proposes the standard
answers there and never looks at what the Target already does, so every deviation the user
does not remember to restate is overwritten when Apply converges: an armed git hook is
disarmed, kept notifications are turned off, a declined statusline appears.

The Intent carries answers that are not Apply's. The mattpocock answers sit in the Intent,
but Apply ignores them and nothing checks them against the docs they produced. Those docs
are tracked while the Intent is usually excluded, so on another clone the docs exist and
the answers do not, and the mattpocock install refuses to run.

## Solution

`model` gains a policy value, `suite-default`. Apply resolves it from one value shipped in
the Payload and still writes an explicit model into the project's settings. It is Setup's
standard answer, so the Setup skill names no model. A new model becomes one Authoring edit
and a Push; the staleness hook reports the drift in each Target and the Apply skill
converges it. A Target can still name a concrete model.

Setup's first run on a Target that has Residue is a Migration. Apply reports that Residue
exists; Setup then has Apply check a candidate Intent held outside the Target, and turns
the result into one proposal that preserves what the Target already does, annotated where
that differs from the standard answers. The user confirms once, or names the lines to
change, or replies "fresh" to take the standard answers. Nothing is written before the
confirmation.

The mattpocock answers leave the Intent. The mattpocock install owns them: its own
defaults on a fresh Target, the existing docs as its starting answers on a re-run. The
Intent is then exactly what Apply converges.

## User Stories

Model policy

1. As a config author, I want the model every Target uses to come from one value in the Payload, so that a new model is one edit and a Push.
2. As a config author, I want the Setup skill to name no model, so that a model bump never touches skill text.
3. As a config consumer, I want a new Target to get the suite's model by default, so that it follows later bumps without my doing anything per Target.
4. As a config consumer, I want Apply to keep writing an explicit model into the project's settings, so that the choice stays visible from the Host and survives a recreated Sandbox home.
5. As a config consumer, I want the staleness hook to tell me at session start when the suite's model has changed, so that I know to run the Apply skill.
6. As a config consumer, I want one Apply run to move a Target to the new suite model, so that a bump needs no Intent edit.
7. As a config consumer, I want to name a concrete model in one Target's Intent, so that a project with different needs keeps its own model across bumps.
8. As a config consumer, I want an Intent without a `model` key to keep meaning "unmanaged", so that existing Intents do not change meaning.
9. As a config consumer, I want to switch a Target that already has an Intent to the policy with one Setup argument, so that the one-time change is a single command.
10. As a config consumer, I want Apply's report to say which model it resolved and that it came from the suite default, so that I can see what was written and why.
11. As a config consumer, I want Apply to fail plainly when the suite's model value is missing from the installed Payload, so that a broken Install is not mistaken for a choice.
12. As a config consumer, I want nothing to rewrite the concrete model in an Intent unasked, so that a deliberate per-Target pin is never lost.

Migration

13. As a config consumer migrating an existing Subscriber, I want Setup to notice the Target has Residue, so that I cannot forget to ask for a Migration.
14. As a config consumer, I want the Migration proposal to record what the Target already does, so that a plain "yes" changes nothing the Target does today.
15. As a config consumer, I want each proposal line annotated with the standard answer where it differs, so that I can see what I am keeping and what the suite would otherwise do.
16. As a config consumer, I want an armed suite git hook carried into the proposed Intent, so that a Migration never disarms it.
17. As a config consumer, I want project-scope plugins already enabled carried into the proposed Intent, so that the Intent describes the plugin set the Target really has.
18. As a config consumer, I want a missing notifications or statusline setting treated as a choice I made earlier, so that a Migration does not turn off notifications or add a statusline I had declined.
19. As a config consumer, I want the proposal to say `suite-default` for the model and show the model the Target has now, so that old Subscribers follow later bumps unless I keep a deliberate pin.
20. As a config consumer, I want the permission-mode policy proposed at its standard and the current setting shown beside it, so that an outcome is never mistaken for a policy.
21. As a config consumer, I want features newer than the earlier Setup proposed at their standard, so that a Migration brings the staleness hook to old Subscribers.
22. As a config consumer, I want to confirm a Migration with one reply, so that migrating many Targets stays quick.
23. As a config consumer, I want to change single lines of the proposal in my reply, so that I can correct one value without starting over.
24. As a config consumer, I want to reply "fresh" to get the standard answers instead, so that a Target whose Residue I do not care about is not bound by it.
25. As a config consumer, I want arguments that force the Migration or the fresh path up front, so that I can override the detection.
26. As a config consumer, I want nothing written into the Target before I confirm, so that an abandoned Migration leaves no trace.
27. As a config consumer, I want Setup's ordinary overrides to work on top of a Migration proposal, so that I can migrate and adjust in one invocation.
28. As a config consumer, I want Setup to say in the proposal that it detected Residue, so that I know which path it took.
29. As a config consumer with a fresh Target, I want Setup's first run to stay as it is today, so that new projects are unaffected by the Migration path.
30. As an agent running Setup, I want Apply to tell me whether a Target has Residue, so that I do not judge it myself from settings files.
31. As an agent running Setup, I want Apply to compare the Target against a candidate Intent I hand it, so that the list of deviations is deterministic.
32. As an agent running Setup, I want a fixed rule per key for turning a deviation into a proposal line, so that two sessions propose the same Intent for the same Target.
33. As a config author, I want the Residue rule to live in Apply beside the keys it owns, so that adding a key updates one place.
34. As a config author, I want Apply to keep doing nothing in a Target without an Intent, so that ADR-0010's guarantee holds.
35. As a config author, I want the candidate option to work only in check mode, so that Apply can never converge a Target to a stray file.
36. As a config consumer, I want a hand-installed plugin or my own `docs/agents/` folder not to count as Residue, so that a fresh Target is not mistaken for an old Subscriber.

What the Intent holds

37. As a config consumer, I want the Intent to hold only what Apply converges, so that every key in it is acted on and checked.
38. As a teammate on a clone where the Intent is excluded, I want the mattpocock install to work from the tracked docs, so that it does not stop for want of an Intent.
39. As a config consumer, I want the mattpocock install to read its answers back from the existing docs on a re-run, so that the docs are the single record.
40. As a config consumer with a fresh Target, I want the mattpocock install to apply its defaults without stopping and report them, so that Setup stays hands-off.
41. As a config consumer, I want arguments and the interactive mode of the mattpocock install to keep working, so that I can still choose another tracker or labels.
42. As a config consumer, I want the mattpocock install to ask me about an answer it cannot read back, so that it never records a guess.
43. As a config consumer, I want a leftover `mattpocock` key removed from my Intent the next time the install runs, so that no stale copy of the answers remains.
44. As a config consumer whose docs were never generated, I want a leftover `mattpocock` key used once as the starting answers, so that those choices are not lost.
45. As a config consumer migrating an existing Subscriber, I want the docs the earlier mattpocock setup wrote left untouched, so that my hand-edits survive.
46. As a config consumer, I want to adopt an unmarked doc into management one file at a time with a diff shown first, so that I decide what is replaced.
47. As a config consumer, I want the mattpocock install's report to list the answers it used and where each came from, so that silent defaults are still visible.

Records and dogfooding

48. As a config author, I want the Config Repo's own Intent switched to the policy and cleared of the `mattpocock` key, so that the repo exercises the new shape first.
49. As a config consumer, I want the README to describe a Migration, a model bump and the one-time switch to the policy, so that each is a documented step.
50. As a config author, I want the new Apply behaviour covered at its CLI seam, so that it is verified before any Push.

## Implementation Decisions

Model policy

- **Reserved value.** `"suite-default"` in the Intent's `model` is a policy, not a model
  name. A missing key keeps its meaning (unmanaged: Apply removes the setting). Any other
  string is a concrete model, written as given and never probed.
- **One source.** The suite's model is a single value in its own small Payload file,
  installed beside Apply and covered by the Manifest stamp like any Artifact. Its first
  value is `claude-fable-5-2`.
- **Resolution in Apply.** Converge writes the resolved model into the project's local
  settings exactly as it writes a concrete one; the report line names the model and says
  it came from the suite default. Check compares the setting against the resolved value,
  so a changed Payload value surfaces as ordinary model drift, cured by converging.
- **Unresolvable is a failure.** An Intent asking for the policy when the Payload value is
  missing or empty makes Apply fail in every mode, with an error naming a re-Install as
  the cure.
- **Setup.** The standard answer for `model` is the policy. The skill's description and
  decision table name no model. Overrides: a model argument still pins a concrete model,
  "no model" still drops the key, and an argument naming the policy sets it.
- **Targets with an Intent.** Nothing rewrites a concrete model: no Setup special case,
  no note from the check. The switch is the user's one-time step.

What the Intent holds

- **Apply.** The `mattpocock` key is no longer one of the Intent keys Apply documents.
  Apply goes on ignoring any key it does not own.
- **Setup.** It no longer decides or writes mattpocock answers. It still chains into the
  mattpocock install when the plugin set lists that plugin, still passes through
  arguments meant for it, and still keeps keys it does not know verbatim — so a leftover
  `mattpocock` key survives Setup and is removed by the install it chains into.
- **Answer resolution in the mattpocock install**, highest first: arguments; interactive
  answers; values read back from the Target's existing docs, whether managed or forked;
  a leftover `mattpocock` key in the Intent, only when the docs do not exist; the skill's
  own defaults (local tracker, each triage role as its own label, single-context, the
  first existing instructions file, both overlays).
- **Read-back.** Tracker flavour, and the workflow prose for a custom tracker, come from
  the issue-tracker doc. Labels come from the triage-labels table. Single- or
  multi-context comes from the domain doc. The instructions file is whichever holds the
  agent-skills section. Overlays are judged by the presence of what each one adds. An
  answer that cannot be read clearly is asked, in every mode.
- **Leftover key.** Once the answers are resolved, the install removes a `mattpocock` key
  from the Intent — every other key verbatim — and reports it in one line.
- **No Intent needed.** The install no longer stops when there is no Intent or no
  `mattpocock` object. It finds the plugin from the project's enabled plugins and the
  environment's plugin cache.
- **Placement unchanged.** Placed, forked and place rules stay as they are. A doc without
  markers stays forked. Interactive adoption shows a diff of what would be replaced before
  asking.
- **Report.** The checklist lists each answer used and its source.

Migration — Apply

- **Residue report.** In a Target with no Intent, Apply prints the pointer to Setup as
  today and, only when Residue exists, one more line naming it by concern. Exit codes are
  unchanged: converge exits zero having touched nothing; check keeps its distinct
  no-Intent exit.
- **What counts as Residue.** Any settings key Apply owns present in the project's local
  settings (model, notification channel, permission default mode, statusline, the
  staleness hook entry), or a git hook link that resolves into the Payload's hooks.
  Enabled plugins, Managed Blocks, `docs/agents/` files, foreign hooks and settings keys
  Apply does not own are not Residue.
- **Candidate Intent option.** `--intent <path>`, valid only together with `--check`.
  Apply reads the Intent from that path instead of the Target's and runs the check
  unchanged; whether the Target has an Intent of its own is irrelevant. Exit codes are
  the check's: clean, drift, or failure — an unreadable path, or the option used without
  check mode, is a failure. Nothing is written.

Migration — Setup

- **Branch selection.** On a run with no Intent, Setup asks Apply's check whether the
  Target has Residue. Residue present → Migration; absent → the fresh first run as today.
  The arguments `migrate` and `fresh` force one or the other. On a Target that already
  has an Intent both are noted as not applicable and the re-run path proceeds.
- **Candidate.** The standard answers, written to a temporary file outside the Target and
  checked with the candidate option. Setup never reads settings files itself: everything
  it learns about Residue comes from Apply's report. This replaces the rule that settings
  already present are never a source of answers.
- **From report to proposal**, one fixed rule per key:
  - `model` → `suite-default`, annotated with the Target's current model or "unset".
  - `notifications` → off when the Target has them disabled; otherwise on, with the
    standard (off) shown.
  - `statusline` → on when the Target has one in any form; otherwise off, with the
    standard (on) shown. An older statusline command is the same choice with older wiring
    and is rewritten at converge without a question.
  - `permissionMode` → the standard policy, annotated with the current setting.
  - `stalenessHook` → the standard (on).
  - `gitHooks` → every suite-owned hook the Target has armed.
  - `plugins` → the project-scope plugins the Target has enabled. A standard plugin the
    Target lacks is left out, with the standard shown.
- **Proposal.** It opens with one line saying Residue was detected and that replying
  "fresh" gives the standard answers instead. Then one line per key with the proposed
  value and its annotation. Arguments are applied on top. One confirmation: yes, a reply
  naming lines to change, or "fresh".
- **After the confirmation** the run continues as a first run does today: write the
  Intent, settle tracked or excluded, run Apply, place the Managed Block, chain into the
  mattpocock install.

Records and dogfooding

- The Config Repo's own Intent takes the policy for `model` and loses its `mattpocock`
  key; the installed copies are synced in the same commit as their sources.
- The README's section on existing Subscribers describes a Migration, and gains the model
  bump flow and the one-time switch command.
- Apply's own usage text documents the new option, the Residue line and the policy value.

## Testing Decisions

- A good test here drives a real executable through its command line against a scratch
  Target and asserts on what a user or a session sees: exit code, report lines, and the
  files in the Target. Nothing reaches into script internals.
- **One seam: Apply's CLI.** All new deterministic behaviour sits behind it, and the
  existing suite already tests there with scratch Targets, the real installer, and stubs
  for external commands.
- Model policy: converge writes the shipped value; a concrete model and a missing key
  behave as before; check is clean when the setting matches the shipped value and reports
  drift when it does not; changing the shipped value turns a clean Target into a drifted
  one that converging cures; a missing shipped value fails.
- Candidate Intent option: check against a candidate in a Target with no Intent reports
  each deviation; it also works when the Target has an Intent, which is ignored; the
  Target is byte-for-byte unchanged afterwards; use without check mode fails; an
  unreadable path fails.
- Residue report: a bare installed Target prints only the pointer; each owned settings
  key and an armed suite hook each produce the Residue line; a foreign hook, an enabled
  plugin, a `docs/agents/` folder and an unowned settings key do not; exit codes are
  unchanged in both modes; the Target is unchanged.
- Prior art: the existing settings, check, git-hook and plugin tests — in particular the
  ones asserting each owned key's drift line, the no-Intent exit and pointer, and the
  unchanged-Target snapshots.
- **Skills get no behavioural tests**, as ADR-0010 set out for Setup. Setup and the
  mattpocock install are covered by the existing strict lint of the skills directory.
  Their rules must therefore be precise prose, and the Migration's per-key rules above
  are the contract.

## Out of Scope

- Turning the Intent into a one-time seed.
- Apply synthesising an Intent, or converging in a Target without one.
- Install or Push running Apply.
- Rewriting a concrete model in an existing Intent, or nudging toward the policy from the
  staleness check.
- Adopting unmarked mattpocock docs during a Migration, or adopting them without a diff.
- A policy for `notifications`: it stays a plain per-Target value.
- Checking the mattpocock docs against any recorded answers.
- Moving the model choice to user-level settings.

## Further Notes

- Suggested order for tickets: the model policy first — it is independent and is the
  immediate need. Then Apply's Residue report and candidate option. Setup's Migration
  depends on all three. The mattpocock change is independent of the rest. Dogfooding and
  the README come last.
- Residue is judged on owned settings keys alone, so a Target that never ran the earlier
  Setup but has a hand-set model or permission mode is offered a Migration. That is
  accepted: the proposal says so and "fresh" is one word away. The absence rule
  (notifications on, statusline off) will look odd there.
- The plugin rule extends the "absence is a choice" decision to plugins, on the same
  evidence: the earlier Setup installed the mattpocock plugin by default. This extension
  was not put to the user in the grilling.
- Apply expresses notifications only as off or not-off: with notifications on it removes
  the channel setting. A Target whose Residue names some other channel would lose that
  value at converge. The proposal should say so on that line; a real fix is out of scope.
- The statusline rewiring rule (an older command is not a choice) was an assumption left
  to this spec by the decision record.
