# 08: Package docs and release notes

**What to build:** A reader of the kastellan package documentation can set
up a project on the shipped loop, tune it, and write a handler, without
reading the source. The package also carries release notes, so that a
consumer upgrading below 1.0 knows what to change in their entry, table or
handlers. See the spec's "Compatibility" and "Vocabulary" decisions and user
stories 64, 79 and 80.

**Blocked by:** 05, 06

**Status:** done

**Type:** task

- [ ] The package README describes: the loop and what one cycle does; the
      thin entry and each option it passes; the pipeline table format,
      including anchors and ignored top-level keys; the `--pipelines` flag
      and the `--` npm needs before it; every start-up refusal; the `task`
      and `documentation` handlers with their settings; the prompts shipped
      per leg and how a `prompt` item replaces one; that the plan, merge and
      reconcile prompts are fixed; the handler interface for a project's own
      handler.
- [ ] The README defines **handler**, **leg** and **loop**, and uses
      **pipeline**, **work list** and the dashboard terms as already
      defined there.
- [ ] The README states the compatibility rule: below 1.0 a release may
      break the entry's imports, the table format or the handler interface;
      the release notes say what to change; the loop refuses to start naming
      the mismatch.
- [ ] A release-notes file exists in the package and is part of its packed
      file set. Its entry for the next release lists every breaking change
      since the release pinned in this repo, the kastellan half's included
      (the list command's new meaning, the dashboard rename without
      aliases), each with what to change, and the additions (the loop, the
      handlers, the pipeline table, the release gate).
- [ ] A dry-run pack of the package lists every shipped prompt and the
      release-notes file.
- [ ] No version is bumped, no release is packed into the tracked releases
      directory and the pin is not touched: that is the switch.
- [ ] Nothing in the project's sandcastle directory (`.sandcastle/`), the
      `/to-sandcastle` skill or the agent docs (`docs/agents/`) is added,
      edited or removed.
- [ ] The package typechecks strict and the full test suite passes.

## Comments

Completed by Sandcastle.
