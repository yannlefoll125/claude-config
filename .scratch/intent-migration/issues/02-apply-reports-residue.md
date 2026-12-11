# 02: Apply reports Residue in a Target without an Intent

**What to build:** In a Target with no Intent, Apply still touches nothing and
prints its pointer to Setup — and now, only when the Target holds Residue, one
more report line naming that Residue by concern. This is how Setup will learn
that a first run should be a Migration, without judging settings files itself.
Residue is any settings key Apply owns present in the project's local settings
(model, notification channel, permission default mode, statusline, the staleness
hook entry), or a git hook link that resolves into the Payload's hooks. Enabled
plugins, Managed Blocks, `docs/agents/` files, foreign hooks and settings keys
Apply does not own are not Residue. Exit codes do not change: converge exits zero,
check keeps its distinct no-Intent exit. See "Migration — Apply" in the spec
(`../spec.md`), ADR-0012, and the Residue entry in CONTEXT.md.

Authoring convention: change the Payload sources at the repo root and sync the
installed copies in the same commit (two-copy rule in CLAUDE.md).

**Blocked by:** None (can start immediately)

**Type:** task

**Status:** done

- [ ] A freshly installed Target with no Intent and no Residue prints only the pointer to Setup, as today
- [ ] Each owned settings key present in the local settings produces the Residue line, which names the concern; several are named on the one line
- [ ] An armed suite-owned git hook produces the Residue line and is named
- [ ] A foreign hook, an enabled plugin, a `docs/agents/` folder and a settings key Apply does not own produce no Residue line
- [ ] Exit codes are unchanged in converge and in check, with and without Residue
- [ ] The Target is byte-for-byte unchanged after either mode
- [ ] Apply's usage text documents the Residue line
- [ ] Covered at Apply's CLI seam, in the style of the existing no-Intent check tests; the full suite and the skills lint pass
- [ ] Source and installed copies land in one commit

## Comments

Completed by Sandcastle.
