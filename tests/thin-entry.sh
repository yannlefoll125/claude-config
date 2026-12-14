# The thin-entry fixtures: this repo's pipeline table starts the loop with the shipped handlers.

test_thin_entry_table_fixture_starts_loop_cleanly_on_an_empty_work_list_with_no_planner_run() {
  mkdir "$TEST_TMP/repo"
  run bash -c '"$@" 2>&1' _ "$REPO/node_modules/.bin/tsx" "$REPO/tests/thin-entry.mts" "$TEST_TMP/repo" "$REPO/tests/kastellan/sandcastle-pipelines.yaml"
  assert_status 0
  assert_eq "ran:0" "$(printf '%s\n' "$output" | tail -n1)"
}

test_thin_entry_fixture_has_no_logic() {
  run grep -Eq 'process\.argv|\bif\b|\bfor\b|\bwhile\b|parseArgs' "$REPO/tests/kastellan/thin-entry.mts"
  assert_status 1
}

test_thin_entry_table_fixture_defines_each_model_once_by_anchor() {
  run grep -c 'claude-' "$REPO/tests/kastellan/sandcastle-pipelines.yaml"
  assert_eq "2" "$output"
}
