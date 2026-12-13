# 04: The `documentation` pipeline

**What to build:** A maintainer can hand the loop a hand-written
documentation ticket (`Type: documentation`). The pipeline table gains a
`documentation` pipeline with the bag `implement: { model, maxIterations }`
and `review: { model }`, both required, 20 iterations in this repo, and the
registry gains its handler.

In a cycle, all planned documentation tickets run one after another in plan
order, in one sandbox on one shared branch whose fixed name the handler
owns, alongside the `task` pipelines. Each implement leg uses a
documentation implement prompt and reports as `implementer` with its ticket
id. A leg that adds commits completes its ticket; a leg that throws or adds
no commit is marked failed, its ticket stays open, and the next ticket runs.
There is no escalation and no Documenter leg. When the branch is ahead, one
review leg runs (one iteration, a documentation review prompt), reporting as
`reviewer` with the branch and no ticket. The handler returns the shared
branch with only the completed tickets, so the merger closes only those; the
branch enters the reconciler's overlap check like any other.

The implement prompt works exactly one ticket, leaves earlier commits on the
branch alone, follows the doc conventions, and, when the docs already
satisfy the ticket, records that finding in the ticket file and commits it;
it never closes the ticket. The review prompt reviews the whole branch diff,
checks every claim against the code, each ticket's acceptance criteria and
the doc conventions, and fixes what is wrong in place; no test or
coding-standard checks. See the spec's "`documentation` handler" and
"Documentation prompts" decisions and user stories 26 to 40 and 49; the
route comes from `../../issues/02-documentation-pipeline-shape.md`.

**Blocked by:** 03

**Status:** ready-for-human

**Type:** task

- [ ] The table has a `documentation` pipeline; start-up refuses when its
      bag lacks `implement.model`, `implement.maxIterations` or
      `review.model`.
- [ ] `--pipelines documentation` works only documentation tickets;
      `--pipelines task` leaves them alone.
- [ ] Several documentation tickets in one cycle run serially on one branch,
      in plan order, each leg starting after the previous one ended; only
      one sandbox is open on that branch.
- [ ] Implement legs use the bag's model and iteration budget; no
      escalation run is ever started.
- [ ] A leg with no commit is marked failed, its ticket is not reported for
      closing, and later tickets still run.
- [ ] Exactly one review runs per cycle when the branch is ahead, with the
      bag's review model, and none when it is not.
- [ ] No Documenter leg runs on the shared branch and the handler raises no
      doc-failure flag.
- [ ] The merger receives the shared branch once and only the completed
      tickets; the reconciler gate receives the branch.
- [ ] The two documentation prompts exist and meet the requirements above,
      including the "already satisfied" recorded-finding rule.
- [ ] The agent docs define **pipeline**, **documentation ticket** and
      **path**, and describe the two shipped pipelines.
- [ ] Tests through the module's driver script cover serial order, the
      shared branch, the single review, no escalation, the failed leg, the
      completed-tickets list, and models and budget taken from the bag.
- [ ] The repo's strict typecheck and the full test suite pass.
