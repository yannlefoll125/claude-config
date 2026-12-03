# 02: Dogfood acceptance in the Config Repo

**What to build:** Nothing new — the spec's acceptance evidence. Run a real
code review in this repo, then invoke `/review-fix` against its findings and
confirm the skill behaves as specified. Interactive by nature: the walk needs
the user answering, so this cannot run AFK.

**Blocked by:** 01 (Author the review-fix skill)

**Status:** ready-for-human

- [ ] A real review's findings were worked through `/review-fix` in this repo
- [ ] The auto/walk split matched the rubric, with borderline findings walked
- [ ] Each auto-fixed finding's evidence was re-verified first; a gone defect
      (if any) was reported obsolete, not fixed
- [ ] Project checks ran after the auto pass and the result was reported
- [ ] The walk ran through `one-by-one` with the spec's decision mapping
- [ ] A deferred ("not now") finding produced a ticket in the feature's
      issue-tracker directory
- [ ] Nothing was committed by the skill itself
