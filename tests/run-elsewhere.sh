# The run-elsewhere launcher, driven through a fixture entry in a throwaway git repo.
# No test runs the launcher against this repo.

make_run_fixture() {
  MAIN="$TEST_TMP/main"
  RUNDIR="$TEST_TMP/run"
  mkdir -p "$MAIN"
  git -C "$MAIN" init -q -b main
  git -C "$MAIN" config user.email t@t
  git -C "$MAIN" config user.name t
  echo base > "$MAIN/base.txt"
  printf ".sandcastle/\nnode_modules/\n" > "$MAIN/.gitignore"
  mkdir -p "$MAIN/.sandcastle"
  printf 'TOKEN=abc\nBLANK=\n' > "$MAIN/.sandcastle/.env"
  git -C "$MAIN" add -A
  git -C "$MAIN" commit -qm init
}

entry() { (cd "$MAIN" && "$REPO/node_modules/.bin/tsx" "$REPO/tests/run-elsewhere.mts" "$@"); }

test_run_elsewhere_without_a_setting_runs_in_place_and_prints_nothing_new() {
  make_run_fixture
  FAKE_LOOP=commit run entry --pipelines a
  assert_status 0
  assert_line "loop cwd=$(cd "$MAIN" && pwd -P)"
  assert_line "loop argv=--pipelines a"
  assert_line "result=loop-result"
  case "$output" in *elsewhere*) fail "printed the elsewhere line: $output";; esac
  [ -z "$(git -C "$MAIN" branch --list 'kastellan/*')" ] || fail "a result branch was created"
  [ -f "$MAIN/loop-made.txt" ] || fail "loop did not run in place"
}

test_run_elsewhere_runs_in_a_copy_and_lands_by_fast_forward() {
  make_run_fixture
  FAKE_LOOP=commit run entry --run-dir "$RUNDIR" --pipelines a
  assert_status 0
  first="$(head -n3 <<<"$output" | grep -F 'runs elsewhere')"
  [ -n "$first" ] || fail "no visible elsewhere line near the top: $output"
  case "$first" in *"$RUNDIR"*main*) ;; *) fail "line lacks path or branch: $first";; esac
  assert_line "loop cwd=$(cd "$RUNDIR" && pwd -P)"
  assert_line "loop argv=--pipelines a"
  assert_line "loop env=unset"
  assert_line "result=loop-result"
  [ -f "$MAIN/loop-made.txt" ] || fail "result not landed in the source branch"
  assert_eq "loop commit" "$(git -C "$MAIN" log -1 --format=%s)"
  assert_eq "$(git -C "$MAIN" rev-parse main)" "$(git -C "$MAIN" rev-parse kastellan/run/main)"
  assert_eq 2 "$(git -C "$MAIN" rev-list --count main)"
}

test_run_elsewhere_flag_beats_environment_and_relative_dir_resolves_against_main_repo() {
  make_run_fixture
  KASTELLAN_RUN_DIR="$TEST_TMP/from-env" FAKE_LOOP=none run entry --run-dir ../rel
  assert_status 0
  assert_line "loop cwd=$(cd "$TEST_TMP/rel" && pwd -P)"
  [ ! -e "$TEST_TMP/from-env" ] || fail "environment variable won over the flag"
}

test_run_elsewhere_environment_variable_alone_sets_the_run_dir_and_is_hidden_from_the_loop() {
  make_run_fixture
  KASTELLAN_RUN_DIR="$RUNDIR" FAKE_LOOP=none run entry
  assert_status 0
  assert_line "loop cwd=$(cd "$RUNDIR" && pwd -P)"
  assert_line "loop env=unset"
}

test_run_elsewhere_refresh_resets_to_the_source_tip_and_keeps_untracked_files() {
  make_run_fixture
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  assert_status 0
  echo keep > "$RUNDIR/untracked.log"
  echo more >> "$MAIN/base.txt"
  git -C "$MAIN" commit -qam second
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  assert_status 0
  assert_eq "$(git -C "$MAIN" rev-parse main)" "$(git -C "$RUNDIR" rev-parse HEAD)"
  [ -f "$RUNDIR/untracked.log" ] || fail "untracked file lost"
}

# No global identity, and git refuses to guess one: only repo-local config can supply it.
hide_git_identity() {
  : > "$TEST_TMP/empty-gitconfig"
  export GIT_CONFIG_GLOBAL="$TEST_TMP/empty-gitconfig" GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=user.useConfigOnly GIT_CONFIG_VALUE_0=true
}

test_run_elsewhere_run_copy_commits_under_the_main_repo_identity_and_follows_changes() {
  make_run_fixture
  hide_git_identity
  git -C "$MAIN" config user.name "Main Person"
  git -C "$MAIN" config user.email main@example.com
  FAKE_LOOP=ident run entry --run-dir "$RUNDIR"
  assert_status 0
  assert_eq "Main Person <main@example.com>" "$(git -C "$MAIN" log -1 --format='%an <%ae>')"
  assert_eq "audit commit" "$(git -C "$MAIN" log -1 --format=%s)"
  git -C "$MAIN" config user.name "Other Person"
  git -C "$MAIN" config user.email other@example.com
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  assert_status 0
  assert_eq "Other Person" "$(git -C "$RUNDIR" config user.name)"
  assert_eq "other@example.com" "$(git -C "$RUNDIR" config user.email)"
}

test_run_elsewhere_writes_no_identity_when_the_main_repo_has_none() {
  make_run_fixture
  hide_git_identity
  git -C "$MAIN" config --unset user.name
  git -C "$MAIN" config --unset user.email
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  assert_status 0
  [ -z "$(git -C "$RUNDIR" config --local --get user.name)" ] || fail "wrote a name"
  [ -z "$(git -C "$RUNDIR" config --local --get user.email)" ] || fail "wrote an email"
  case "$output" in *identity*) fail "printed about identity: $output";; esac
}

test_run_elsewhere_no_commit_means_no_result_branch() {
  make_run_fixture
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  assert_status 0
  [ -z "$(git -C "$MAIN" branch --list 'kastellan/*')" ] || fail "result branch pushed without commits"
}

test_run_elsewhere_lands_with_a_merge_commit_when_the_source_branch_moved() {
  make_run_fixture
  FAKE_LOOP=commit FAKE_MAIN="$MAIN" run entry --run-dir "$RUNDIR"
  assert_status 0
  [ -f "$MAIN/loop-made.txt" ] && [ -f "$MAIN/user.txt" ] || fail "both lines of work must survive"
  assert_eq 2 "$(git -C "$MAIN" rev-list --parents -1 main | wc -w | awk '{print $1-1}')" "merge commit parents"
}

test_run_elsewhere_refuses_a_detached_head() {
  make_run_fixture
  git -C "$MAIN" checkout -q --detach
  FAKE_LOOP=commit run entry --run-dir "$RUNDIR"
  [ "$status" -ne 0 ] || fail "should refuse"
  case "$stderr" in *"detached HEAD"*) ;; *) fail "reason missing: $stderr";; esac
  [ ! -e "$RUNDIR" ] || fail "run directory touched"
}

test_run_elsewhere_refuses_a_run_directory_inside_the_main_repo() {
  make_run_fixture
  FAKE_LOOP=commit run entry --run-dir inside
  [ "$status" -ne 0 ] || fail "should refuse"
  case "$stderr" in *"inside the main repo"*) ;; *) fail "reason missing: $stderr";; esac
  [ ! -e "$MAIN/inside" ] || fail "run directory created"
}

test_run_elsewhere_refuses_a_foreign_non_empty_directory() {
  make_run_fixture
  mkdir -p "$RUNDIR"; echo x > "$RUNDIR/stuff"
  FAKE_LOOP=commit run entry --run-dir "$RUNDIR"
  [ "$status" -ne 0 ] || fail "should refuse"
  case "$stderr" in *"not a clone"*) ;; *) fail "reason missing: $stderr";; esac
  [ -f "$RUNDIR/stuff" ] && [ ! -d "$RUNDIR/.git" ] || fail "directory touched"
}

settings() { mkdir -p "$MAIN/.sandcastle"; printf '%s\n' "$@" > "$MAIN/.sandcastle/.kastellan.env"; }

test_run_elsewhere_settings_file_sets_the_run_dir_and_is_not_copied() {
  make_run_fixture
  settings "KASTELLAN_RUN_DIR=$RUNDIR"
  FAKE_LOOP=none run entry
  assert_status 0
  assert_line "loop cwd=$(cd "$RUNDIR" && pwd -P)"
  assert_line "loop env=unset"
  [ ! -e "$RUNDIR/.sandcastle/.kastellan.env" ] || fail "settings file copied"
}

test_run_elsewhere_environment_beats_settings_file() {
  make_run_fixture
  settings "KASTELLAN_RUN_DIR=$TEST_TMP/from-file"
  KASTELLAN_RUN_DIR="$RUNDIR" FAKE_LOOP=none run entry
  assert_line "loop cwd=$(cd "$RUNDIR" && pwd -P)"
  [ ! -e "$TEST_TMP/from-file" ] || fail "file won over environment"
}

test_run_elsewhere_flag_beats_settings_file() {
  make_run_fixture
  settings "KASTELLAN_RUN_DIR=$TEST_TMP/from-file"
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  assert_line "loop cwd=$(cd "$RUNDIR" && pwd -P)"
  [ ! -e "$TEST_TMP/from-file" ] || fail "file won over flag"
}

test_run_elsewhere_settings_file_other_lines_load_without_overriding() {
  make_run_fixture
  settings "# c" "KASTELLAN_FOO=fromfile" "KASTELLAN_BAR=fromfile" "OTHER=x"
  FAKE_LOOP=none KASTELLAN_BAR=fromenv run entry
  assert_status 0
  assert_line "loop foo=fromfile"
  assert_line "loop bar=fromenv"
  assert_line "loop other=unset"
}

test_run_elsewhere_tracked_settings_file_warns_and_continues() {
  make_run_fixture
  settings "KASTELLAN_FOO=1"
  git -C "$MAIN" add -f .sandcastle/.kastellan.env
  git -C "$MAIN" commit -qm track
  FAKE_LOOP=none run entry
  assert_status 0
  case "$stderr$output" in *".sandcastle/.kastellan.env"*tracked*) ;; *) fail "no warning: $stderr";; esac
}

test_run_elsewhere_absent_settings_file_runs_in_place() {
  make_run_fixture
  FAKE_LOOP=none run entry
  assert_status 0
  assert_line "loop cwd=$(cd "$MAIN" && pwd -P)"
}

test_run_elsewhere_copies_the_env_file_byte_for_byte_at_every_run() {
  make_run_fixture
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  assert_status 0
  cmp "$MAIN/.sandcastle/.env" "$RUNDIR/.sandcastle/.env" || fail "env file differs"
  printf 'TOKEN=new\nBLANK=\n' > "$MAIN/.sandcastle/.env"
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  cmp "$MAIN/.sandcastle/.env" "$RUNDIR/.sandcastle/.env" || fail "edit did not reach the copy"
}

test_run_elsewhere_stops_before_anything_when_the_env_file_is_missing() {
  make_run_fixture
  rm "$MAIN/.sandcastle/.env"
  FAKE_LOOP=commit run entry --run-dir "$RUNDIR"
  [ "$status" -ne 0 ] || fail "should stop"
  case "$stderr" in *".sandcastle/.env"*) ;; *) fail "file not named: $stderr";; esac
  [ ! -e "$RUNDIR/.git" ] && [ ! -e "$RUNDIR/.kastellan-run.lock" ] || fail "run copy created"
  case "$output" in *"loop cwd"*) fail "loop called";; esac
}

dep_fixture() {
  echo '{"name":"fx","version":"1.0.0","lockfileVersion":3,"requires":true,"packages":{"":{"name":"fx","version":"1.0.0"}}}' > "$MAIN/package-lock.json"
  echo '{"name":"fx","version":"1.0.0"}' > "$MAIN/package.json"
  git -C "$MAIN" add -A
  git -C "$MAIN" commit -qm deps
}

test_run_elsewhere_installs_only_when_missing_or_the_lockfile_changed() {
  make_run_fixture
  dep_fixture
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  assert_status 0
  record="$(git -C "$RUNDIR" rev-parse --git-path kastellan-installed-lockfile)"
  [ -f "$RUNDIR/$record" ] || [ -f "$record" ] || fail "no install on a fresh copy"
  record="$(cd "$RUNDIR" && realpath "$record")"
  mkdir -p "$RUNDIR/node_modules"; touch "$RUNDIR/node_modules/sentinel"
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  [ -e "$RUNDIR/node_modules/sentinel" ] || fail "reinstalled with an unchanged lockfile"
  [ -z "$(git -C "$RUNDIR" status --porcelain)" ] || fail "record dirtied the tree"
  echo '{"name":"fx","version":"1.0.0","lockfileVersion":3,"requires":true,"packages":{"":{"name":"fx","version":"1.0.0","license":"MIT"}}}' > "$MAIN/package-lock.json"
  git -C "$MAIN" commit -qam relock
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  [ ! -e "$RUNDIR/node_modules/sentinel" ] || fail "no reinstall after the lockfile changed"
  rm -rf "$RUNDIR/node_modules"; touch -d 2000-01-01 "$record"
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  [ "$(date -r "$record" +%Y)" != 2000 ] || fail "no install when node_modules is gone"
}

test_run_elsewhere_failed_install_stops_the_run_naming_the_command() {
  make_run_fixture
  dep_fixture
  echo '{"name":"fx","version":"1.0.0","dependencies":{"nope":"1.0.0"}}' > "$MAIN/package.json"
  git -C "$MAIN" commit -qam broken
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  [ "$status" -ne 0 ] || fail "should stop"
  case "$stderr" in *"npm ci"*) ;; *) fail "command not named: $stderr";; esac
  case "$output" in *"loop cwd"*) fail "loop called";; esac
}

test_run_elsewhere_warns_about_uncommitted_changes_only_when_there_are_some() {
  make_run_fixture
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  case "$stderr$output" in *uncommitted*) fail "warned on a clean repo: $stderr";; esac
  echo dirty > "$MAIN/base.txt"; echo new > "$MAIN/fresh.txt"
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  assert_status 0
  case "$stderr$output" in *uncommitted*"last commit"*base.txt*fresh.txt*) ;; *) fail "warning missing: $stderr";; esac
}

test_run_elsewhere_failed_loop_still_pushes_lands_reports_and_rethrows() {
  make_run_fixture
  FAKE_LOOP=commit-throw run entry --run-dir "$RUNDIR"
  [ "$status" -ne 0 ] || fail "should fail"
  case "$stderr" in *"loop broke"*) ;; *) fail "error not rethrown: $stderr";; esac
  [ -f "$MAIN/loop-made.txt" ] || fail "commit not landed"
  assert_line "Outcome: failed"
  [ -f "$RUNDIR/.sandcastle/outcome-report.txt" ] || fail "no report file"
}

test_run_elsewhere_report_lists_commits_done_tickets_and_logs_for_a_complete_run() {
  make_run_fixture
  FAKE_LOOP=commit-done run entry --run-dir "$RUNDIR"
  assert_status 0
  assert_line "Outcome: complete"
  assert_line "Run directory: $RUNDIR"
  case "$output" in *"loop commit"*) ;; *) fail "commit missing: $output";; esac
  assert_line "  .scratch/e/issues/01-t.md"
  assert_line "Logs: $RUNDIR/.sandcastle/logs"
  assert_eq "$(cat "$RUNDIR/.sandcastle/outcome-report.txt")" "$(sed -n '/^Outcome:/,/^Logs:/p' <<<"$output")"
  [ -z "$(git -C "$RUNDIR" status --porcelain)" ] || fail "report dirtied the copy"
}

test_run_elsewhere_report_names_an_uncommitted_audit_log_whatever_the_outcome() {
  make_run_fixture
  printf '.sandcastle/.env\nnode_modules/\n' > "$MAIN/.gitignore"
  git -C "$MAIN" commit -qam track
  FAKE_LOOP=commit FAKE_AUDIT=1 run entry --run-dir "$RUNDIR"
  assert_status 0
  assert_line "Outcome: complete"
  case "$output" in *"Audit log not committed: $RUNDIR/.sandcastle/audit.jsonl"*) ;; *) fail "no audit line: $output";; esac
  grep -q "Audit log not committed: $RUNDIR/.sandcastle/audit.jsonl" "$RUNDIR/.sandcastle/outcome-report.txt" || fail "not in report file"
  rm -f "$RUNDIR/.sandcastle/audit.jsonl"
  FAKE_LOOP=commit-throw FAKE_AUDIT=1 run entry --run-dir "$RUNDIR"
  assert_line "Outcome: failed"
  grep -q "Audit log not committed" "$RUNDIR/.sandcastle/outcome-report.txt" || fail "not in failed report"
}

test_run_elsewhere_report_has_no_audit_line_without_audit_lines() {
  make_run_fixture
  printf '.sandcastle/.env\nnode_modules/\n' > "$MAIN/.gitignore"
  git -C "$MAIN" commit -qam track
  FAKE_LOOP=commit run entry --run-dir "$RUNDIR"
  case "$output" in *"Audit log"*) fail "unexpected audit line: $output";; esac
}

test_run_elsewhere_report_is_replaced_at_each_run() {
  make_run_fixture
  FAKE_LOOP=commit run entry --run-dir "$RUNDIR"
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  assert_status 0
  grep -q "Commits added (0)" "$RUNDIR/.sandcastle/outcome-report.txt" || fail "old report kept"
}

test_run_elsewhere_interrupt_pushes_reports_and_ends_the_process() {
  make_run_fixture
  (cd "$MAIN" && FAKE_LOOP=hang exec node --import "$REPO/node_modules/tsx/dist/loader.mjs" "$REPO/tests/run-elsewhere.mts" --run-dir "$RUNDIR" >"$TEST_TMP/o" 2>"$TEST_TMP/e") &
  pid=$!
  for _ in $(seq 100); do grep -q "loop ready" "$TEST_TMP/o" 2>/dev/null && break; sleep 0.2; done
  kill -INT "$pid"
  status=0; wait "$pid" || status=$?
  [ "$status" -ne 0 ] || fail "should end non-zero"
  grep -q "Outcome: interrupted" "$TEST_TMP/o" || fail "no report: $(cat "$TEST_TMP/o")"
  [ -f "$MAIN/loop-made.txt" ] || fail "commit not landed"
}

test_run_elsewhere_failed_push_names_the_step_and_fails() {
  make_run_fixture
  # a pre-receive hook in the main repo rejects the push
  printf '#!/bin/sh\nexit 1\n' > "$MAIN/.git/hooks/pre-receive"; chmod +x "$MAIN/.git/hooks/pre-receive"
  FAKE_LOOP=commit run entry --run-dir "$RUNDIR"
  assert_status 1
  case "$output" in *"Failed step: push failed"*) ;; *) fail "step not named: $output";; esac
}

test_run_elsewhere_incomplete_landing_names_the_step_and_fails() {
  make_run_fixture
  echo user > "$MAIN/user.txt"; git -C "$MAIN" add user.txt; git -C "$MAIN" commit -qm u
  # the loop's commit conflicts with a main-repo commit made while it runs
  FAKE_LOOP=commit FAKE_CONFLICT="$MAIN" run entry --run-dir "$RUNDIR"
  assert_status 1
  case "$output" in *"Failed step: landing did not complete"*) ;; *) fail "step not named: $output";; esac
}

cli() { (cd "$MAIN" && "$REPO/node_modules/.bin/tsx" "$REPO/kastellan/src/cli.ts" "$@"); }

test_run_elsewhere_incomplete_landing_names_the_land_command_and_leaves_merge_in_progress() {
  make_run_fixture
  FAKE_LOOP=commit FAKE_CONFLICT="$MAIN" run entry --run-dir "$RUNDIR"
  assert_status 1
  case "$stderr" in *"waiting on branch kastellan/run/main"*"kastellan run land"*) ;; *) fail "not told: $stderr";; esac
  [ -f "$MAIN/.git/MERGE_HEAD" ] || fail "merge not left in progress"
}

test_run_elsewhere_landing_refused_for_overlapping_uncommitted_changes_leaves_the_tree() {
  make_run_fixture
  # the loop adds loop-made.txt; the user has an untracked file of that name when it lands
  FAKE_LOOP=commit FAKE_UNTRACKED="$MAIN" run entry --run-dir "$RUNDIR"
  assert_status 1
  case "$stderr" in *"kastellan run land"*) ;; *) fail "land command not named: $stderr";; esac
  assert_eq "mine" "$(cat "$MAIN/loop-made.txt")"
  [ ! -f "$MAIN/.git/MERGE_HEAD" ] || fail "merge started"
}

test_run_elsewhere_main_repo_on_another_branch_is_not_touched() {
  make_run_fixture
  FAKE_LOOP=commit FAKE_SWITCH="$MAIN" run entry --run-dir "$RUNDIR"
  assert_status 1
  case "$stderr" in *"kastellan run land"*) ;; *) fail "land command not named: $stderr";; esac
  assert_eq other "$(git -C "$MAIN" symbolic-ref --short HEAD)"
  [ ! -f "$MAIN/loop-made.txt" ] || fail "main repo touched"
  git -C "$MAIN" rev-parse -q --verify kastellan/run/main >/dev/null || fail "result branch missing"
}

test_run_elsewhere_land_command_lands_a_waiting_result_and_keeps_the_branch() {
  make_run_fixture
  FAKE_LOOP=commit FAKE_SWITCH="$MAIN" run entry --run-dir "$RUNDIR"
  git -C "$MAIN" checkout -q main
  run cli run land
  assert_status 0
  [ -f "$MAIN/loop-made.txt" ] || fail "not landed"
  git -C "$MAIN" rev-parse -q --verify kastellan/run/main >/dev/null || fail "branch deleted"
  run cli run land
  assert_status 0
  case "$output" in *"No waiting result"*) ;; *) fail "should say nothing waits: $output";; esac
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  assert_status 0
}

test_run_elsewhere_land_command_prints_the_stored_report() {
  make_run_fixture
  FAKE_LOOP=commit FAKE_SWITCH="$MAIN" run entry --run-dir "$RUNDIR"
  git -C "$MAIN" checkout -q main
  KASTELLAN_RUN_DIR="$RUNDIR" run cli run land
  assert_line "Outcome: complete"
}

test_run_elsewhere_discard_deletes_the_waiting_result_and_is_a_no_op_otherwise() {
  make_run_fixture
  run cli run discard
  assert_status 0
  case "$output" in *"No waiting result"*) ;; *) fail "no-op text: $output";; esac
  FAKE_LOOP=commit FAKE_SWITCH="$MAIN" run entry --run-dir "$RUNDIR"
  git -C "$MAIN" checkout -q main
  run cli run discard
  assert_status 0
  ! git -C "$MAIN" rev-parse -q --verify kastellan/run/main >/dev/null || fail "branch kept"
  [ ! -f "$MAIN/loop-made.txt" ] || fail "landed"
}

test_run_elsewhere_start_is_refused_while_a_result_waits_and_leaves_the_copy_alone() {
  make_run_fixture
  FAKE_LOOP=commit FAKE_SWITCH="$MAIN" run entry --run-dir "$RUNDIR"
  git -C "$MAIN" checkout -q main
  touch "$RUNDIR/marker"
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  [ "$status" -ne 0 ] || fail "should refuse"
  case "$stderr" in *"kastellan run land"*"kastellan run discard"*) ;; *) fail "commands not named: $stderr";; esac
  case "$output" in *"loop cwd"*) fail "loop ran";; esac
}

test_run_elsewhere_contained_result_branch_does_not_trip_the_guard() {
  make_run_fixture
  FAKE_LOOP=commit run entry --run-dir "$RUNDIR"
  assert_status 0
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  assert_status 0
}

test_run_elsewhere_usage_lists_land_and_discard() {
  make_run_fixture
  run cli
  case "$stderr" in *"run land"*"run discard"*) ;; *) fail "usage: $stderr";; esac
}

test_run_elsewhere_lock_is_released_after_success_throw_and_refusal() {
  make_run_fixture
  FAKE_LOOP=commit run entry --run-dir "$RUNDIR"
  [ ! -e "$RUNDIR/.kastellan-run.lock" ] || fail "lock kept after success"
  FAKE_LOOP=commit-throw run entry --run-dir "$RUNDIR"
  [ "$status" -ne 0 ] || fail "loop error should fail"
  [ ! -e "$RUNDIR/.kastellan-run.lock" ] || fail "lock kept after throw"
}

test_run_elsewhere_lock_is_released_after_a_refusal() {
  make_run_fixture
  FAKE_LOOP=commit FAKE_SWITCH="$MAIN" run entry --run-dir "$RUNDIR"
  git -C "$MAIN" checkout -q main
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  [ "$status" -ne 0 ] || fail "should refuse"
  [ ! -e "$RUNDIR/.kastellan-run.lock" ] || fail "lock kept after refusal"
}

test_run_elsewhere_live_lock_refuses_before_touching_the_copy_and_names_the_holder() {
  make_run_fixture
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  sleep 30 & holder=$!
  echo "$holder" > "$RUNDIR/.kastellan-run.lock"
  touch "$RUNDIR/marker"; echo more >> "$MAIN/base.txt"; git -C "$MAIN" commit -qam second
  before="$(git -C "$RUNDIR" rev-parse HEAD)"
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  kill "$holder"
  [ "$status" -ne 0 ] || fail "should refuse"
  case "$stderr" in *"$holder"*) ;; *) fail "holder not named: $stderr";; esac
  assert_eq "$before" "$(git -C "$RUNDIR" rev-parse HEAD)"
  [ -f "$RUNDIR/.kastellan-run.lock" ] || fail "foreign lock removed"
}

test_run_elsewhere_dead_lock_is_taken_over() {
  make_run_fixture
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  sleep 0 & dead=$!; wait "$dead"
  echo "$dead" > "$RUNDIR/.kastellan-run.lock"
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  assert_status 0
  [ ! -e "$RUNDIR/.kastellan-run.lock" ] || fail "lock kept"
}

test_run_elsewhere_land_and_discard_refuse_while_a_run_holds_the_lock() {
  make_run_fixture
  FAKE_LOOP=commit FAKE_SWITCH="$MAIN" run entry --run-dir "$RUNDIR"
  git -C "$MAIN" checkout -q main
  sleep 30 & holder=$!
  echo "$holder" > "$RUNDIR/.kastellan-run.lock"
  KASTELLAN_RUN_DIR="$RUNDIR" run cli run land
  [ "$status" -ne 0 ] || fail "land should refuse"
  KASTELLAN_RUN_DIR="$RUNDIR" run cli run discard
  [ "$status" -ne 0 ] || fail "discard should refuse"
  kill "$holder"
  git -C "$MAIN" rev-parse -q --verify kastellan/run/main >/dev/null || fail "branch gone"
}

test_run_elsewhere_stranded_commits_are_rescued_and_the_run_stops_at_the_guard() {
  make_run_fixture
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  git -C "$RUNDIR" -c user.name=t -c user.email=t@t commit -q --allow-empty -m stranded
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  [ "$status" -ne 0 ] || fail "should refuse"
  case "$output" in *"Rescued"*) ;; *) fail "no rescue line: $output";; esac
  case "$stderr" in *"kastellan run land"*) ;; *) fail "guard text missing: $stderr";; esac
  assert_eq stranded "$(git -C "$MAIN" log -1 --format=%s kastellan/run/main)"
  case "$output" in *"loop cwd"*) fail "loop ran";; esac
}

test_run_elsewhere_leftover_audit_log_is_committed_rescued_and_lands_with_other_dirt_discarded() {
  make_run_fixture
  hide_git_identity
  printf '.sandcastle/.env\nnode_modules/\n' > "$MAIN/.gitignore"
  git -C "$MAIN" commit -qam track
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  assert_status 0
  echo line1 > "$RUNDIR/.sandcastle/audit.jsonl"
  git -C "$RUNDIR" add .sandcastle/audit.jsonl
  echo line2 >> "$RUNDIR/.sandcastle/audit.jsonl"
  echo junk >> "$RUNDIR/base.txt"
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  [ "$status" -ne 0 ] || fail "should refuse"
  case "$output" in *"Rescued"*) ;; *) fail "no rescue line: $output";; esac
  assert_eq "sandcastle-audit: commit leftover log from earlier session" "$(git -C "$MAIN" log -1 --format=%s kastellan/run/main)"
  assert_eq ".sandcastle/audit.jsonl" "$(git -C "$MAIN" show --format= --name-only kastellan/run/main)"
  assert_eq base "$(git -C "$RUNDIR" show HEAD~1:base.txt)"
  KASTELLAN_RUN_DIR="$RUNDIR" run cli run land
  assert_status 0
  assert_eq 2 "$(git -C "$MAIN" show main:.sandcastle/audit.jsonl | wc -l)"
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  assert_status 0
  assert_eq base "$(cat "$RUNDIR/base.txt")"
}

test_run_elsewhere_leftover_audit_log_that_cannot_be_committed_refuses_before_the_refresh() {
  make_run_fixture
  printf '.sandcastle/.env\n' > "$MAIN/.gitignore"
  git -C "$MAIN" commit -qam track
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  echo line1 > "$RUNDIR/.sandcastle/audit.jsonl"
  mkdir -p "$RUNDIR/.git/hooks"
  printf '#!/bin/sh\nexit 1\n' > "$RUNDIR/.git/hooks/pre-commit"
  chmod +x "$RUNDIR/.git/hooks/pre-commit"
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  [ "$status" -ne 0 ] || fail "should refuse"
  case "$stderr" in *"$RUNDIR"*audit.jsonl*) ;; *) fail "message lacks run copy or audit log: $stderr";; esac
  assert_eq line1 "$(cat "$RUNDIR/.sandcastle/audit.jsonl")"
}

test_run_elsewhere_clean_copy_refresh_prints_no_rescue() {
  make_run_fixture
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  assert_status 0
  case "$output" in *"Rescued"*) fail "unexpected rescue: $output";; esac
}

test_run_elsewhere_dir_prints_the_resolved_directory_or_fails_with_nothing() {
  make_run_fixture
  run cli run dir
  [ "$status" -ne 0 ] && [ -z "$output" ] || fail "none set: status $status, output '$output'"
  settings "KASTELLAN_RUN_DIR=$TEST_TMP/from-file"
  run cli run dir
  assert_status 0
  assert_eq "$TEST_TMP/from-file" "$output"
  KASTELLAN_RUN_DIR="$TEST_TMP/from-env" run cli run dir
  assert_eq "$TEST_TMP/from-env" "$output"
  run cli run dir --run-dir "$RUNDIR"
  assert_eq "$RUNDIR" "$output"
}

test_run_elsewhere_exec_runs_the_command_in_the_copy_with_its_status_and_arguments() {
  make_run_fixture
  KASTELLAN_RUN_DIR="$RUNDIR" run cli run exec -- sh -c 'echo "cwd=$(pwd -P) env=${KASTELLAN_RUN_DIR:-unset} args=$1|$2"; exit 7' x 'a b' '*'
  assert_status 7
  first="$(head -n1 <<<"$output")"
  case "$first" in *"runs elsewhere"*"$RUNDIR"*main*) ;; *) fail "first line wrong: $first";; esac
  assert_line "cwd=$(cd "$RUNDIR" && pwd -P) env=unset args=a b|*"
  assert_eq "$(git -C "$MAIN" rev-parse main)" "$(git -C "$RUNDIR" rev-parse HEAD)"
  [ -f "$RUNDIR/.sandcastle/.env" ] || fail "env file not copied"
  [ ! -e "$RUNDIR/.kastellan-run.lock" ] || fail "lock kept"
  [ ! -e "$RUNDIR/.sandcastle/outcome-report.txt" ] || fail "outcome report written"
  [ -z "$(git -C "$MAIN" branch --list 'kastellan/*')" ] && assert_eq 1 "$(git -C "$MAIN" rev-list --count main)"
}

test_run_elsewhere_exec_without_a_run_directory_is_refused_and_not_run_in_place() {
  make_run_fixture
  run cli run exec -- touch ran-in-place
  assert_status 125
  case "$stderr" in *"no run directory"*) ;; *) fail "reason missing: $stderr";; esac
  [ ! -e "$MAIN/ran-in-place" ] || fail "ran in place"
}

test_run_elsewhere_exec_reserved_status_for_refusals() {
  make_run_fixture
  git -C "$MAIN" checkout -q --detach
  run cli run exec --run-dir "$RUNDIR" -- true
  assert_status 125
  case "$stderr" in *"detached HEAD"*) ;; *) fail "reason missing: $stderr";; esac
  git -C "$MAIN" checkout -q main
  run cli run exec --run-dir inside -- true
  assert_status 125
  case "$stderr" in *"inside the main repo"*) ;; *) fail "reason missing: $stderr";; esac
  mkdir -p "$TEST_TMP/foreign"; echo x > "$TEST_TMP/foreign/stuff"
  run cli run exec --run-dir "$TEST_TMP/foreign" -- true
  assert_status 125
  case "$stderr" in *"not a clone"*) ;; *) fail "reason missing: $stderr";; esac
}

test_run_elsewhere_exec_lock_is_held_during_and_taken_over_when_dead() {
  make_run_fixture
  KASTELLAN_RUN_DIR="$RUNDIR" run cli run exec -- sh -c 'cat .kastellan-run.lock'
  assert_status 0
  [ ! -e "$RUNDIR/.kastellan-run.lock" ] || fail "lock kept"
  sleep 30 & holder=$!
  echo "$holder" > "$RUNDIR/.kastellan-run.lock"
  KASTELLAN_RUN_DIR="$RUNDIR" run cli run exec -- true
  assert_status 125
  case "$stderr" in *"holds the lock"*) ;; *) fail "reason missing: $stderr";; esac
  kill "$holder"
  sleep 0.1 & dead=$!; wait "$dead"
  echo "$dead" > "$RUNDIR/.kastellan-run.lock"
  KASTELLAN_RUN_DIR="$RUNDIR" run cli run exec -- true
  assert_status 0
}

test_run_elsewhere_loop_start_land_and_discard_refuse_while_exec_holds_the_lock() {
  make_run_fixture
  # "$TEST_TMP" rides along as an unused argument: it marks this test's launcher for the pkill below.
  (KASTELLAN_RUN_DIR="$RUNDIR" cli run exec -- sh -c 'exec sleep 20' "$TEST_TMP" >/dev/null 2>&1) & bg=$!
  for _ in $(seq 100); do grep -q . "$RUNDIR/.kastellan-run.lock" 2>/dev/null && break; sleep 0.2; done
  FAKE_LOOP=none run entry --run-dir "$RUNDIR"
  [ "$status" -ne 0 ] || fail "loop start should refuse"
  KASTELLAN_RUN_DIR="$RUNDIR" run cli run land
  [ "$status" -ne 0 ] || fail "land should refuse"
  KASTELLAN_RUN_DIR="$RUNDIR" run cli run discard
  [ "$status" -ne 0 ] || fail "discard should refuse"
  # Only this test's launcher: a bare 'cli.ts run exec' also matches the run exec the suite itself may be running under.
  pkill -INT -f "cli.ts run exec .*$TEST_TMP" || true
  wait "$bg" 2>/dev/null || true
}

test_run_elsewhere_exec_rescues_stranded_commits_then_runs_and_ignores_a_waiting_result() {
  make_run_fixture
  KASTELLAN_RUN_DIR="$RUNDIR" run cli run exec -- true
  git -C "$RUNDIR" -c user.name=t -c user.email=t@t commit -q --allow-empty -m stranded
  KASTELLAN_RUN_DIR="$RUNDIR" run cli run exec -- echo ran-after-rescue
  assert_status 0
  case "$output" in *"Rescued"*) ;; *) fail "no rescue line: $output";; esac
  assert_line "ran-after-rescue"
  assert_eq stranded "$(git -C "$MAIN" log -1 --format=%s kastellan/run/main)"
  KASTELLAN_RUN_DIR="$RUNDIR" run cli run exec -- echo again
  assert_status 0
  assert_line "again"
}

test_run_elsewhere_exec_keeps_untracked_files_lists_uncommitted_changes_and_needs_no_env_file() {
  make_run_fixture
  KASTELLAN_RUN_DIR="$RUNDIR" run cli run exec -- true
  echo keep > "$RUNDIR/untracked.log"
  rm "$MAIN/.sandcastle/.env"
  echo dirty >> "$MAIN/base.txt"
  KASTELLAN_RUN_DIR="$RUNDIR" run cli run exec -- true
  assert_status 0
  [ -f "$RUNDIR/untracked.log" ] || fail "untracked file lost"
  case "$stderr" in *"uncommitted changes"*base.txt*) ;; *) fail "changes not listed: $stderr";; esac
}

test_run_elsewhere_exec_passes_an_interrupt_to_the_command_and_releases_the_lock() {
  make_run_fixture
  (KASTELLAN_RUN_DIR="$RUNDIR" cli run exec -- sh -c 'trap "echo got-int; exit 3" INT; echo ready; while :; do sleep 0.1; done' "$TEST_TMP" >"$TEST_TMP/int.out" 2>&1; echo "$?" > "$TEST_TMP/int.status") & bg=$!
  for _ in $(seq 100); do grep -q ready "$TEST_TMP/int.out" 2>/dev/null && break; sleep 0.2; done
  # Only this test's launcher ("$TEST_TMP" is its marker argument), never the run exec the suite may be running under.
  pkill -INT -f "cli.ts run exec .*$TEST_TMP" || true
  wait "$bg" || true
  grep -q got-int "$TEST_TMP/int.out" || fail "command did not get the interrupt: $(cat "$TEST_TMP/int.out")"
  assert_eq 3 "$(cat "$TEST_TMP/int.status")"
  [ ! -e "$RUNDIR/.kastellan-run.lock" ] || fail "lock kept"
}
