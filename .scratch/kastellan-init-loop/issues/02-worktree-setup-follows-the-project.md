# 02: The worktree set-up follows the project's package manager

**What to build:** The entry scaffolded by `kastellan/loop` gets a worktree
set-up that fits the project it is written into: the install command of the
package manager the project uses, or no worktree block at all for a project
with no `package.json`. A project on pnpm, yarn or bun, or a project that is
not a Node project, gets an entry that works first time. See the spec's
"Worktree set-up" decision and user stories 12 to 15 and 24 (`../spec.md`).

**Blocked by:** 01

**Status:** done
**Labels:** Sandcastle

- [ ] The install command is chosen from the project root at init time:

      | found in the project | install command |
      | --- | --- |
      | `package-lock.json` | `npm install` |
      | `pnpm-lock.yaml` | `pnpm install` |
      | `yarn.lock` | `yarn install` |
      | `bun.lock` or `bun.lockb` | `bun install` |
      | `package.json`, no lockfile | `npm install` |
      | no `package.json` | no worktree block |

- [ ] With several lockfiles present, the first match in the table's order
      wins.
- [ ] When there is a command, the entry runs it as the sandbox-ready hook
      and copies `node_modules` into the worktree.
- [ ] With no `package.json`, the entry passes no worktree set-up and still
      has no branching, loops or argument parsing.
- [ ] Each row of the table is covered by a test that runs the CLI in a
      temporary project and reads the generated entry.
- [ ] The generated entry passes the strict typecheck both with a worktree
      block and without one.
- [ ] Init still reads nothing but the presence of these files; it changes
      nothing outside `.sandcastle/`.

## Comments

Completed by Sandcastle.
