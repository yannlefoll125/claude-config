# 01: Rename the web app to Kastellan Dashboard

**What to build:** The web app kastellan serves is the Kastellan Dashboard in
every technical name, with no alias for the old "board" names. A maintainer
starts it with `kastellan dashboard`, sets its port with the `dashboard.port`
config key, the `KASTELLAN_DASHBOARD_PORT` variable or the existing `--port`
flag, and overrides its page with `KASTELLAN_DASHBOARD_PAGE`. `kastellan init`
offers `--dashboard-port`. The server's JSON endpoint for the tracker board,
the source directory, the start-up message, the package description and this
repo's npm script (`npm run dashboard`) follow the same rule. "Board" from now
on means one view inside the dashboard; the existing ticket view is the
tracker board. Behaviour is otherwise unchanged. See the spec's "Kastellan
Dashboard" decisions and user stories 44 to 48.

**Blocked by:** None (can start immediately)

**Status:** done

**Type:** task

- [ ] `kastellan dashboard [trackerRoot] [--port <n>]` starts the server;
      `kastellan board` is no longer a command and prints usage.
- [ ] The config key is `dashboard.port`; a `board.port` key in the config
      file is ignored like any unknown key.
- [ ] `KASTELLAN_DASHBOARD_PORT` and `KASTELLAN_DASHBOARD_PAGE` are honoured;
      the old `KASTELLAN_BOARD_*` variables have no effect.
- [ ] `kastellan init` accepts `--dashboard-port` and no longer accepts
      `--board-port`; what it scaffolds uses the new names.
- [ ] The tracker board's JSON endpoint is served under a `dashboard` name
      and the old path is not served; the page uses the new path.
- [ ] This repo's npm script is `dashboard`; the usage text, start-up message
      and package description say "dashboard".
- [ ] Repo documents and skills that name the web app or its command by the
      old name are updated (the root glossary where it does, the
      instrument-sandcastle-main skill); past specs and decision logs under
      `.scratch/` are left as written.
- [ ] Existing tests at the dashboard server seam (real server, ephemeral
      port, fixture tree) and the config-loader tests are updated to the new
      names, and assert the old command, variables and endpoint no longer
      work.
- [ ] The package typechecks strict and the full test suite passes.

## Comments

Completed by Sandcastle.
