# The doc-maintenance module: outcome model, retry wrapper, scope warning.

dm() { run "$REPO/node_modules/.bin/tsx" "$REPO/tests/doc-maintenance.mts" "$@"; assert_status 0; DM="$(printf '%s\n' "$output" | tail -n1)"; }
dm_js() { printf '%s' "$DM" | node -e "const t=JSON.parse(require('fs').readFileSync(0));console.log($1)"; }

test_doc_outcome_classification_from_git_facts() {
  mkdir "$TEST_TMP/repo"
  dm classify "$TEST_TMP/repo"
  assert_eq "no-doc-impact|docs-updated|escalated|escalated|incomplete|docs-updated" \
    "$(dm_js '["none","updated","escalated","both","incomplete","outside"].map(k=>t[k].outcome).join("|")')"
  assert_eq "false|true|false|true|true|true" \
    "$(dm_js '["none","updated","escalated","both","incomplete","outside"].map(k=>t[k].docsUpdated).join("|")')"
}

test_doc_scope_overlay_never_changes_outcome() {
  mkdir "$TEST_TMP/repo"
  dm classify "$TEST_TMP/repo"
  assert_eq "1|0|0" "$(dm_js 't.outside.warnings.length+"|"+t.updated.warnings.length+"|"+t.escalated.warnings.length')"
  assert_eq "docs-updated" "$(dm_js 't.outside.outcome')"
}

test_doc_retry_only_retries_throws_up_to_count() {
  mkdir "$TEST_TMP/repo"
  dm retry "$TEST_TMP/repo"
  assert_eq "ok:2,errored:2,ok:3,errored:1" \
    "$(dm_js '[t.oneThrow,t.twoThrows,t.custom,t.none].map(x=>x.state+":"+x.attempts).join(",")')"
  assert_eq "1|ok" "$(dm_js 't.successCalls+"|"+t.successState')"
}

test_doc_scope_check_flags_only_out_of_scope_paths() {
  dm scope "$TEST_TMP/repo"
  assert_eq "2" "$(dm_js 't.length')"
  case "$DM" in *src/a.ts*README.md*) ;; *) fail "wrong warnings: $DM" ;; esac
}

test_doc_leg_retry_then_success_folds_commits() {
  mkdir "$TEST_TMP/repo"; dm leg "$TEST_TMP/repo"
  assert_eq "docs-updated|2|1|none" "$(dm_js '(x=>[x.outcome,x.runs,x.commits.length,x.flag?"flag":"none"].join("|"))(t.retrySucceeds)')"
}

test_doc_leg_exhausted_retries_resolves_with_errored_flag() {
  mkdir "$TEST_TMP/repo"; dm leg "$TEST_TMP/repo"
  assert_eq "errored|2|0|errored|T|b" "$(dm_js '(x=>[x.outcome,x.runs,x.commits.length,x.flag.outcome,x.flag.ticket,x.flag.branch].join("|"))(t.exhausts)')"
}

test_doc_leg_no_commit_run_is_success() {
  mkdir "$TEST_TMP/repo"; dm leg "$TEST_TMP/repo"
  assert_eq "no-doc-impact|none|0" "$(dm_js '(x=>[x.outcome,x.flag?"flag":"none",x.failed].join("|"))(t.noCommit)')"
}

test_doc_leg_incomplete_marks_failed_and_flags() {
  mkdir "$TEST_TMP/repo"; dm leg "$TEST_TMP/repo"
  assert_eq "incomplete|incomplete|1" "$(dm_js '(x=>[x.outcome,x.flag.outcome,x.failed].join("|"))(t.incomplete)')"
}

test_doc_leg_out_of_scope_commit_warns_but_succeeds() {
  mkdir "$TEST_TMP/repo"; dm leg "$TEST_TMP/repo"
  assert_eq "docs-updated|1|none" "$(dm_js '(x=>[x.outcome,x.warnings,x.flag?"flag":"none"].join("|"))(t.outside)')"
}

test_doc_maintenance_typechecks_strict() {
  printf '{"extends":"../kastellan/tsconfig.json","compilerOptions":{"types":["node"],"typeRoots":["../node_modules/@types"]},"include":["doc-maintenance.mts","kastellan/fake-sandcastle.mts","../.sandcastle/doc-maintenance.mts"]}' > "$REPO/tests/_dm_tsconfig.json"
  run "$REPO/node_modules/.bin/tsc" --strict --noEmit -p "$REPO/tests/_dm_tsconfig.json"
  rm -f "$REPO/tests/_dm_tsconfig.json"
  assert_status 0
}
