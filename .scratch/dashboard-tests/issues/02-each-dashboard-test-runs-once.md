# 02: Each dashboard test runs once per suite run

**What to build:** A full suite run executes every test once. Today the
Sandcastle-tab tests and the audit-tab tests load the dashboard test file to
get its helpers (starting the server, building the fixture tracker). The
runner executes every test function a file declares after loading, so all
18 dashboard tests run three times: once under their own file and once more
under each of the two files that load it. That is 36 redundant tests, each
starting a real server, in a suite that takes about twelve minutes.

**Blocked by:** None (can start immediately)

**Status:** done
**Labels:** Sandcastle

- [ ] In a full suite run each test name appears once per file that defines
      it; no dashboard test is reported under the Sandcastle-tab or the
      audit-tab file.
- [ ] The Sandcastle-tab and audit-tab tests still have the helpers they
      need and still pass.
- [ ] No test is lost: every test that ran before still runs, once. The
      total drops by exactly the number of duplicates removed (36 as of
      2026-12-14: 321 to 285).
- [ ] The name filter of the test runner still works for dashboard,
      Sandcastle-tab and audit-tab tests.
- [ ] The cause is removed in a way that keeps it from coming back when
      another test file needs the same helpers, not by listing names to
      skip.
- [ ] The full suite passes.

## Comments

Completed by Sandcastle.
