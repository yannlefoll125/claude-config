# Kastellan Dashboard server: assert on the JSON the real server serves.
# Helpers (start_dashboard, make_fixture) live in lib/dashboard.sh.
source "$TESTS_DIR/lib/dashboard.sh"

test_board_serves_lanes_cards_and_bodies() {
  make_fixture
  start_dashboard "$FIX"
  run curl -fsS "$DASHBOARD_URL/api/dashboard"
  assert_status 0
  local lanes cards
  lanes="$(printf '%s' "$output" | node -e 'const b=JSON.parse(require("fs").readFileSync(0));console.log(b.lanes.map(l=>l.name).join(","))')"
  [ "$lanes" = "alpha,beta" ] || fail "lanes were: $lanes"
  cards="$(printf '%s' "$output" | node -e 'const b=JSON.parse(require("fs").readFileSync(0));console.log(b.lanes.flatMap(l=>l.cards.map(c=>c.id+"|"+c.title+"|"+c.status)).join(";"))')"
  [ "$cards" = ".scratch/alpha/issues/01-first.md|01: First|ready-for-human;.scratch/alpha/issues/02-second.md|02: Second|done;.scratch/beta/issues/01-beta.md|01: Beta|weird" ] || fail "cards were: $cards"
  case "$output" in *"hello comment"*) ;; *) fail "ticket body missing comments" ;; esac
}

test_board_reflects_edits_and_is_read_only() {
  make_fixture
  start_dashboard "$FIX"
  printf '# 01: First\n\nStatus: done\n' > "$FIX/alpha/issues/01-first.md"
  run curl -fsS "$DASHBOARD_URL/api/dashboard"
  case "$output" in *'"status":"done"'*) ;; *) fail "edit not reflected" ;; esac
  run curl -sS -o /dev/null -w '%{http_code}' -X POST "$DASHBOARD_URL/api/dashboard"
  assert_eq 405 "$output"
  run curl -fsS "$DASHBOARD_URL/"
  case "$output" in *"Kastellan Dashboard"*) ;; *) fail "page not served" ;; esac
}

test_board_maps_statuses_to_columns() {
  local R="$TEST_TMP/fixture/.scratch" s
  mkdir -p "$R/e/issues"
  for s in needs-triage needs-info ready-for-human ready-for-agent claimed done resolved wontfix bogus-status; do
    printf '# T %s\n\nStatus: %s\n' "$s" "$s" > "$R/e/issues/$s.md"
  done
  printf '# T nostatus\n\nno status line here\n' > "$R/e/issues/nostatus.md"
  printf '# W\n\nType: research\nStatus: claimed\n' > "$R/e/issues/wf.md"
  printf '# D\n\n**Type:**  Documentation \nStatus: claimed\n' > "$R/e/issues/doc.md"
  start_dashboard "$R"
  run curl -fsS "$DASHBOARD_URL/api/dashboard"
  local got
  got="$(printf '%s' "$output" | node -e 'const b=JSON.parse(require("fs").readFileSync(0));console.log(b.lanes.flatMap(l=>l.cards.map(c=>c.id.split("/").pop()+"|"+c.status+"|"+c.column+"|"+c.type)).join("\n"))')"
  local want='bogus-status.md|bogus-status|inbox|task
claimed.md|claimed|ready-for-agent|task
doc.md|claimed|ready-for-agent|documentation
done.md|done|done|task
needs-info.md|needs-info|inbox|task
needs-triage.md|needs-triage|inbox|task
nostatus.md|null|inbox|task
ready-for-agent.md|ready-for-agent|ready-for-agent|task
ready-for-human.md|ready-for-human|ready-for-human|task
resolved.md|resolved|done|task
wf.md|claimed|ready-for-agent|research
wontfix.md|wontfix|wontfix|task'
  [ "$got" = "$want" ] || fail "mapping was: $got"
}

test_board_cards_carry_labels() {
  local R="$TEST_TMP/fixture/.scratch"
  mkdir -p "$R/e/issues"
  printf '# none\n\nStatus: done\n' > "$R/e/issues/01-none.md"
  printf '# one\n\nLabels: Sandcastle\nStatus: done\n' > "$R/e/issues/02-one.md"
  printf '# many\n\n**Labels:** Sandcastle, Urgent, ui-bit\nStatus: done\n' > "$R/e/issues/03-many.md"
  start_dashboard "$R"
  run curl -fsS "$DASHBOARD_URL/api/dashboard"
  local got
  got="$(printf '%s' "$output" | node -e 'const b=JSON.parse(require("fs").readFileSync(0));console.log(b.lanes.flatMap(l=>l.cards.map(c=>c.id.split("/").pop().slice(0,2)+"="+JSON.stringify(c.labels))).join(" "))')"
  assert_eq '01=[] 02=["Sandcastle"] 03=["Sandcastle","Urgent","ui-bit"]' "$got"
  printf '# none\n\nLabels: Later\nStatus: done\n' > "$R/e/issues/01-none.md"
  run curl -fsS "$DASHBOARD_URL/api/dashboard"
  case "$output" in *'"labels":["Later"]'*) ;; *) fail "label edit not picked up" ;; esac
}

test_board_flags_blocked_cards() {
  local R="$TEST_TMP/fixture/.scratch"
  mkdir -p "$R/e/issues" "$R/f/issues"
  printf '# 01\n\nStatus: done\n' > "$R/e/issues/01-a.md"
  printf '# 02\n\nStatus: ready-for-agent\n' > "$R/e/issues/02-b.md"
  printf '# 03 blocked\n\n**Blocked by:** 02 (note 01)\n\nStatus: ready-for-agent\n' > "$R/e/issues/03-c.md"
  printf '# 04 unblocked\n\n**Blocked by:** 01\n\nStatus: ready-for-agent\n' > "$R/e/issues/04-d.md"
  printf '# 05 multi\n\n**Blocked by:** 01, 02\n\nStatus: ready-for-agent\n' > "$R/e/issues/05-e.md"
  printf '# 06 dangling\n\n**Blocked by:** 99\n\nStatus: ready-for-agent\n' > "$R/e/issues/06-f.md"
  printf '# 07 none\n\n**Blocked by:** None\n\nStatus: ready-for-agent\n' > "$R/e/issues/07-g.md"
  printf '# 01 other lane\n\nStatus: ready-for-agent\n' > "$R/f/issues/01-x.md"
  printf '# 02 cross\n\n**Blocked by:** 01\n\nStatus: ready-for-agent\n' > "$R/f/issues/02-y.md"
  printf '# 03 cross-lane\n\n**Blocked by:** 02\n\nStatus: ready-for-agent\n' > "$R/f/issues/03-z.md"
  pin_mtimes "$R"
  start_dashboard "$R"
  run curl -fsS "$DASHBOARD_URL/api/dashboard"
  local got
  got="$(printf '%s' "$output" | node -e 'const b=JSON.parse(require("fs").readFileSync(0));console.log(b.lanes.flatMap(l=>l.cards.map(c=>l.name+c.id.split("/").pop().slice(0,2)+"="+c.blocked)).join(" "))')"
  local want='e01=false e02=false e03=true e04=false e05=true e06=true e07=false f01=false f02=true f03=true'
  [ "$got" = "$want" ] || fail "blocked was: $got"
}

test_board_wontfix_blocker_does_not_block_and_missing_blocker_does() {
  local R="$TEST_TMP/fixture/.scratch"
  mkdir -p "$R/w/issues"
  printf '# 01\n\nStatus: wontfix\n' > "$R/w/issues/01-a.md"
  printf '# 02 after wontfix\n\n**Blocked by:** 01\n\nStatus: ready-for-agent\n' > "$R/w/issues/02-b.md"
  printf '# 03 no such file\n\n**Blocked by:** 42\n\nStatus: ready-for-agent\n' > "$R/w/issues/03-c.md"
  start_dashboard "$R"
  run curl -fsS "$DASHBOARD_URL/api/dashboard"
  local got
  got="$(printf '%s' "$output" | node -e 'const b=JSON.parse(require("fs").readFileSync(0));console.log(b.lanes.flatMap(l=>l.cards.map(c=>c.id.split("/").pop().slice(0,2)+"="+c.blocked)).join(" "))')"
  [ "$got" = "01=false 02=false 03=true" ] || fail "blocked was: $got"
}

test_board_sub_effort_lanes_are_scoped_and_labeled() {
  local R="$TEST_TMP/fixture/.scratch"
  mkdir -p "$R/umb/issues" "$R/umb/one/issues" "$R/umb/two/issues" "$R/umb/plain" "$R/umb/one/deep/issues" "$R/solo/notes"
  printf '# 01: P\n\nStatus: done\n' > "$R/umb/issues/01-p.md"
  printf '# 01: A\n\nStatus: ready-for-human\nBlocked by: 02\n' > "$R/umb/one/issues/01-a.md"
  printf '# 02: B\n\nStatus: done\n' > "$R/umb/one/issues/02-b.md"
  printf '# 01: C\n\nStatus: needs-triage\nBlocked by: 01\n' > "$R/umb/two/issues/01-c.md"
  printf '# 01: D\n\nStatus: done\n' > "$R/umb/one/deep/issues/01-d.md"
  printf '# X\n' > "$R/umb/plain/x.md"
  pin_mtimes "$R"
  start_dashboard "$R"
  run curl -fsS "$DASHBOARD_URL/api/dashboard"
  local got
  got="$(printf '%s' "$output" | node -e 'const b=JSON.parse(require("fs").readFileSync(0));console.log(b.lanes.map(l=>l.label+"|"+l.parent+"|"+l.cards.map(c=>c.id.replace(".scratch/","")).join(",")).join("\n"))')"
  local want='umb / one|umb|umb/one/issues/01-a.md,umb/one/issues/02-b.md
umb / two|umb|umb/two/issues/01-c.md
umb|null|umb/issues/01-p.md'
  [ "$got" = "$want" ] || fail "lanes were: $got"
}

test_board_payload_carries_full_body_and_path_per_card() {
  make_fixture
  start_dashboard "$FIX"
  run curl -fsS "$DASHBOARD_URL/api/dashboard"
  local got
  got="$(printf '%s' "$output" | node -e 'const fs=require("fs");const b=JSON.parse(fs.readFileSync(0));const bad=[];for(const l of b.lanes)for(const c of l.cards){const f=process.argv[1]+"/"+c.id;if(c.body!==fs.readFileSync(f,"utf8")||!c.id.startsWith(".scratch/")||c.id.startsWith("/"))bad.push(c.id)}console.log(bad.join(",")||"ok")' "$(dirname "$FIX")")"
  [ "$got" = "ok" ] || fail "cards with wrong body/path: $got"
  case "$output" in *'## Comments'*'hello comment'*) ;; *) fail "comments section missing" ;; esac
}

test_board_lane_chrome_flags_counts_spec_and_order() {
  local R="$TEST_TMP/fixture/.scratch"
  mkdir -p "$R/zed/issues" "$R/amy/issues" "$R/bob/issues" "$R/cat/issues" "$R/emp/issues"
  printf '# 1\n\nStatus: done\n' > "$R/amy/issues/01.md"
  printf '# 2\n\nStatus: wontfix\n' > "$R/amy/issues/02.md"
  printf '# M\n' > "$R/amy/map.md"
  printf '# 1\n\nStatus: done\n' > "$R/bob/issues/01.md"
  printf '# 2\n\nStatus: ready-for-agent\n' > "$R/bob/issues/02.md"
  printf '# 3\n\nStatus: claimed\n' > "$R/bob/issues/03.md"
  printf '# S\n' > "$R/bob/spec.md"
  printf '# 1\n\nStatus: needs-info\n' > "$R/zed/issues/01.md"
  printf '# 1\n\nStatus: done\n' > "$R/cat/issues/01.md"
  # equal mtimes everywhere: ties fall back to name order
  pin_mtimes "$R"
  start_dashboard "$R"
  local want got
  for want in 1 2; do
    run curl -fsS "$DASHBOARD_URL/api/dashboard"
    got="$(printf '%s' "$output" | node -e 'const b=JSON.parse(require("fs").readFileSync(0));console.log(b.lanes.map(l=>l.name+"|"+l.allDone+"|"+Object.values(l.counts).join("")+"|"+l.spec).join("\n"))')"
    [ "$got" = "bob|false|00210|.scratch/bob/spec.md
zed|false|10000|null
emp|false|00000|null
amy|true|00011|.scratch/amy/map.md
cat|true|00010|null" ] || fail "lanes were: $got"
  done
}

test_board_lanes_ordered_by_recency() {
  local R="$TEST_TMP/fixture/.scratch" got
  mkdir -p "$R/aa/issues" "$R/bb/issues" "$R/cc/issues" "$R/dd/issues"
  printf '# 1\n\nStatus: ready-for-agent\n' > "$R/aa/issues/01.md"
  printf '# 1\n\nStatus: ready-for-agent\n' > "$R/bb/issues/01.md"
  printf '# 1\n\nStatus: done\n' > "$R/cc/issues/01.md"
  printf '# 1\n\nStatus: done\n' > "$R/dd/issues/01.md"
  printf '# S\n' > "$R/aa/spec.md"
  touch -d '2026-01-04' "$R/aa/issues/01.md"; touch -d '2026-01-01' "$R/aa/spec.md"
  touch -d '2026-01-02' "$R/bb/issues/01.md"
  touch -d '2026-01-09' "$R/cc/issues/01.md"
  touch -d '2026-01-03' "$R/dd/issues/01.md"
  start_dashboard "$R"
  lane_order() { run curl -fsS "$DASHBOARD_URL/api/dashboard"; got="$(printf '%s' "$output" | node -e 'const b=JSON.parse(require("fs").readFileSync(0));console.log(b.lanes.map(l=>l.name).join(","))')"; }
  lane_order
  [ "$got" = "aa,bb,cc,dd" ] || fail "order was: $got"
  touch -d '2026-02-01' "$R/bb/issues/01.md"
  lane_order
  [ "$got" = "bb,aa,cc,dd" ] || fail "after touching ticket, order was: $got"
  touch -d '2026-03-01' "$R/dd/issues/01.md"
  lane_order
  [ "$got" = "bb,aa,dd,cc" ] || fail "done group order was: $got"
  touch -d '2026-04-01' "$R/aa/spec.md"
  lane_order
  [ "$got" = "aa,bb,dd,cc" ] || fail "after touching spec, order was: $got"
}

# Watch smoke test: run the npm `board` script's command against a temp copy of
# the server, edit the copy, and expect the live process to serve the new code.
test_board_script_restarts_server_on_code_change() {
  local copy="$TEST_TMP/copy" cmd log="$TEST_TMP/watch.log" url i code
  # Each restart prints a fresh URL (port 0), so always take the last one.
  latest_url() { grep -o 'http://localhost:[0-9]*' "$log" | tail -1 || true; }
  mkdir -p "$copy/.scratch"
  cp -r "$REPO/kastellan/src" "$copy/src"
  echo '{"type":"module"}' > "$copy/package.json"
  ln -s "$REPO/node_modules" "$copy/node_modules"
  cmd="$(node -e 'console.log(require(process.argv[1]).scripts.dashboard)' "$REPO/package.json")"
  cmd="${cmd//kastellan\/src\/cli.ts/$copy/src/cli.ts}"
  cd "$REPO"
  PATH="$REPO/node_modules/.bin:$PATH" KASTELLAN_DASHBOARD_PORT=0 setsid bash -c "exec $cmd $copy/.scratch" >"$log" 2>&1 &
  WATCH_PID=$!
  trap 'kill -- -"$WATCH_PID" 2>/dev/null; teardown_test' EXIT
  for i in $(seq 100); do
    url="$(latest_url)"
    [ -n "$url" ] && break
    sleep 0.1
  done
  [ -n "$url" ] || { cat "$log" >&2; fail "watched server did not start"; }
  run curl -sS -o /dev/null -w '%{http_code}' -X POST "$url/api/dashboard"
  assert_eq 405 "$output"
  sed -i 's/writeHead(405,/writeHead(418,/' "$copy/src/dashboard/server.mts"
  for i in $(seq 100); do
    url="$(latest_url)"
    code="$(curl -sS -o /dev/null -w '%{http_code}' -X POST "$url/api/dashboard" 2>/dev/null || true)"
    [ "$code" = 418 ] && return 0
    sleep 0.1
  done
  cat "$log" >&2
  fail "server did not pick up the code change (last status $code)"
}

test_board_poll_carries_page_hash_that_tracks_page_file() {
  make_fixture
  cp "$REPO/kastellan/src/dashboard/index.html" "$TEST_TMP/page.html"
  KASTELLAN_DASHBOARD_PAGE="$TEST_TMP/page.html" start_dashboard "$FIX"
  local h1 h2 h3
  hash_of() { curl -fsS "$DASHBOARD_URL/api/dashboard" | node -e 'console.log(JSON.parse(require("fs").readFileSync(0)).pageHash||"")'; }
  h1="$(hash_of)"
  [ -n "$h1" ] || fail "no pageHash in poll"
  printf '<!-- x -->' >> "$TEST_TMP/page.html"
  h2="$(hash_of)"
  [ "$h1" != "$h2" ] || fail "hash unchanged after page edit"
  printf '# 01: First\n\nStatus: done\n' > "$FIX/alpha/issues/01-first.md"
  h3="$(hash_of)"
  assert_eq "$h2" "$h3"
}

test_board_tabs_follow_config_toggles() {
  make_fixture
  start_dashboard "$FIX"
  run curl -fsS "$DASHBOARD_URL/api/dashboard"
  case "$output" in *'"tabs":{"sandcastle":true,"audit":true}'*) ;; *) fail "default tabs: $output" ;; esac
  kill "$DASHBOARD_PID"
  KASTELLAN_AUDIT_ENABLED=0 KASTELLAN_RECORDER=false start_dashboard "$FIX"
  run curl -fsS "$DASHBOARD_URL/api/dashboard"
  case "$output" in *'"tabs":{"sandcastle":false,"audit":false}'*) ;; *) fail "off tabs: $output" ;; esac
  run curl -sS -o /dev/null -w '%{http_code}' "$DASHBOARD_URL/api/audit"
  assert_eq 404 "$output"
  run curl -sS -o /dev/null -w '%{http_code}' "$DASHBOARD_URL/api/sandcastle"
  assert_eq 404 "$output"
}

test_board_reads_shared_config_file_for_port_and_root() {
  make_fixture
  mkdir -p "$TEST_TMP/fixture/.sandcastle"
  printf '{"tracker":{"root":".scratch"},"audit":{"enabled":false}}' > "$TEST_TMP/fixture/.sandcastle/kastellan.json"
  start_dashboard "$FIX"
  run curl -fsS "$DASHBOARD_URL/api/dashboard"
  case "$output" in *'"audit":false'*) ;; *) fail "config file ignored: $output" ;; esac
}

test_board_port_flag_overrides_env_and_config() {
  make_fixture
  mkdir -p "$TEST_TMP/fixture/.sandcastle"
  printf '{"dashboard":{"port":1}}' > "$TEST_TMP/fixture/.sandcastle/kastellan.json"
  local port=$((20000 + RANDOM % 20000))
  start_dashboard "$FIX" --port "$port"
  assert_eq "http://localhost:$port" "$DASHBOARD_URL"
  run curl -fsS -o /dev/null -w '%{http_code}' "$DASHBOARD_URL/api/dashboard"
  assert_eq 200 "$output"
}

test_board_port_flag_rejects_non_numeric() {
  make_fixture
  run bash -c 'cd "$1" && npx --prefix "$REPO" tsx "$REPO/kastellan/src/cli.ts" dashboard --port abc 2>&1' _ "$TEST_TMP/fixture"
  case "$output" in *'--port must be an integer'*) ;; *) fail "no port error: $output" ;; esac
}

test_board_page_renders_unknown_roles_generically() {
  run grep -c 'r.role ?? "?"' "$REPO/kastellan/src/dashboard/index.html"
  assert_eq 1 "$output"
}

test_dashboard_old_board_names_no_longer_work() {
  make_fixture
  run bash -c 'cd "$1" && npx --prefix "$REPO" tsx "$REPO/kastellan/src/cli.ts" board 2>&1' _ "$TEST_TMP/fixture"
  assert_status 2
  case "$output" in *usage*dashboard*) ;; *) fail "no usage for old command: $output" ;; esac
  mkdir -p "$TEST_TMP/fixture/.sandcastle"
  printf '{"board":{"port":1}}' > "$TEST_TMP/fixture/.sandcastle/kastellan.json"
  KASTELLAN_BOARD_PORT=1 start_dashboard "$FIX" --port 0
  run curl -sS -o /dev/null -w '%{http_code}' "$DASHBOARD_URL/api/board"
  assert_eq 404 "$output"
}

# A run directory (env or settings file) points status and audit at the run copy; the tracker stays here.
test_board_follows_the_run_directory_for_status_and_audit() {
  make_fixture
  local run="$TEST_TMP/run-copy"
  mkdir -p "$run/.sandcastle"
  printf '{"session":"in-run-copy","agents":[]}' > "$run/.sandcastle/status.json"
  printf '{"event":"from-run-copy"}\n' > "$run/.sandcastle/audit.jsonl"
  KASTELLAN_RUN_DIR="$run" start_dashboard "$FIX"
  run curl -fsS "$DASHBOARD_URL/api/sandcastle"
  case "$output" in *in-run-copy*) ;; *) fail "status not from run copy: $output" ;; esac
  run curl -fsS "$DASHBOARD_URL/api/audit"
  case "$output" in *from-run-copy*) ;; *) fail "audit not from run copy: $output" ;; esac
  run curl -fsS "$DASHBOARD_URL/api/dashboard"
  case "$output" in *"hello comment"*) ;; *) fail "tracker not the main repo's" ;; esac
}

test_board_follows_the_run_directory_from_the_settings_file() {
  make_fixture
  local run="$TEST_TMP/run-copy"
  mkdir -p "$run/.sandcastle" "$TEST_TMP/fixture/.sandcastle"
  printf '{"session":"via-file","agents":[]}' > "$run/.sandcastle/status.json"
  printf 'KASTELLAN_RUN_DIR=%s\n' "$run" > "$TEST_TMP/fixture/.sandcastle/.kastellan.env"
  start_dashboard "$FIX"
  run curl -fsS "$DASHBOARD_URL/api/sandcastle"
  case "$output" in *via-file*) ;; *) fail "status not from run copy: $output" ;; esac
}

test_board_with_a_missing_run_directory_shows_the_empty_state() {
  make_fixture
  KASTELLAN_RUN_DIR="$TEST_TMP/not-there-yet" start_dashboard "$FIX"
  run curl -fsS "$DASHBOARD_URL/api/sandcastle"
  assert_status 0
  case "$output" in *'"session":null'*) ;; *) fail "not empty state: $output" ;; esac
}
