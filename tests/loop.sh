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
  grep -q 'ready-for-agent' "$P/task-document-prompt.md" || fail "document prompt status"
  if grep -rq 'ready-for-human' "$P"; then fail "a shipped prompt still files ready-for-human"; fi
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

# The `task` handler, worked through the loop with untyped tickets.
tk() { lp_ok "task-$1"; }
tk_names() { lp_js 't.names.join("|")'; }

test_task_plain_path_implements_reviews_documents_and_merges() {
  tk plain
  assert_eq "planner|implementer|reviewer|documenter|merger|reconciler|planner" "$(tk_names)"
  assert_eq "implementer:implementer:.scratch/e/issues/01-a.md|reviewer:reviewer:.scratch/e/issues/01-a.md|documenter:documenter:.scratch/e/issues/01-a.md" \
    "$(lp_js 't.audit.slice(1,4).map(r=>[r.agent,r.role,r.ticket].join(":")).join("|")')"
  assert_eq "close:sandcastle/e-01" "$(lp_js 't.closes.join("|")')"
  assert_eq "- sandcastle/e-01" "$(lp_js 't.merger.promptArgs.BRANCHES')"
  assert_eq "- .scratch/e/issues/01-a.md: Plan A" "$(lp_js 't.merger.promptArgs.ISSUES')"
}

test_task_takes_models_budget_and_prompts_from_the_table() {
  tk plain
  assert_eq "m-fast|7|m-rev|1|m-doc|1" "$(lp_js '(a=>[a[1].model,t.calls[1].maxIterations,a[2].model,t.calls[2].maxIterations,a[3].model,t.calls[3].maxIterations])(t.audit).join("|")')"
  assert_eq "task-implement-prompt.md|task-review-prompt.md|task-document-prompt.md" "$(lp_js 't.calls.slice(1,4).map(c=>c.promptFile.split("/").pop()).join("|")')"
}

test_task_escalates_after_a_run_that_commits_nothing() {
  tk no-commit
  assert_eq "planner|implementer|implementer-escalated|reviewer|documenter|merger|planner" "$(tk_names)"
  assert_eq "m-esc|7" "$(lp_js '[t.audit[2].model,t.calls[2].maxIterations].join("|")')"
  assert_eq "true" "$(lp_js 't.calls[1].promptFile===t.calls[2].promptFile')"
  assert_eq "true" "$(lp_js 't.audit[2].escalatesFrom===t.audit[1].recordId&&t.audit[1].outcome==="failed"')"
}

test_task_escalates_after_a_throw() {
  tk throws
  assert_eq "planner|implementer|implementer-escalated|reviewer|documenter|merger|planner" "$(tk_names)"
}

test_task_no_escalation_when_branch_is_already_ahead_and_review_runs() {
  tk ahead
  assert_eq "planner|implementer|reviewer|documenter|merger|planner" "$(tk_names)"
}

test_task_nothing_produced_means_no_review_no_documenter_no_merge() {
  tk nothing
  assert_eq "planner|implementer|implementer-escalated|planner" "$(tk_names)"
  assert_eq "close:sandcastle/e-01" "$(lp_js 't.closes.join("|")')"
}

test_task_doc_failure_raises_a_flag_and_never_blocks_the_branch() {
  tk doc-fails
  assert_eq "planner|implementer|reviewer|documenter|documenter|merger|reconciler|planner" "$(tk_names)"
  case "$(lp_js 't.reconciler.promptArgs.FAILED_PASSES')" in *"01-a.md (sandcastle/e-01): errored"*) ;; *) fail "flag: $LP" ;; esac
}

test_task_runs_two_tickets_on_two_branches() {
  tk two
  assert_eq "sandcastle/e-01|sandcastle/e-02" "$(lp_js 't.branches.filter((b,i,a)=>a.indexOf(b)===i).sort().join("|")')"
  assert_eq "- sandcastle/e-01
- sandcastle/e-02" "$(lp_js 't.merger.promptArgs.BRANCHES')"
  assert_eq "2" "$(lp_js 't.closes.length')"
}

# --- the parallel cap (maxParallelSandboxes) ---

cap_lp() { local cap="$1"; shift; mkdir "$TEST_TMP/repo"; TEST_CAP="$cap" lp "$@" "$TEST_TMP/repo"; }

test_loop_cap_absent_opens_all_tickets_at_once_and_prints_no_cap_line() {
  mkdir "$TEST_TMP/repo"; lp task-two-held "$TEST_TMP/repo"; assert_status 0
  assert_eq 2 "$(lp_js 't.peak')"
  case "$output" in *"apped at"*|*"sandbox slot"*) fail "cap line without a cap: $output" ;; esac
}

test_loop_cap_of_one_runs_tickets_one_after_another_and_merges_once() {
  cap_lp 1 task-two-held; assert_status 0
  assert_eq 1 "$(lp_js 't.peak')"
  assert_eq "2" "$(lp_js 't.calls.filter(c=>c.name==="implementer").length')"
  assert_eq 1 "$(lp_js 't.names.filter(n=>n==="merger").length')"
  assert_eq "sandcastle/e-01|sandcastle/e-02" "$(lp_js 't.events.filter(e=>e.startsWith("open:")).map(e=>e.slice(5)).join("|")')"
  assert_eq "open:sandcastle/e-01|close:sandcastle/e-01|open:sandcastle/e-02|close:sandcastle/e-02" "$(lp_js 't.events.filter(e=>/^(open|close):/.test(e)).join("|")')"
}

test_loop_cap_prints_start_wait_and_got_slot_lines() {
  cap_lp 1 task-two-held; assert_status 0
  case "$output" in *"capped at 1 (from the thin entry's maxParallelSandboxes option)"*) ;; *) fail "start line: $output" ;; esac
  case "$output" in *"sandcastle/e-02 waits for a sandbox slot (1 open, cap 1)"*) ;; *) fail "wait line: $output" ;; esac
  case "$output" in *"sandcastle/e-02 got its sandbox slot"*) ;; *) fail "got line: $output" ;; esac
  case "$output" in *"sandcastle/e-01 waits"*|*"sandcastle/e-01 got"*) fail "first ticket printed: $output" ;; esac
}

test_loop_cap_is_shared_by_two_handlers() {
  cap_lp 1 cap-two; assert_status 0
  assert_eq 1 "$(lp_js 't.peak')"
  assert_eq 2 "$(lp_js 't.calls.filter(c=>c.name.startsWith("impl-")).length')"
}

test_loop_cap_slot_is_freed_when_creating_a_sandbox_fails() {
  cap_lp 1 cap-create-fails; assert_status 0
  case "$output" in *"handler alpha failed: Error: create failed"*) ;; *) fail "create failure: $output" ;; esac
  assert_eq "impl-beta" "$(lp_js 't.calls.filter(c=>c.name.startsWith("impl-")).map(c=>c.name).join("|")')"
}

test_loop_cap_one_shot_run_holds_a_slot_for_its_duration() {
  cap_lp 1 cap-oneshot; assert_status 0
  assert_eq "start:oneshot|end:oneshot|open:sandcastle/e-02" "$(lp_js 't.events.filter(e=>/oneshot|^open:/.test(e)).join("|")')"
}

test_loop_cap_planner_and_merger_run_under_a_cap_of_1() {
  cap_lp 1 dispatch; assert_status 0
  assert_eq "planner|impl-alpha|impl-beta|merger|reconciler|planner" "$(lp_js 't.names.join("|")')"
}

test_loop_cap_refuses_bad_values_before_the_planner_naming_the_source() {
  local v
  for v in 0 -1 2.5 abc; do
    rm -rf "$TEST_TMP/repo"; cap_lp "$v" dispatch; assert_status 1
    case "$output" in *"got $v from the thin entry's maxParallelSandboxes option"*) ;; *) fail "refusal for $v: $output" ;; esac
    assert_eq "[]" "$(lp_js 'JSON.stringify(t.names)')"
  done
}

test_loop_cap_flag_beats_variable_beats_option() {
  mkdir "$TEST_TMP/repo"; TEST_CAP=3 KASTELLAN_MAX_PARALLEL=2 lp dispatch "$TEST_TMP/repo" --max-parallel 1; assert_status 0
  case "$output" in *"capped at 1 (from the --max-parallel flag)"*) ;; *) fail "flag: $output" ;; esac
  rm -rf "$TEST_TMP/repo"; mkdir "$TEST_TMP/repo"; TEST_CAP=3 KASTELLAN_MAX_PARALLEL=2 lp dispatch "$TEST_TMP/repo"; assert_status 0
  case "$output" in *"capped at 2 (from the KASTELLAN_MAX_PARALLEL environment variable)"*) ;; *) fail "env: $output" ;; esac
  rm -rf "$TEST_TMP/repo"; mkdir "$TEST_TMP/repo"; TEST_CAP=3 lp dispatch "$TEST_TMP/repo"; assert_status 0
  case "$output" in *"capped at 3 (from the thin entry's maxParallelSandboxes option)"*) ;; *) fail "option: $output" ;; esac
}

test_loop_cap_flag_works_in_both_forms_with_pipelines_flag() {
  local form
  for form in "--max-parallel 1" "--max-parallel=1"; do
    rm -rf "$TEST_TMP/repo"; mkdir "$TEST_TMP/repo"
    lp task-two-held "$TEST_TMP/repo" --pipelines task $form; assert_status 0
    assert_eq 1 "$(lp_js 't.peak')"
    case "$output" in *"capped at 1 (from the --max-parallel flag)"*) ;; *) fail "$form: $output" ;; esac
  done
}

test_loop_cap_from_variable_alone_is_in_force() {
  mkdir "$TEST_TMP/repo"; KASTELLAN_MAX_PARALLEL=1 lp task-two-held "$TEST_TMP/repo"; assert_status 0
  assert_eq 1 "$(lp_js 't.peak')"
}

test_loop_cap_refuses_bad_flag_and_variable_values_naming_the_source() {
  local v
  for v in 0 -1 2.5 abc ""; do
    rm -rf "$TEST_TMP/repo"; mkdir "$TEST_TMP/repo"; lp dispatch "$TEST_TMP/repo" "--max-parallel=$v"; assert_status 1
    case "$output" in *"from the --max-parallel flag"*) ;; *) fail "flag $v: $output" ;; esac
    assert_eq "[]" "$(lp_js 'JSON.stringify(t.names)')"
    rm -rf "$TEST_TMP/repo"; mkdir "$TEST_TMP/repo"; KASTELLAN_MAX_PARALLEL="$v" lp dispatch "$TEST_TMP/repo"; assert_status 1
    case "$output" in *"from the KASTELLAN_MAX_PARALLEL environment variable"*) ;; *) fail "env $v: $output" ;; esac
    assert_eq "[]" "$(lp_js 'JSON.stringify(t.names)')"
  done
  rm -rf "$TEST_TMP/repo"; mkdir "$TEST_TMP/repo"; lp dispatch "$TEST_TMP/repo" --max-parallel; assert_status 1
  case "$output" in *"from the --max-parallel flag"*) ;; *) fail "bare flag: $output" ;; esac
}

test_loop_cap_bad_option_does_not_refuse_when_flag_is_valid() {
  mkdir "$TEST_TMP/repo"; TEST_CAP=abc lp dispatch "$TEST_TMP/repo" --max-parallel 2; assert_status 0
  case "$output" in *"capped at 2 (from the --max-parallel flag)"*) ;; *) fail "$output" ;; esac
}
