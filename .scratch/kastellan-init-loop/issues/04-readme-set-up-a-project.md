# 04: The README explains how to set up a project

**What to build:** A reader of the kastellan package README can take a
project from nothing to a running loop without reading this repo's history:
a "Set up a project" section walks the whole flow, and the upstream
templates are presented as the drop-in alternative. See the spec's "README"
decision and user stories 29 and 30 (`../spec.md`).

**Blocked by:** 01, 02, 03

**Status:** done
**Labels:** Sandcastle

- [ ] The README has a "Set up a project" section covering, in order:
      installing the package and `tsx`; running `kastellan init`; what each
      of the six scaffolded files is for; copying `.env.example` to `.env`
      and what a blank token value means; the first run of the entry; where
      to change models and iteration budgets.
- [ ] The section states what the `kastellan/loop` template decides for the
      project: bwrap sandbox only, the worktree set-up chosen from the
      lockfile, the flags it refuses, and that it refuses an existing
      `.sandcastle/`.
- [ ] The five upstream templates are described as the drop-in alternative:
      Sandcastle's own loop with kastellan instrumentation, selected with
      `--template`.
- [ ] The existing one-line mention of `kastellan init` is folded into the
      new section; `--dashboard-port` and the other `kastellan.json` flags
      stay documented.
- [ ] The section uses the README's existing vocabulary (**loop**,
      **pipeline**, **handler**, **leg**, **work list**) as already defined
      there and introduces no new term for the same thing.
- [ ] The thin-entry example already in the README and the scaffolded entry
      show the same shape.
- [ ] The package docs tests assert that the section exists and names the
      template, in the style of the existing README topic checks.

## Comments

Completed by Sandcastle.
