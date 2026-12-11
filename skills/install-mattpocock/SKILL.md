---
name: install-mattpocock
description: Configure the mattpocock-skills plugin in this project — run its setup skill straight from the plugin cache on disk (no reload needed) and place the resulting prose as Managed Blocks. The skill owns its answers - it reads them back from the project's docs on a re-run and uses its own defaults on a fresh project. Setup chains into this skill. Safe to re-run.
argument-hint: "answer overrides (e.g. 'GitHub issues', 'multi-context', 'AGENTS.md', 'no handback') — or 'interactive' to answer every setup question yourself"
disable-model-invocation: true
---

Configure Matt Pocock's skills plugin in the current project, end to end. The user knows this workflow — don't re-explain it, just run it and report each step's outcome in one line. It stops only to ask about an answer it cannot read clearly (see "Answers").

## Ground rules

- **This skill owns its answers.** They are not in the Intent. It works in a project with no Intent at all. See "Answers" for where each comes from.
- **Never install the plugin.** Apply does that from the Intent's `plugins` key; this skill never runs `claude plugin install`.
- **Everything written into markdown is a Managed Block** (grammar in the `.claude/scripts/apply` header): inline begin/end markers in the instructions file, a seed header on each whole `docs/agents/*.md` file. Never edit a byte outside the markers of the blocks this skill owns.
- Run everything from the project root, `git rev-parse --show-toplevel` (or the session's working directory when the project is not a git repo). If `.claude/scripts/apply` is missing, stop: say so in one line and point at `claude-config-install` for this project.

## Answers

The answers: `issueTracker` (`local` | `github` | `gitlab` | `other`), `issueTrackerWorkflow` (prose, for `other`), `triageLabels` (each of the five roles — `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix` — to its label), `domainDocs` (`single-context` | `multi-context`), `instructionsFile` (path), `overlays` (any of `issue-tracker-sub-efforts`, `main-flow-handback`).

**Resolution, per answer, highest first:**

1. Arguments.
2. Interactive answers (`interactive` mode).
3. Values read back from the project's existing docs, managed or forked (below).
4. A leftover `mattpocock` key in the Intent — only when the docs do not exist.
5. The skill's own defaults: `local` tracker; each triage role as its own label; `single-context`; `instructionsFile` the first that exists of `CLAUDE.md`, `.claude/CLAUDE.md`, `AGENTS.md`, else `CLAUDE.md`; both overlays.

**Read-back** (a re-run, whether the files are managed or forked):

- Tracker flavour — from `docs/agents/issue-tracker.md`; for `other`, the workflow prose too.
- Labels — from the table in `docs/agents/triage-labels.md`.
- `single-context` or `multi-context` — from `docs/agents/domain.md`.
- Instructions file — whichever of `CLAUDE.md`, `.claude/CLAUDE.md`, `AGENTS.md` holds the `## Agent skills` section.
- Overlays — by the presence of what each adds: `issue-tracker-sub-efforts` by the sub-efforts conventions in the issue-tracker doc (see [issue-tracker-sub-efforts.md](./issue-tracker-sub-efforts.md)); `main-flow-handback` by its block or its `### Main-flow handback` heading in the instructions file.

**An answer that cannot be read clearly is asked, in every mode** — never guessed, never defaulted. That includes a doc that exists but doesn't say. A doc that does not exist is not unclear: that answer falls to the leftover key, then the default.

**Fresh project** (no docs): use the defaults without stopping, and list them in the wrap-up.

## Arguments

- No arguments → resolve as above, no questions except for an unclear answer.
- **`interactive`** anywhere in the arguments → run the setup skill's interactive process as written (present findings, ask its questions, let the user edit drafts), leading each question with the resolved value as the recommendation.
- Anything else → overrides: "GitHub issues" → `issueTracker: "github"`; "Jira, …" → `issueTracker: "other"` plus `issueTrackerWorkflow` with the described workflow; "label needs-triage as bug:triage" → that `triageLabels` entry; "multi-context" → `domainDocs`; "AGENTS.md" → `instructionsFile`; "no sub-efforts" / "no handback" → drop that entry from `overlays`.

## Step 1 — resolve the answers

Resolve every answer per "Answers" and note its source (argument, interactive, docs, leftover key, default). Act only on the resolved answers.

**Leftover `mattpocock` key.** Once the answers are resolved, if `.claude/claude-config.json` has a top-level `mattpocock` key, remove it: rewrite the whole Intent — every other key verbatim, two-space indent, final newline — verify it parses (`jq -e 'has("mattpocock") | not' .claude/claude-config.json`), and report one line, "Removed leftover `mattpocock` key from the Intent". Never write answers into the Intent. No Intent file, or no such key → nothing to do, say nothing.

## Step 2 — verify the plugin and locate it on disk

The plugin is `mattpocock-skills@<marketplace>`, found without the Intent. It is present when both hold:

- `.claude/settings.json` has exactly one `enabledPlugins` key matching `mattpocock-skills@*` set to `true` (`jq -r '.enabledPlugins // {} | to_entries[] | select(.key | startswith("mattpocock-skills@") and .value == true) | .key'`); the part after `@` is the marketplace.
- a cache dir `${CLAUDE_CONFIG_DIR:-$HOME/.claude}/plugins/cache/<marketplace>/mattpocock-skills/<version>/` exists — if there are several, take the highest by `sort -V` (1.10.0 > 1.9.0).

Missing → stop. If it isn't enabled, say to add `"mattpocock-skills@claude-plugins-official"` to the Intent's `plugins` and run `/apply-claude-config`; if it is enabled but not cached, say to run `/apply-claude-config` (Apply installs per environment, and skips when the `claude` CLI isn't on PATH). Then re-run this skill.

Newly installed plugin skills aren't registered with the running session, and the reload commands (`/reload-plugins`, `/reload-skills`) are user-typed only — do NOT wait for them. The setup skill lives at `skills/engineering/setup-matt-pocock-skills/` inside the cache dir, alongside its seed templates (`issue-tracker-local.md`, `triage-labels.md`, `domain.md`, …).

## Step 3 — run the setup skill from disk, into scratch files

Read `SKILL.md` from that folder and follow its explore and answer steps as if invoked, taking every answer from the resolved answers; in interactive mode, ask its questions instead, leading with the resolved value as the recommendation. Its own rules still decide what exists at all — e.g. no triage-labels file when the `triage` skill isn't in the plugin.

Don't let it write into the project: produce each artifact's content in a scratch dir (`tmp="$(mktemp -d)"`), one file per block id:

| Block id | Content | Lands in |
|---|---|---|
| `agent-skills` | the setup skill's `## Agent skills` block, summaries from the answers | inline, in `instructionsFile` |
| `issue-tracker` | the tracker template for `issueTracker` (or, for `"other"`, `issueTrackerWorkflow` as prose); with `issue-tracker-sub-efforts` in `overlays` and a local tracker, edited per [issue-tracker-sub-efforts.md](./issue-tracker-sub-efforts.md) | seeded, `docs/agents/issue-tracker.md` |
| `triage-labels` | the template, right-hand column from `triageLabels` | seeded, `docs/agents/triage-labels.md` |
| `domain` | the template, for `domainDocs` | seeded, `docs/agents/domain.md` |

`main-flow-handback` (with that entry in `overlays`) is not generated: its content ships as `.claude/scripts/blocks/main-flow-handback.md`, so Apply checks it and `/apply-claude-config refresh` keeps it current. It closes a gap the plugin leaves: its `/grilling` exit reads any confirmation as a green light, so nothing stops a session improvising a spec and tickets freehand.

In non-interactive mode, skip the setup skill's confirm-drafts step. In interactive mode, show the drafts; an edit that changes a decision becomes that answer (source: interactive) and the draft is regenerated. Wording the user wants to keep belongs outside the markers — anything inside is regenerated on every run — or in a forked copy.

## Step 4 — place the blocks

Stamp every block the same way: `hash="$(awk 1 "$tmp/<id>.md" | sha256sum | cut -c1-12)"` — the first 12 hex of sha256 over the content with a final newline guaranteed. For `main-flow-handback` the content file is `.claude/scripts/blocks/main-flow-handback.md`. Copy content with the shell, never by retyping.

**Inline blocks** (`agent-skills`, then `main-flow-handback`) in `instructionsFile`, creating it when absent; never touch `~/.claude/CLAUDE.md`:

1. **Placed** — a line starting `<!-- claude-config:begin <id> ` exists:
   - `main-flow-handback` → leave it; Apply's report covers it. Report "already placed".
   - `agent-skills` → if the begin marker's stamp equals `$hash`, report "current" and don't write the file. Otherwise, before rewriting, compare the stamp with the hash of the lines strictly between the markers (`sed -n '<begin+1>,<end-1>p' <file> | sha256sum | cut -c1-12`): a mismatch means hand-edits inside the markers — in interactive mode ask before overwriting them; otherwise overwrite and say so. Rewrite in place, replacing only the begin marker and the content lines:

     ```
     awk -v id=agent-skills -v hash="$hash" -v src="$tmp/agent-skills.md" '
       $0 ~ "^<!-- claude-config:begin " id " " { print "<!-- claude-config:begin " id " " hash " -->"; while ((getline l < src) > 0) print l; skip = 1; next }
       skip && $0 == "<!-- claude-config:end " id " -->" { skip = 0 }
       !skip' "$f" > "$tmp/out" && cat "$tmp/out" > "$f"
     ```
2. **Forked** — no markers, but the block's heading line is present (`## Agent skills`, `### Main-flow handback`) → the user removed the markers to own it, or it predates them: leave it. Report "forked; left as it is". In interactive mode, offer to adopt it, one file at a time: show a diff of what would be replaced (the forked section against the generated block) before asking, then replace that section with the placed block only on yes.
3. **Place** — otherwise insert as its own section: `agent-skills` at the end of the file, `main-flow-handback` directly after the `agent-skills` end marker (or after the end of a forked `## Agent skills` section). One blank line on each side, outside the markers:

   ```
   { printf '<!-- claude-config:begin %s %s -->\n' "$id" "$hash"; awk 1 "$src"; printf '<!-- claude-config:end %s -->\n' "$id"; }
   ```

**Seeded files** (`issue-tracker`, `triage-labels`, `domain`), each `docs/agents/<id>.md`:

1. **Placed** — line 1 is `<!-- claude-config:seed <id> <stamp> -->` → stamp equals `$hash`: "current", not written. Otherwise check for hand-edits as above (`tail -n +2 <file> | sha256sum | cut -c1-12` against the stamp), then rewrite the whole file.
2. **Forked** — the file exists without a seed header → leave it, as for inline blocks (interactive: offer to adopt, diff first, as above).
3. **Place** — otherwise: `mkdir -p docs/agents; { printf '<!-- claude-config:seed %s %s -->\n' "$id" "$hash"; awk 1 "$tmp/$id.md"; } > "docs/agents/$id.md"`.

A dropped overlay or a block the setup skill no longer produces (e.g. `triage-labels`) is removed with its markers if placed — the whole file for a seed — and left alone if forked.

## Step 5 — verify

Each placed or rewritten block's content hashes to its stamp (the same `sed`/`tail` commands as step 4). Then `.claude/scripts/apply --check`: it must exit 0 and print no `managed-blocks` line — a block with no Payload source (`agent-skills`, the seeded files; content generated per project is left to this skill) is silent while its content matches its stamp, and `main-flow-handback` is checked against its shipped source. A later hand-edit inside sourceless markers surfaces as drift naming this skill as a cure. New or untracked files are invisible to Apply until committed; committing is the user's step.

## Wrap up

Finish with a short checklist: each answer used and its source (argument, interactive, docs, leftover key, default) — on a fresh project that lists the defaults applied; the leftover-key removal line, if any; plugin (marketplace + version); each block id (placed / rewritten / current / forked / removed, and its file). Then remind the user — no waiting — that the plugin's slash commands appear after they type `/reload-plugins` and `/reload-skills`, or in any new session, and that later changes go through this skill: re-run `/install-mattpocock` with arguments or `interactive`.
