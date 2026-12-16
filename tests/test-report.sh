# Test reports left by tests/run. Each test drives a copy of the runner in a
# small fixture git repo and reads the record it leaves there; the real
# history file is never touched.

# make_report_fixture — fixture repo with a copy of the runner and a tiny
# green test file; sets FIX and HISTORY.
make_report_fixture() {
  FIX="$TEST_TMP/fixture"
  HISTORY="$FIX/.test-reports/history.jsonl"
  mkdir -p "$FIX/tests"
  git -C "$FIX" init -q
  git -C "$FIX" config user.name fixture
  git -C "$FIX" config user.email fixture@example.invalid
  cp "$REPO/tests/run" "$FIX/tests/run"
  printf '.test-reports/\n' > "$FIX/.gitignore"
  printf 'setup_test() { :; }\nteardown_test() { :; }\n' > "$FIX/tests/helpers.sh"
  printf 'test_alpha() { true; }\ntest_beta() { true; }\n' > "$FIX/tests/one.sh"
  git -C "$FIX" add -A
  git -C "$FIX" commit -qm init
}

# last_record — newest history line.
last_record() { tail -n 1 "$HISTORY"; }

test_report_full_green_run_records_it() {
  make_report_fixture
  out="$("$FIX/tests/run")"
  [ "$out" = "$(printf '[1/2] ok   one test_alpha\n[2/2] ok   one test_beta\n2 passed, 0 failed')" ] || fail "output changed: $out"
  rec="$(last_record)"
  head="$(git -C "$FIX" rev-parse HEAD)"
  [ "$(jq -r .startCommit <<<"$rec")" = "$head" ] || fail "start commit: $rec"
  [ "$(jq -r .endCommit <<<"$rec")" = "$head" ] || fail "end commit: $rec"
  [ "$(jq -r .startClean <<<"$rec")" = true ] || fail "start clean: $rec"
  [ "$(jq -r .endClean <<<"$rec")" = true ] || fail "end clean: $rec"
  [ "$(jq -r .filter <<<"$rec")" = "" ] || fail "filter: $rec"
  [ "$(jq -r .passed <<<"$rec")" = 2 ] || fail "passed: $rec"
  [ "$(jq -r .failed <<<"$rec")" = 0 ] || fail "failed: $rec"
  [ "$(jq -c .failedNames <<<"$rec")" = '[]' ] || fail "names: $rec"
  jq -e '(.startedAt | test("^[0-9]{4}-")) and (.endedAt | test("^[0-9]{4}-"))' <<<"$rec" >/dev/null || fail "times: $rec"
}

test_report_failure_records_names_and_keeps_exit_code() {
  make_report_fixture
  printf 'test_bad() { false; }\n' > "$FIX/tests/two.sh"
  code=0
  "$FIX/tests/run" >"$TEST_TMP/out" 2>&1 || code=$?
  [ "$code" -eq 1 ] || fail "exit code $code"
  grep -qx '2 passed, 1 failed' "$TEST_TMP/out" || fail "summary changed"
  rec="$(last_record)"
  [ "$(jq -r .passed <<<"$rec")" = 2 ] || fail "passed: $rec"
  [ "$(jq -r .failed <<<"$rec")" = 1 ] || fail "failed: $rec"
  [ "$(jq -c .failedNames <<<"$rec")" = '["two test_bad"]' ] || fail "names: $rec"
}

test_report_filtered_run_records_the_filter() {
  make_report_fixture
  "$FIX/tests/run" alpha >/dev/null
  rec="$(last_record)"
  [ "$(jq -r .filter <<<"$rec")" = alpha ] || fail "filter: $rec"
  [ "$(jq -r .passed <<<"$rec")" = 1 ] || fail "passed: $rec"
}

test_report_dirty_tree_is_recorded() {
  make_report_fixture
  echo change >> "$FIX/tests/helpers.sh"
  "$FIX/tests/run" >/dev/null
  rec="$(last_record)"
  [ "$(jq -r .startClean <<<"$rec")" = false ] || fail "start clean: $rec"
  [ "$(jq -r .endClean <<<"$rec")" = false ] || fail "end clean: $rec"
}

test_report_commit_during_run_splits_start_and_end() {
  make_report_fixture
  printf 'test_commit() { git -C "$REPO" commit -q --allow-empty -m mid; }\n' > "$FIX/tests/two.sh"
  git -C "$FIX" add -A
  git -C "$FIX" commit -qm add-two
  start="$(git -C "$FIX" rev-parse HEAD)"
  "$FIX/tests/run" >/dev/null
  rec="$(last_record)"
  [ "$(jq -r .startCommit <<<"$rec")" = "$start" ] || fail "start: $rec"
  [ "$(jq -r .endCommit <<<"$rec")" = "$(git -C "$FIX" rev-parse HEAD)" ] || fail "end: $rec"
  [ "$(jq -r .startCommit <<<"$rec")" != "$(jq -r .endCommit <<<"$rec")" ] || fail "commits equal: $rec"
}

test_report_two_runs_leave_two_records() {
  make_report_fixture
  "$FIX/tests/run" >/dev/null
  "$FIX/tests/run" beta >/dev/null
  [ "$(wc -l < "$HISTORY")" -eq 2 ] || fail "expected two lines"
  [ "$(head -n 1 "$HISTORY" | jq -r .filter)" = "" ] || fail "first record lost"
  [ "$(last_record | jq -r .filter)" = beta ] || fail "second record wrong"
}

test_report_unwritable_history_warns_without_failing() {
  make_report_fixture
  printf 'blocked' > "$FIX/.test-reports"
  code=0
  "$FIX/tests/run" >"$TEST_TMP/out" 2>"$TEST_TMP/err" || code=$?
  [ "$code" -eq 0 ] || fail "exit code $code"
  grep -q 'could not write the test report' "$TEST_TMP/err" || fail "no warning"
}

test_report_interrupted_run_writes_nothing() {
  make_report_fixture
  printf 'test_slow() { sleep 31.37; }\n' > "$FIX/tests/two.sh"
  "$FIX/tests/run" >/dev/null 2>&1 &
  pid=$!
  sleep 1
  kill -TERM "$pid"
  pkill -f 'sleep 31.37' || true
  wait "$pid" 2>/dev/null || true
  [ ! -e "$HISTORY" ] || fail "record written: $(cat "$HISTORY")"
}

test_progress_filtered_run_shows_filtered_total() {
  make_report_fixture
  out="$("$FIX/tests/run" alpha)"
  [ "$out" = "$(printf '[1/1] ok   one test_alpha\n1 passed, 0 failed')" ] || fail "output: $out"
}

test_progress_counter_is_padded_to_total_width() {
  make_report_fixture
  : > "$FIX/tests/two.sh"
  for k in 01 02 03 04 05 06 07 08; do printf 'test_t%s() { true; }\n' "$k" >> "$FIX/tests/two.sh"; done
  out="$("$FIX/tests/run")"
  grep -qxF '[ 1/10] ok   one test_alpha' <<<"$out" || fail "not padded: $out"
  grep -qxF '[10/10] ok   two test_t08' <<<"$out" || fail "last line: $out"
}

test_progress_failing_test_still_advances_counter() {
  make_report_fixture
  printf 'test_bad() { echo boom; false; }\n' > "$FIX/tests/two.sh"
  "$FIX/tests/run" >"$TEST_TMP/out" 2>&1 || true
  grep -qxF '[3/3] FAIL two test_bad' "$TEST_TMP/out" || fail "counter: $(cat "$TEST_TMP/out")"
  grep -qxF '     | boom' "$TEST_TMP/out" || fail "captured output missing"
}

test_progress_no_match_prints_no_result_line() {
  make_report_fixture
  out="$("$FIX/tests/run" nomatch)"
  [ "$out" = "0 passed, 0 failed" ] || fail "output: $out"
}

# make_elsewhere_fixture — report fixture as main repo plus a run directory; sets RUNDIR.
make_elsewhere_fixture() {
  make_report_fixture
  RUNDIR="$TEST_TMP/rundir"
}
elsewhere() { (cd "$FIX" && "$REPO/scripts/test-elsewhere" "$@"); }

test_elsewhere_without_a_run_dir_runs_in_place() {
  make_elsewhere_fixture
  run elsewhere
  assert_status 0
  [ "$(wc -l < "$HISTORY")" -eq 1 ] || fail "history: $(cat "$HISTORY")"
  [ "$(jq -r 'has("runDir")' <<<"$(last_record)")" = false ] || fail "runDir on in-place line"
}

test_elsewhere_refuses_uncommitted_changes() {
  make_elsewhere_fixture
  echo change >> "$FIX/tests/one.sh"
  KASTELLAN_RUN_DIR="$RUNDIR" run elsewhere
  assert_status 1
  case "$stderr" in *"only tests commits"*) ;; *) fail "message: $stderr";; esac
  [ ! -e "$RUNDIR" ] || fail "run copy was created"
  [ ! -e "$HISTORY" ] || fail "history written"
}

test_elsewhere_green_run_is_imported_with_the_run_dir() {
  make_elsewhere_fixture
  KASTELLAN_RUN_DIR="$RUNDIR" run elsewhere
  assert_status 0
  case "$output" in *"2 passed, 0 failed"*) ;; *) fail "output: $output";; esac
  [ "$(wc -l < "$HISTORY")" -eq 1 ] || fail "history: $(cat "$HISTORY")"
  rec="$(last_record)"
  [ "$(jq -r .runDir <<<"$rec")" = "$RUNDIR" ] || fail "runDir: $rec"
  [ "$(jq -r .schemaVersion <<<"$rec")" = 1 ] || fail "schema: $rec"
  [ "$(jq -r .startCommit <<<"$rec")" = "$(git -C "$FIX" rev-parse HEAD)" ] || fail "commit: $rec"
  [ "$(jq -r .endClean <<<"$rec")" = true ] || fail "clean: $rec"
}

test_elsewhere_red_and_filtered_runs_are_imported_once_each() {
  make_elsewhere_fixture
  printf 'test_bad() { false; }\n' > "$FIX/tests/two.sh"
  git -C "$FIX" add -A && git -C "$FIX" commit -qm two
  KASTELLAN_RUN_DIR="$RUNDIR" run elsewhere
  assert_status 1
  [ "$(wc -l < "$HISTORY")" -eq 1 ] || fail "after red: $(cat "$HISTORY")"
  [ "$(jq -r .failed <<<"$(last_record)")" = 1 ] || fail "red record"
  KASTELLAN_RUN_DIR="$RUNDIR" run elsewhere alpha
  assert_status 0
  [ "$(wc -l < "$HISTORY")" -eq 2 ] || fail "after filtered: $(cat "$HISTORY")"
  rec="$(last_record)"
  [ "$(jq -r .filter <<<"$rec")" = alpha ] || fail "filter: $rec"
  [ "$(jq -r .runDir <<<"$rec")" = "$RUNDIR" ] || fail "runDir: $rec"
}

test_elsewhere_does_not_reimport_older_run_copy_lines() {
  make_elsewhere_fixture
  mkdir -p "$RUNDIR"
  KASTELLAN_RUN_DIR="$RUNDIR" run elsewhere
  # The first run left a line in the run copy's history; the next run must import only its own.
  KASTELLAN_RUN_DIR="$RUNDIR" run elsewhere beta
  assert_status 0
  [ "$(wc -l < "$HISTORY")" -eq 2 ] || fail "history: $(cat "$HISTORY")"
  [ "$(wc -l < "$RUNDIR/.test-reports/history.jsonl")" -eq 2 ] || fail "run copy history"
}

test_elsewhere_imports_nothing_when_exec_did_not_run_the_suite() {
  make_elsewhere_fixture
  git -C "$FIX" checkout -q --detach
  KASTELLAN_RUN_DIR="$RUNDIR" run elsewhere
  assert_status 125
  [ ! -e "$HISTORY" ] || fail "imported after a refusal"
}

test_elsewhere_imports_nothing_after_an_interrupt() {
  make_elsewhere_fixture
  printf 'test_hang() { kill -INT $PPID; sleep 5; }\n' > "$FIX/tests/two.sh"
  git -C "$FIX" add -A && git -C "$FIX" commit -qm hang
  KASTELLAN_RUN_DIR="$RUNDIR" run elsewhere
  [ "$status" -ne 0 ] || fail "status $status"
  [ ! -e "$HISTORY" ] || fail "imported after an interrupt: $(cat "$HISTORY")"
}
