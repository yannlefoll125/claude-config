# 04: The mattpocock install owns its answers

**What to build:** The mattpocock install no longer takes its answers from the
Intent. The Target's docs are the record: on a re-run the install reads its
starting answers back from them, and on a fresh Target it uses its own defaults
without stopping. It works in a Target with no Intent at all, finding the plugin
from the project's enabled plugins and the environment's plugin cache. A
leftover `mattpocock` key in an Intent is removed. See "What the Intent holds" in
the spec (`../spec.md`), decisions 1, 12, 13 and 16 in `../decisions.md`, and
ADR-0012.

Answer resolution, highest first: arguments; interactive answers; values read
back from the Target's existing docs, managed or forked; a leftover `mattpocock`
key in the Intent, only when the docs do not exist; the skill's own defaults
(local tracker, each triage role as its own label, single-context, the first
existing instructions file, both overlays).

Read-back: tracker flavour, and the workflow prose for a custom tracker, from the
issue-tracker doc; labels from the triage-labels table; single- or multi-context
from the domain doc; the instructions file is whichever holds the agent-skills
section; overlays by the presence of what each one adds. An answer that cannot be
read clearly is asked, in every mode — never guessed, never defaulted.

Apply's usage text stops listing `mattpocock` among the Intent keys; Apply goes
on ignoring keys it does not own. The README's line describing this skill is
brought in line.

This is skill prose with no behavioural test: the rules must be precise. Use the
`mattpocock-skills:writing-for-agents` skill for the edit if it is available.
Authoring convention: change the Payload sources at the repo root and sync the
installed copies in the same commit (two-copy rule in CLAUDE.md).

**Blocked by:** None (can start immediately)

**Type:** task

**Status:** done

- [ ] The skill states the answer-resolution order above and carries its own defaults
- [ ] The skill states where each answer is read back from, and that an unclear answer is asked in every mode
- [ ] The skill no longer stops for a missing Intent or a missing `mattpocock` object; it locates the plugin from the project's enabled plugins and the plugin cache
- [ ] Once answers are resolved, a leftover `mattpocock` key is removed from the Intent with every other key kept verbatim, and reported in one line; the key is used as starting answers only when the docs do not exist
- [ ] Placed / forked / place rules are unchanged: a doc without markers stays forked and is not rewritten
- [ ] Interactive adoption of a forked doc shows a diff of what would be replaced before asking
- [ ] The wrap-up checklist lists each answer used and its source (argument, interactive, docs, leftover key, default)
- [ ] Arguments and interactive mode still work; the skill's description and argument hint no longer say the answers come from the Intent
- [ ] Apply's usage text no longer documents a `mattpocock` Intent key; the README's description of the skill matches
- [ ] The skills lint and the full suite pass
- [ ] Source and installed copies land in one commit

## Comments

Completed by Sandcastle.
