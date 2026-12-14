# Shared dashboard test helpers: start the real server on an ephemeral port against a
# fixture tracker tree. Sourced by test files; lives under lib/ so tests/run, which
# globs only tests/*.sh, never runs it as a test file.

# start_dashboard <root> [dashboard args...] — sets DASHBOARD_URL; server is killed on test exit.
start_dashboard() {
  DASHBOARD_LOG="$TEST_TMP/dashboard.log"
  (cd "$(dirname "$1")" && KASTELLAN_DASHBOARD_PORT=0 npx --prefix "$REPO" tsx "$REPO/kastellan/src/cli.ts" dashboard "$@") >"$DASHBOARD_LOG" 2>&1 &
  DASHBOARD_PID=$!
  trap 'kill "$DASHBOARD_PID" 2>/dev/null; teardown_test' EXIT
  local i
  for i in $(seq 100); do
    DASHBOARD_URL="$(grep -o 'http://localhost:[0-9]*' "$DASHBOARD_LOG" || true)"
    [ -n "$DASHBOARD_URL" ] && return 0
    sleep 0.1
  done
  cat "$DASHBOARD_LOG" >&2
  fail "dashboard server did not start"
}

# pin_mtimes <root> — give every file one timestamp, so lane order (newest activity
# first, name as tie-break) is name order whatever the gap between fixture writes.
pin_mtimes() {
  find "$1" -exec touch -d '2026-01-01 00:00:00' {} +
}

make_fixture() {
  FIX="$TEST_TMP/fixture/.scratch"
  mkdir -p "$FIX/alpha/issues" "$FIX/beta/issues" "$FIX/inbox" "$FIX/drafty"
  printf '# 01: First\n\n**Status:** ready-for-human\n\nbody one\n\n## Comments\n\nhello comment\n' > "$FIX/alpha/issues/01-first.md"
  printf '# 02: Second\n\nStatus: done\n' > "$FIX/alpha/issues/02-second.md"
  printf '# Spec\n' > "$FIX/alpha/spec.md"
  printf '# 01: Beta\n\nStatus: weird\n' > "$FIX/beta/issues/01-beta.md"
  printf '# Stray\n' > "$FIX/inbox/stray.md"
  printf '# Draft\n' > "$FIX/drafty/draft.md"
  pin_mtimes "$FIX"
}
