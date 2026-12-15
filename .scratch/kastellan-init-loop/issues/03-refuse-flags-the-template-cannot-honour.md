# 03: Refuse the flags the template cannot honour

**What to build:** `kastellan init` with the `kastellan/loop` template
refuses any flag it would otherwise have to ignore, so that a developer is
never left with a scaffold that silently differs from what they asked for.
The template supports the bwrap sandbox only, and the flags that exist for
upstream's scaffold mean nothing to it. Each refusal names the flag and
writes nothing. See the spec's "Sandbox", "Flags" and "Nothing written on
refusal" decisions and user stories 17 to 19 (`../spec.md`).

Ticket 01 does not gate this ticket's behaviour beyond providing the
template; it is also blocked by 02 only because both change the same code
and tests, and running them side by side would end in a merge conflict.

**Blocked by:** 01, 02

**Status:** done
**Labels:** Sandcastle

- [ ] `--sandbox bwrap` is accepted and gives the same scaffold as no
      `--sandbox` flag.
- [ ] `--sandbox` with any other value is refused for this template; the
      message names bwrap as the only supported value.
- [ ] `--agent`, `--model` and `--image-name` are each refused for this
      template; the message names the flag.
- [ ] Every refusal exits non-zero and leaves no `.sandcastle/` directory.
- [ ] The refusals apply both when the template is named and when it is the
      default.
- [ ] The same flags keep working with the five upstream templates.
- [ ] Each refusal is covered by a test that runs the CLI in a temporary
      project.

## Comments

Completed by Sandcastle.
