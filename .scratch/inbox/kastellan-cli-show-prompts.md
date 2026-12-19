# Draft: the kastellan CLI shows which agent prompt each handler uses

Status: needs-triage
Date: 2026-12-19
Author: Claude (session: inbox capture)

Raised by the user (2026-12-19). Recorded as stated; nothing below the idea is
decided.

## The idea

The kastellan CLI should be able to expose the agent prompts it uses, and for
which handler each one is used.

## Purpose

Stated by the user (2026-12-19): the reader is the adopter project's coding
harness, not a person. With the prompts in reach, the agent working in that
project can reason about how its tickets will be implemented by the loop, for
example when writing or releasing them.

So the output is for an agent to read: plain text on stdout, stable enough to
be called from a skill or a session.

## Context

Since the loop runs a pinned release, the prompts ship inside the tarball
(`kastellan/src/prompts/` in the source: `plan`, `merge`, `reconcile`,
`task-implement`, `task-review`, `task-document`, `documentation-implement`,
`documentation-review`). From a consuming project, the only way to read what
an agent is told is to dig into `node_modules/@ylefoll/kastellan/`, and nothing
says which handler and leg a given file belongs to.

## Open questions

- Shape of the command: a listing (handler, leg, prompt), printing one
  prompt's text, or both.
- Raw template or the prompt as rendered for a given ticket.
- Whether the loop-level prompts that belong to no handler (plan, merge,
  reconcile) are listed too.
- How the adopter's harness learns the command exists: a line in the
  project's CLAUDE.md (`kastellan init` writes none today), a skill, or the
  ticket-writing skills calling it themselves.
- Whether the listing also shows the model and iteration budget from
  `.sandcastle/pipelines.yaml`.
