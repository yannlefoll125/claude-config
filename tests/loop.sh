# The loop in the package: driven through its start function, with stub handlers and the scripted fake.

lp() { run bash -c '"$@" 2>&1' _ "$REPO/node_modules/.bin/tsx" "$REPO/tests/loop.mts" "$@"; LP="$(printf '%s\n' "$output" | tail -n1)"; }
lp_js() { printf '%s' "$LP" | node -e "const t=JSON.parse(require('fs').readFileSync(0));console.log($1)"; }
lp_ok() { mkdir "$TEST_TMP/repo"; lp "$1" "$TEST_TMP/repo"; assert_status 0; }

test_loop_refuses_dirty_tree_before_any_agent() {
  mkdir "$TEST_TMP/repo"; lp dirty "$TEST_TMP/repo"
  assert_status 1
  case "$output" in *"stray.txt"*) ;; *) fail "dirt not named: $output" ;; esac
  assert_eq "[]" "$(lp_js 'JSON.stringify(t.names)')"
}

test_loop_commits_leftover_audit_log_instead_of_refusing() {
  lp_ok leftover-log
  case "$(lp_js 't.log.join("|")')" in *"commit leftover log from earlier session"*) ;; *) fail "not committed: $LP" ;; esac
}

test_loop_refuses_malformed_handler_naming_it() {
  mkdir "$TEST_TMP/repo"; lp bad-handler "$TEST_TMP/repo"
  assert_status 1
  case "$output" in *'"broken"'*) ;; *) fail "handler not named: $output" ;; esac
  assert_eq "[]" "$(lp_js 'JSON.stringify(t.names)')"
}

test_loop_empty_work_list_ends_cleanly_without_planner() {
  lp_ok empty
  assert_eq "[]" "$(lp_js 'JSON.stringify(t.names)')"
}

test_loop_planner_gets_work_list_context_and_pipelines() {
  lp_ok planner-args
  assert_eq "planner|1" "$(lp_js '[t.planner.name,t.planner.maxIterations].join("|")')"
  case "$(lp_js 't.planner.promptFile')" in /*/kastellan/src/prompts/plan-prompt.md) ;; *) fail "promptFile: $LP" ;; esac
  assert_eq "alpha, beta" "$(lp_js 't.planner.promptArgs.PIPELINES')"
  assert_eq "true|true|false|false" "$(lp_js '(a=>[a.WORK_LIST.startsWith(".scratch/e/issues/01-a.md\n\n# A one"),a.WORK_LIST.includes("02-b.md"),a.WORK_LIST.includes("03-ctx"),a.WORK_LIST.includes("04-blocked")])(t.planner.promptArgs).join("|")')"
  assert_eq "false|true|true|false" "$(lp_js '(a=>[a.CONTEXT.includes("01-a.md"),a.CONTEXT.includes("03-ctx.md"),a.CONTEXT.includes("04-blocked.md"),a.CONTEXT.includes("02-b.md")])(t.planner.promptArgs).join("|")')"
}

test_loop_plan_naming_id_outside_work_list_stops_the_run() {
  mkdir "$TEST_TMP/repo"; lp guard "$TEST_TMP/repo"
  assert_status 1
  case "$output" in *".scratch/e/issues/03-ctx.md"*) ;; *) fail "id not named: $output" ;; esac
  assert_eq "planner" "$(lp_js 't.names.join("|")')"
  assert_eq "{}" "$(lp_js 'JSON.stringify(t.seen)')"
}

test_loop_dispatches_by_type_with_title_and_branch() {
  lp_ok dispatch
  assert_eq '[[{"id":".scratch/e/issues/01-a.md","type":"alpha","title":"Plan A","branch":"sandcastle/e-01"}]]' "$(lp_js 'JSON.stringify(t.seen.alpha)')"
  assert_eq '[[{"id":".scratch/e/issues/02-b.md","type":"beta","title":"Plan B","branch":"sandcastle/e-02"}]]' "$(lp_js 'JSON.stringify(t.seen.beta)')"
}

test_loop_one_handler_failing_does_not_stop_the_other() {
  lp_ok one-fails
  case "$output" in *"beta failed: Error: beta exploded"*) ;; *) fail "failure not reported: $output" ;; esac
  assert_eq "planner|impl-alpha|merger|reconciler|planner" "$(lp_js 't.names.join("|")')"
}

test_loop_merger_gets_every_completed_branch_and_its_tickets() {
  lp_ok dispatch
  assert_eq "merger|1" "$(lp_js '[t.merger.name,t.merger.maxIterations].join("|")')"
  assert_eq "- sandcastle/e-01
- sandcastle/e-02" "$(lp_js 't.merger.promptArgs.BRANCHES')"
  assert_eq "- .scratch/e/issues/01-a.md: Plan A
- .scratch/e/issues/02-b.md: Plan B" "$(lp_js 't.merger.promptArgs.ISSUES')"
  case "$(lp_js 't.merger.promptFile')" in */kastellan/src/prompts/merge-prompt.md) ;; *) fail "promptFile: $LP" ;; esac
}

test_loop_no_branch_ahead_skips_the_merge() {
  lp_ok no-merge
  assert_eq "planner|impl-alpha|planner" "$(lp_js 't.names.join("|")')"
}

test_loop_reconciler_gate_gets_flags_of_handlers() {
  lp_ok dispatch
  assert_eq "reconciler|1" "$(lp_js '[t.reconciler.name,t.reconciler.maxIterations].join("|")')"
  case "$(lp_js 't.reconciler.promptArgs.FAILED_PASSES')" in *"01-a.md (sandcastle/e-01): incomplete"*"02-b.md (sandcastle/e-02): incomplete"*) ;; *) fail "flags: $LP" ;; esac
}

test_loop_stops_at_the_cycle_cap() {
  lp_ok cap
  assert_eq "planner|impl-alpha|planner|impl-alpha" "$(lp_js 't.names.join("|")')"
}

lp_refused() { # mode, expected text, [extra args]
  mkdir "$TEST_TMP/repo"; lp "$1" "$TEST_TMP/repo" "${@:3}"
  assert_status 1
  case "$output" in *"$2"*) ;; *) fail "refusal lacks '$2': $output" ;; esac
  assert_eq "[]" "$(lp_js 'JSON.stringify(t.names)')"
}

test_loop_refuses_missing_table() { lp_refused table-missing "pipelines.yaml is missing"; }
test_loop_refuses_unparseable_table() { lp_refused table-unparseable "cannot parse"; }
test_loop_refuses_table_without_pipelines_key() { lp_refused table-no-envelope "no \`pipelines\` object"; }
test_loop_refuses_pipeline_that_is_not_an_object() { lp_refused table-bad-shape 'pipeline "alpha" must be an object'; }
test_loop_refuses_table_key_without_handler() { lp_refused table-no-handler 'pipeline "gamma", which has no registered handler'; }
test_loop_refuses_handler_without_table_key() { lp_refused table-no-key 'handler "beta" has no entry'; }
test_loop_refuses_settings_failing_schema_naming_pipeline_and_item() {
  lp_refused table-bad-settings 'pipeline "alpha"'
  case "$output" in *'item "implement"'*) ;; *) fail "item not named: $output" ;; esac
}

test_loop_anchored_values_reach_handlers_resolved() {
  lp_ok table-anchors
  assert_eq '[{"implement":{"model":"opus"}}]' "$(lp_js 'JSON.stringify(t.seen["alpha:settings"])')"
  assert_eq '[{"review":{"model":"opus","extra":1}}]' "$(lp_js 'JSON.stringify(t.seen["beta:settings"])')"
}

test_loop_without_flag_every_pipeline_is_selected() {
  lp_ok dispatch
  assert_eq "alpha, beta" "$(lp_js 't.planner.promptArgs.PIPELINES')"
}

test_loop_flag_narrows_the_run_and_leaves_other_tickets_alone() {
  mkdir "$TEST_TMP/repo"; lp select "$TEST_TMP/repo" --pipelines alpha
  assert_status 0
  assert_eq "alpha" "$(lp_js 't.planner.promptArgs.PIPELINES')"
  assert_eq "true" "$(lp_js 't.planner.promptArgs.WORK_LIST.includes("01-a.md") && !t.planner.promptArgs.WORK_LIST.includes("02-b.md")')"
  assert_eq "undefined" "$(lp_js 'typeof t.seen.beta')"
  assert_eq "false" "$(grep -q 'Status: done' "$TEST_TMP/repo/.scratch/e/issues/02-b.md" && echo true || echo false)"
}

test_loop_flag_accepts_comma_separated_names() {
  mkdir "$TEST_TMP/repo"; lp dispatch "$TEST_TMP/repo" --pipelines=alpha,beta
  assert_status 0
  assert_eq "alpha, beta" "$(lp_js 't.planner.promptArgs.PIPELINES')"
}

test_loop_unknown_pipeline_in_flag_names_it_and_lists_valid_names() {
  lp_refused select 'unknown pipeline "nope"' --pipelines alpha,nope
  case "$output" in *"valid names: alpha, beta"*) ;; *) fail "valid names not listed: $output" ;; esac
}

test_loop_package_typechecks_strict_with_its_driver() {
  printf '{"extends":"../kastellan/tsconfig.json","compilerOptions":{"types":["node"],"typeRoots":["../node_modules/@types"]},"include":["loop.mts","kastellan/fake-sandcastle.mts","../kastellan/src/loop.mts"]}' > "$REPO/tests/_loop_tsconfig.json"
  run "$REPO/node_modules/.bin/tsc" --strict --noEmit -p "$REPO/tests/_loop_tsconfig.json"
  rm -f "$REPO/tests/_loop_tsconfig.json"
  assert_status 0
}

test_loop_shipped_prompts_say_what_the_spec_requires() {
  P="$REPO/kastellan/src/prompts"
  grep -q '{{WORK_LIST}}' "$P/plan-prompt.md" || fail "plan prompt lacks work list"
  grep -q '{{CONTEXT}}' "$P/plan-prompt.md" || fail "plan prompt lacks context"
  grep -q 'sandcastle/' "$P/plan-prompt.md" || fail "plan prompt lacks branch rule"
  if grep -q -e '!`' -e 'ready-for-agent' -e 'Type:' "$P/plan-prompt.md"; then fail "plan prompt has shell listing or status/type rules"; fi
  grep -q 'Status:` line to `done`' "$P/merge-prompt.md" || fail "merge prompt closes by Status: done"
  grep -q 'Labels' "$P/merge-prompt.md" || fail "merge prompt must leave labels alone"
  grep -q 'ready-for-agent' "$P/reconcile-prompt.md" || fail "reconcile prompt status"
  if grep -q 'ready-for-human' "$P/reconcile-prompt.md"; then fail "reconcile prompt still files ready-for-human"; fi
}

test_loop_leg_prompts_default_when_table_is_silent() {
  lp_ok legs-default
  assert_eq "implement,review" "$(lp_js 'Object.keys(t.seen["alpha:prompts"][0]).join()')"
  assert_eq "defaults/implement.md" "$(lp_js 't.seen["alpha:prompts"][0].implement.split("/").slice(-2).join("/")')"
}

test_loop_leg_prompt_override_replaces_one_leg_only() {
  lp_ok legs-override
  assert_eq "custom/impl.md" "$(lp_js 't.seen["alpha:prompts"][0].implement.split("/").slice(-2).join("/")')"
  assert_eq "defaults/review.md" "$(lp_js 't.seen["alpha:prompts"][0].review.split("/").slice(-2).join("/")')"
  # the loop's own item is not shown to the strict schema, nor to the handler
  assert_eq '[{"implement":{"model":"x"}}]' "$(lp_js 'JSON.stringify(t.seen["alpha:settings"])')"
}

test_loop_refuses_missing_override_prompt_naming_pipeline_leg_and_path() {
  lp_refused legs-missing-override 'pipeline "alpha", leg "implement": prompt file custom/nope.md does not exist'
}

test_loop_refuses_missing_default_prompt() {
  lp_refused legs-missing-default 'pipeline "alpha", leg "review": default prompt file'
}

test_loop_handler_without_legs_gets_empty_prompts() {
  lp_ok dispatch
  assert_eq '[{}]' "$(lp_js 'JSON.stringify(t.seen["alpha:prompts"])')"
}
