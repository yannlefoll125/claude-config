# Issue board server: start the real server on an ephemeral port against a
# fixture tracker tree and assert on the JSON it serves.

# start_board <root> — sets BOARD_URL; server is killed on test exit.
start_board() {
  BOARD_LOG="$TEST_TMP/board.log"
  PORT=0 npx --prefix "$REPO" tsx "$REPO/board/server.mts" "$1" >"$BOARD_LOG" 2>&1 &
  BOARD_PID=$!
  trap 'kill "$BOARD_PID" 2>/dev/null; teardown_test' EXIT
  local i
  for i in $(seq 100); do
    BOARD_URL="$(grep -o 'http://localhost:[0-9]*' "$BOARD_LOG" || true)"
    [ -n "$BOARD_URL" ] && return 0
    sleep 0.1
  done
  cat "$BOARD_LOG" >&2
  fail "board server did not start"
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
}

test_board_serves_lanes_cards_and_bodies() {
  make_fixture
  start_board "$FIX"
  run curl -fsS "$BOARD_URL/api/board"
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
  start_board "$FIX"
  printf '# 01: First\n\nStatus: done\n' > "$FIX/alpha/issues/01-first.md"
  run curl -fsS "$BOARD_URL/api/board"
  case "$output" in *'"status":"done"'*) ;; *) fail "edit not reflected" ;; esac
  run curl -sS -o /dev/null -w '%{http_code}' -X POST "$BOARD_URL/api/board"
  assert_eq 405 "$output"
  run curl -fsS "$BOARD_URL/"
  case "$output" in *"Issue board"*) ;; *) fail "page not served" ;; esac
}

test_board_maps_statuses_to_columns() {
  local R="$TEST_TMP/fixture/.scratch" s
  mkdir -p "$R/e/issues"
  for s in needs-triage needs-info ready-for-human ready-for-agent claimed done resolved wontfix bogus-status; do
    printf '# T %s\n\nStatus: %s\n' "$s" "$s" > "$R/e/issues/$s.md"
  done
  printf '# T nostatus\n\nno status line here\n' > "$R/e/issues/nostatus.md"
  printf '# W\n\nType: research\nStatus: claimed\n' > "$R/e/issues/wf.md"
  start_board "$R"
  run curl -fsS "$BOARD_URL/api/board"
  local got
  got="$(printf '%s' "$output" | node -e 'const b=JSON.parse(require("fs").readFileSync(0));console.log(b.lanes.flatMap(l=>l.cards.map(c=>c.id.split("/").pop()+"|"+c.status+"|"+c.column+"|"+c.type)).join("\n"))')"
  local want='bogus-status.md|bogus-status|inbox|null
claimed.md|claimed|ready-for-agent|null
done.md|done|done|null
needs-info.md|needs-info|inbox|null
needs-triage.md|needs-triage|inbox|null
nostatus.md|null|inbox|null
ready-for-agent.md|ready-for-agent|ready-for-agent|null
ready-for-human.md|ready-for-human|ready-for-human|null
resolved.md|resolved|done|null
wf.md|claimed|ready-for-agent|research
wontfix.md|wontfix|wontfix|null'
  [ "$got" = "$want" ] || fail "mapping was: $got"
}

test_board_payload_carries_full_body_and_path_per_card() {
  make_fixture
  start_board "$FIX"
  run curl -fsS "$BOARD_URL/api/board"
  local got
  got="$(printf '%s' "$output" | node -e 'const fs=require("fs");const b=JSON.parse(fs.readFileSync(0));const bad=[];for(const l of b.lanes)for(const c of l.cards){const f=process.argv[1]+"/"+c.id;if(c.body!==fs.readFileSync(f,"utf8")||!c.id.startsWith(".scratch/")||c.id.startsWith("/"))bad.push(c.id)}console.log(bad.join(",")||"ok")' "$(dirname "$FIX")")"
  [ "$got" = "ok" ] || fail "cards with wrong body/path: $got"
  case "$output" in *'## Comments'*'hello comment'*) ;; *) fail "comments section missing" ;; esac
}
