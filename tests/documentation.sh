# The shipped `documentation` handler, driven through the loop's start function with the scripted fake.

dp() { mkdir "$TEST_TMP/repo"; run bash -c '"$@" 2>&1' _ "$REPO/node_modules/.bin/tsx" "$REPO/tests/documentation.mts" "$1" "$TEST_TMP/repo"; assert_status 0; DP="$(printf '%s\n' "$output" | tail -n1)"; }
dp_js() { printf '%s' "$DP" | node -e "const t=JSON.parse(require('fs').readFileSync(0));console.log($1)"; }

test_documentation_runs_tickets_serially_on_one_shared_branch_then_one_review() {
  dp happy
  assert_eq "planner|implementer|implementer|implementer|reviewer|merger|planner" "$(dp_js 't.names.join("|")')"
  assert_eq "createSandbox:sandcastle/documentation" "$(dp_js 't.log.filter(l=>l.startsWith("createSandbox")).join("|")')"
  assert_eq "close:sandcastle/documentation" "$(dp_js 't.log.filter(l=>l.startsWith("close")).join("|")')"
  assert_eq "sandcastle/documentation" "$(dp_js '[...new Set([...t.impl,...t.reviewer].map(r=>r.branch))].join("|")')"
  assert_eq ".scratch/e/issues/01-d.md|.scratch/e/issues/02-d.md|.scratch/e/issues/03-d.md" "$(dp_js 't.impl.map(r=>r.promptArgs.TASK_ID).join("|")')"
}

test_documentation_takes_models_and_budget_from_the_table() {
  dp happy
  assert_eq "implementer|7" "$(dp_js '[t.impl[0].name,t.impl[0].maxIterations].join("|")')"
  assert_eq "implementer|doc-impl|.scratch/e/issues/01-d.md|sandcastle/documentation" "$(dp_js '(r=>[r.role,r.model,r.ticket,r.branch].join("|"))(t.audit.filter(r=>r.role==="implementer")[0])')"
  assert_eq "reviewer|doc-rev||sandcastle/documentation" "$(dp_js '(r=>[r.role,r.model,r.ticket,r.branch].join("|"))(t.audit.find(r=>r.role==="reviewer"))')"
  assert_eq "reviewer|1" "$(dp_js '[t.reviewer[0].name,t.reviewer[0].maxIterations].join("|")')"
  case "$(dp_js 't.impl[0].promptFile')" in */kastellan/src/prompts/documentation-implement-prompt.md) ;; *) fail "impl prompt: $DP" ;; esac
  case "$(dp_js 't.reviewer[0].promptFile')" in */kastellan/src/prompts/documentation-review-prompt.md) ;; *) fail "review prompt: $DP" ;; esac
}

test_documentation_marks_a_no_commit_leg_and_a_throwing_leg_failed() {
  dp failures
  assert_eq "failed|failed|finished" "$(dp_js 't.audit.filter(r=>r.role==="implementer").map(r=>r.outcome).join("|")')"
}

test_documentation_failing_legs_do_not_stop_the_rest_and_only_completed_reach_the_merger() {
  dp failures
  assert_eq "planner|implementer|implementer|implementer|reviewer|merger|planner" "$(dp_js 't.names.join("|")')"
  assert_eq "- sandcastle/documentation" "$(dp_js 't.merger[0].promptArgs.BRANCHES')"
  assert_eq "- .scratch/e/issues/03-d.md: Plan 3" "$(dp_js 't.merger[0].promptArgs.ISSUES')"
}

test_documentation_no_commits_means_no_review_and_no_merge() {
  dp nothing
  assert_eq "planner|implementer|implementer|planner" "$(dp_js 't.names.join("|")')"
}

test_documentation_no_escalation_and_no_documenter_ever() {
  dp failures
  assert_eq "" "$(dp_js 't.names.filter(n=>/escalat|documenter/.test(n)).join("|")')"
}

test_documentation_runs_beside_another_pipeline_and_opens_the_reconciler_gate_on_shared_doc_file() {
  dp with-task
  assert_eq "docs/shared.md" "$(dp_js 't.names.includes("reconciler")?"docs/shared.md":"gate closed"')"
  assert_eq "- sandcastle/documentation
- sandcastle/t-04" "$(dp_js 't.merger[0].promptArgs.BRANCHES')"
}
