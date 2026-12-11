# 02: Dogfood acceptance in the Config Repo

**What to build:** Nothing new — the spec's acceptance evidence. Run real walks
in this repo with the edited skill installed and confirm each ending behaves as
specified. Interactive by nature: a walk needs the user answering, so this
cannot run AFK and is never released to Sandcastle — it carries no `Type:` line
for that reason.

The installed skill may serve a stale cached body once after the sync: if the
old Checkpoint still appears, compare against the text on disk and retry in a
fresh session before judging.

**Blocked by:** 01 (Remove the Checkpoint from the one-by-one skill)

**Status:** ready-for-human

- [ ] A standalone walk of two or three points ended with the recap, the decisions on disk, and a named next step — the agent started no follow-up work
- [ ] No final question appeared and the agent made no transcript read to measure context
- [ ] "Reopen point N" after the recap brought back the one-point prompt with its marker, and the walk ended in a second recap with the decisions file updated
- [ ] A walk driven by the code-review fix skill, with one finding deferred, went on to file the deferred ticket without a prompt in between

## Comments
