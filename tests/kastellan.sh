# The kastellan package source: importable by path, strict-clean. Tests reach the source by
# path; the by-name import resolves to the pinned release (docs/adr/0013), which only the loop uses.

test_kastellan_package_importable_from_repo_code() {
  cat > "$REPO/_kastellan_smoke.mts" <<'EOF'
import { kastellanSmoke } from "./kastellan/src/index.ts";
console.log(kastellanSmoke);
EOF
  run "$REPO/node_modules/.bin/tsx" "$REPO/_kastellan_smoke.mts"
  rm -f "$REPO/_kastellan_smoke.mts"
  assert_status 0
}

test_kastellan_package_typechecks_strict() {
  run "$REPO/node_modules/.bin/tsc" --strict --noEmit -p "$REPO/kastellan"
  assert_status 0
}

test_kastellan_package_is_public_scoped() {
  run node -e 'const p=require(process.argv[1]);if(p.name!=="@ylefoll/kastellan"||p.publishConfig.access!=="public"||p.scripts.publish||p.scripts.prepublishOnly)process.exit(1)' "$REPO/kastellan/package.json"
  assert_status 0
}

test_kastellan_package_declares_tsx_dependency() {
  run node -e 'const p=require(process.argv[1]);if(!(p.dependencies&&p.dependencies.tsx))process.exit(1)' "$REPO/kastellan/package.json"
  assert_status 0
}

# --- local-md tracker CLI ---

kast() { (cd "$TEST_TMP/fixture" && "$REPO/node_modules/.bin/tsx" "$REPO/kastellan/src/cli.ts" "$@"); }

make_tracker_fixture() {
  FIX="$TEST_TMP/fixture/.scratch"
  mkdir -p "$FIX/alpha/issues" "$FIX/alt/issues"
  printf '# 01: First\n\n**Status:** ready-for-agent\n\nbody one\n' > "$FIX/alpha/issues/01-first.md"
  printf '# 02: Second\n\nStatus: ready-for-agent\n\n**Blocked by:** 01 (x), 03\n\n## Comments\n\nhi\n' > "$FIX/alpha/issues/02-second.md"
  printf '# 03: Third\n\nStatus: done\n' > "$FIX/alpha/issues/03-third.md"
  printf '# 04: Fourth\n\nStatus: resolved\n' > "$FIX/alpha/issues/04-fourth.md"
  printf '# 05: No status\n\nbody\n' > "$FIX/alpha/issues/05-none.md"
  printf '# Spec\n' > "$FIX/alpha/spec.md"
  printf '# 01: Alt\n\nStatus: ready-for-agent\n' > "$FIX/alt/issues/01-alt.md"
}

# The old "all open tickets" tests run ungated; the gate has its own tests below.
ungated() { mkdir -p "$TEST_TMP/fixture/.sandcastle"; echo '{"tracker":{"label":""}}' > "$TEST_TMP/fixture/.sandcastle/kastellan.json"; }

jq_node() { printf '%s' "$output" | node -e "const t=JSON.parse(require('fs').readFileSync(0));console.log($1)"; }

test_tracker_list_emits_open_tickets_as_json() {
  make_tracker_fixture
  ungated
  run kast tracker list
  assert_status 0
  assert_eq ".scratch/alpha/issues/01-first.md|01: First|ready-for-agent|;.scratch/alpha/issues/05-none.md|05: No status||;.scratch/alt/issues/01-alt.md|01: Alt|ready-for-agent|" \
    "$(jq_node 't.map(x=>[x.id,x.title,x.status??"",x.blockedBy.join(",")].join("|")).join(";")')"
  assert_eq null "$(jq_node 'JSON.stringify(t[1].status)')"
}

test_tracker_view_prints_ticket_body() {
  make_tracker_fixture
  run kast tracker view .scratch/alpha/issues/01-first.md
  assert_status 0
  case "$output" in *"body one"*) ;; *) fail "body missing: $output" ;; esac
  run kast tracker view .scratch/alpha/issues/nope.md
  assert_status 1
}

test_tracker_close_sets_done_and_comments_bold_and_plain() {
  make_tracker_fixture
  ungated
  run kast tracker close .scratch/alpha/issues/01-first.md
  assert_status 0
  grep -q '^\*\*Status:\*\* done$' "$FIX/alpha/issues/01-first.md" || fail "bold status not set"
  grep -q '^## Comments$' "$FIX/alpha/issues/01-first.md" || fail "no comments heading"
  run kast tracker close .scratch/alpha/issues/02-second.md
  grep -q '^Status: done$' "$FIX/alpha/issues/02-second.md" || fail "plain status not set"
  [ "$(grep -c '^## Comments$' "$FIX/alpha/issues/02-second.md")" = 1 ] || fail "duplicate heading"
  grep -q '^hi$' "$FIX/alpha/issues/02-second.md" || fail "old comment lost"
  run kast tracker close .scratch/alpha/issues/05-none.md
  grep -q '^Status: done$' "$FIX/alpha/issues/05-none.md" || fail "status line not added"
  run kast tracker list
  assert_eq ".scratch/alt/issues/01-alt.md" "$(jq_node 't.map(x=>x.id).join(";")')"
}

test_tracker_close_is_idempotent() {
  make_tracker_fixture
  kast tracker close .scratch/alpha/issues/01-first.md >/dev/null
  cp "$FIX/alpha/issues/01-first.md" "$TEST_TMP/once"
  run kast tracker close .scratch/alpha/issues/01-first.md
  assert_status 0
  cmp -s "$TEST_TMP/once" "$FIX/alpha/issues/01-first.md" || fail "second close changed the file"
}

test_tracker_root_overridable_by_env() {
  make_tracker_fixture
  ungated
  KASTELLAN_TRACKER_ROOT="$FIX/alt" run kast tracker list
  assert_status 0
  assert_eq ".scratch/alt/issues/01-alt.md" "$(jq_node 't.map(x=>x.id).join(";")')"
}

test_tracker_root_comes_from_config_file_and_env_wins() {
  make_tracker_fixture
  mkdir -p "$TEST_TMP/fixture/.sandcastle"
  echo '{"tracker":{"root":".scratch/alt","label":""}}' > "$TEST_TMP/fixture/.sandcastle/kastellan.json"
  run kast tracker list
  assert_status 0
  assert_eq ".scratch/alt/issues/01-alt.md" "$(jq_node 't.map(x=>x.id).join(";")')"
  KASTELLAN_TRACKER_ROOT="$FIX/alpha" run kast tracker list
  assert_eq "2" "$(jq_node 't.length')"
}

test_tracker_list_omits_wontfix() {
  make_tracker_fixture
  ungated
  printf '# 06: Nope\n\nStatus: wontfix\n' > "$FIX/alpha/issues/06-nope.md"
  run kast tracker list
  assert_status 0
  assert_eq "0" "$(jq_node 't.filter(x=>x.title.includes("Nope")).length')"
}

test_tracker_list_carries_normalized_effective_type() {
  make_tracker_fixture
  ungated
  printf '# 07: A\n\n**Type:** Documentation\nStatus: ready-for-agent\n' > "$FIX/alpha/issues/07-a.md"
  printf '# 08: B\n\nType: documentation\nStatus: ready-for-agent\n' > "$FIX/alpha/issues/08-b.md"
  printf '# 09: C\n\nType:  DOCUMENTATION \nStatus: ready-for-agent\n' > "$FIX/alpha/issues/09-c.md"
  printf 'pipelines:\n  task: {}\n  documentation: {}\n' > "$TEST_TMP/fixture/.sandcastle/pipelines.yaml"
  run kast tracker list
  assert_status 0
  assert_eq "task|documentation|documentation|documentation" "$(jq_node '[t[0],t[2],t[3],t[4]].map(x=>x.type).join("|")')"
}

test_tracker_untyped_default_comes_from_config_and_empty_means_no_type() {
  make_tracker_fixture
  mkdir -p "$TEST_TMP/fixture/.sandcastle"
  echo '{"tracker":{"untyped":"chore","label":"","kind":"local-md"}}' > "$TEST_TMP/fixture/.sandcastle/kastellan.json"
  printf 'pipelines:\n  chore: {}\n' > "$TEST_TMP/fixture/.sandcastle/pipelines.yaml"
  run kast tracker list
  assert_eq "chore" "$(jq_node 't[0].type')"
  echo '{"tracker":{"untyped":"","label":""}}' > "$TEST_TMP/fixture/.sandcastle/kastellan.json"
  run kast tracker list
  assert_eq "false" "$(jq_node 't.some(x=>x.id.endsWith("01-first.md"))')"
}

test_pipelines_prints_table_keys_one_per_line() {
  mkdir -p "$TEST_TMP/fixture/.sandcastle"
  printf 'pipelines:\n  task:\n    a: 1\n  documentation:\n    b: 2\n' > "$TEST_TMP/fixture/.sandcastle/pipelines.yaml"
  run kast pipelines
  assert_status 0
  assert_eq "task
documentation" "$output"
}

test_pipelines_missing_table_prints_task() {
  mkdir -p "$TEST_TMP/fixture"
  run kast pipelines
  assert_status 0
  assert_eq "task" "$output"
}

test_pipelines_reads_custom_path() {
  mkdir -p "$TEST_TMP/fixture"
  printf 'pipelines:\n  research: {}\n' > "$TEST_TMP/fixture/other.yaml"
  run kast pipelines other.yaml
  assert_status 0
  assert_eq "research" "$output"
}

test_pipelines_unparseable_or_shapeless_table_is_an_error_naming_the_file() {
  mkdir -p "$TEST_TMP/fixture"
  printf 'pipelines: [unclosed\n' > "$TEST_TMP/fixture/bad.yaml"
  run kast pipelines bad.yaml
  assert_status 1
  [[ "$stderr" == *bad.yaml* ]] || fail "stderr: $stderr"
  printf 'other: 1\n' > "$TEST_TMP/fixture/nopipes.yaml"
  run kast pipelines nopipes.yaml
  assert_status 1
  [[ "$stderr" == *nopipes.yaml* ]] || fail "stderr: $stderr"
}

test_pipeline_names_query_is_exported_from_entry_point() {
  mkdir -p "$TEST_TMP/q"
  printf 'pipelines:\n  task: {}\n  docs: {}\n' > "$TEST_TMP/q/p.yaml"
  run "$REPO/node_modules/.bin/tsx" "$REPO/tests/kastellan/pipelines.mts" "$TEST_TMP/q/p.yaml" "$TEST_TMP/q/none.yaml"
  assert_status 0
  assert_eq "task,docs task" "$output"
}

# --- work list: tracker list / listReady ---

make_worklist_fixture() {
  W="$TEST_TMP/fixture/.scratch/w/issues"
  mkdir -p "$W" "$TEST_TMP/fixture/.sandcastle"
  printf 'pipelines:\n  task: {}\n  documentation: {}\n' > "$TEST_TMP/fixture/.sandcastle/pipelines.yaml"
  printf '# 01: Ready\n\nStatus: ready-for-agent\nLabels: bug, Sandcastle\n' > "$W/01-ready.md"
  printf '# 02: Unreleased\n\nStatus: ready-for-agent\n' > "$W/02-unreleased.md"
  printf '# 03: Closed\n\nStatus: done\nLabels: Sandcastle\n' > "$W/03-closed.md"
  printf '# 04: Blocked\n\nStatus: ready-for-agent\nLabels: Sandcastle\nBlocked by: 02\n' > "$W/04-blocked.md"
  printf '# 05: Research\n\nStatus: ready-for-agent\nType: research\nLabels: Sandcastle\n' > "$W/05-research.md"
  printf '# 06: Docs\n\nStatus: ready-for-agent\nType: Documentation\nLabels: Sandcastle\nBlocked by: 03\n' > "$W/06-docs.md"
}
ids() { jq_node 't.map(x=>x.id.replace(/.*\//,"")).join(",")'; }

test_tracker_list_is_the_work_list_gate_blocking_and_types() {
  make_worklist_fixture
  run kast tracker list
  assert_status 0
  assert_eq "01-ready.md,06-docs.md" "$(ids)"
  assert_eq "task|bug,Sandcastle|" "$(jq_node '[t[0].type,t[0].labels.join(","),t[0].blockedBy.join(",")].join("|")')"
  assert_eq "documentation|03" "$(jq_node '[t[1].type,t[1].blockedBy.join(",")].join("|")')"
}

test_tracker_list_types_flag_narrows_and_unknown_name_is_refused() {
  make_worklist_fixture
  run kast tracker list --types documentation
  assert_eq "06-docs.md" "$(ids)"
  run kast tracker list --types task,documentation
  assert_eq "01-ready.md,06-docs.md" "$(ids)"
  run kast tracker list --types research
  assert_status 1
  [[ "$stderr" == *research* && "$stderr" == *task* && "$stderr" == *documentation* ]] || fail "stderr: $stderr"
}

test_tracker_list_pipeline_table_missing_selects_task_and_bad_is_error() {
  make_worklist_fixture
  rm "$TEST_TMP/fixture/.sandcastle/pipelines.yaml"
  run kast tracker list
  assert_eq "01-ready.md" "$(ids)"
  printf 'pipelines: [unclosed\n' > "$TEST_TMP/fixture/.sandcastle/pipelines.yaml"
  run kast tracker list
  assert_status 1
}

test_tracker_list_ungated_drops_the_label_requirement() {
  make_worklist_fixture
  ungated
  run kast tracker list
  assert_eq "01-ready.md,02-unreleased.md,06-docs.md" "$(ids)"
}

test_tracker_list_untyped_follows_the_configured_default() {
  make_worklist_fixture
  echo '{"tracker":{"untyped":""}}' > "$TEST_TMP/fixture/.sandcastle/kastellan.json"
  run kast tracker list
  assert_eq "06-docs.md" "$(ids)"
}

test_tracker_list_missing_blocker_file_still_blocks() {
  make_worklist_fixture
  printf '# 07: Ghost\n\nStatus: ready-for-agent\nLabels: Sandcastle\nBlocked by: 99\n' > "$W/07-ghost.md"
  run kast tracker list
  assert_eq "01-ready.md,06-docs.md" "$(ids)"
}

test_work_list_and_open_queries_are_exported_from_entry_point() {
  make_worklist_fixture
  run kast tracker list
  local cli="$output"
  run bash -c "cd '$TEST_TMP/fixture' && '$REPO/node_modules/.bin/tsx' '$REPO/tests/kastellan/worklist.mts' task,documentation"
  assert_status 0
  assert_eq "01-ready.md,06-docs.md" "$(printf '%s' "$output" | head -n1)"
  assert_eq "$(printf '%s' "$cli" | node -e "console.log(JSON.stringify(JSON.parse(require('fs').readFileSync(0))))")" "$(printf '%s' "$output" | sed -n 2p)"
  assert_eq "01-ready.md,02-unreleased.md,04-blocked.md,05-research.md,06-docs.md" "$(printf '%s' "$output" | sed -n 3p)"
}

# --- instrument() wrapper (seam 2: scripted fake, assertions on status file + audit JSONL) ---

drive() { run "$REPO/node_modules/.bin/tsx" "$REPO/tests/kastellan/driver.mts" "$1" "$TEST_TMP/out"; assert_status 0; DRIVE="$(printf '%s\n' "$output" | tail -n1)"; }
dj() { printf '%s' "$DRIVE" | node -e "const t=JSON.parse(require('fs').readFileSync(0));console.log($1)"; }

test_instrument_full_cycle_status_and_audit() {
  drive cycle
  assert_eq "planner|finished;implementer|failed;implementer-escalated|finished;reviewer|finished;merger|finished" \
    "$(dj 't.status.agents.map(a=>a.name+"|"+(a.name==="implementer"?"failed":a.status)).join(";")')"
  assert_eq "failed" "$(dj 't.status.agents.find(a=>a.name==="implementer").status')"
  assert_eq "true" "$(dj 't.status.agents.every(a=>a.lastActivityAt)')"
  assert_eq "true" "$(dj 't.status.agents.find(a=>a.name==="implementer-escalated").escalatesFrom===t.status.agents.find(a=>a.name==="implementer").id')"
  assert_eq "true" "$(dj 't.audit.find(r=>r.agent==="implementer-escalated").escalatesFrom===t.audit.find(r=>r.agent==="implementer").recordId')"
  assert_eq "true" "$(dj 't.audit.every(r=>r.tokens.input>0&&r.estimatedCost.usd>0&&r.iterations[0].transcriptPath.startsWith("/fake/transcripts/"))')"
  assert_eq "true" "$(dj 't.audit.every(r=>r.cycle===1&&r.variant==="v"&&r.sessionId==="s1")')"
  assert_eq "42" "$(dj 't.audit.find(r=>r.role==="reviewer").linesChanged')"
  assert_eq "B|b|m-big" "$(dj '(r=>[r.ticket,r.branch,r.model].join("|"))(t.audit.find(r=>r.agent==="implementer-escalated"))')"
  assert_eq "signaled|1" "$(dj '(r=>[r.completion,r.innerIterations].join("|"))(t.audit.find(r=>r.agent==="implementer-escalated"))')"
}

test_instrument_assess_failed_suppresses_completion_story() {
  drive cycle
  assert_eq "failed||" "$(dj '(r=>[r.outcome,r.completion,r.innerIterations].join("|"))(t.audit.find(r=>r.agent==="implementer"))')"
}

test_instrument_bagless_role_defaults() {
  drive bagless
  assert_eq "scout|agent" "$(dj 't.audit.map(r=>r.role).join("|")')"
  assert_eq "2" "$(dj 't.status.agents.length')"
}

test_instrument_off_modes_write_nothing() {
  drive off
  assert_eq "null|null|false" "$(dj '[JSON.stringify(t.status),JSON.stringify(t.audit),t.logs].join("|")')"
}

test_instrument_stdout_logging_degrades_without_error() {
  drive stdout
  assert_eq "finished|" "$(dj '(r=>[r.outcome,r.tokens].join("|"))(t.audit[0])')"
}

test_instrument_ported_main_typechecks_strict() {
  run "$REPO/node_modules/.bin/tsc" --strict --noEmit -p "$REPO/tests/kastellan"
  assert_status 0
}

# --- config loader + drop-in module ---

cfg() { # cfg <dir> <js over config object c>; env passes through
  run "$REPO/node_modules/.bin/tsx" "$REPO/tests/kastellan/cfg.mts" "$1" "$2"
  assert_status 0
}

test_config_defaults_when_file_absent() {
  mkdir -p "$TEST_TMP/c1"
  cfg "$TEST_TMP/c1" 'JSON.stringify(c)'
  assert_eq '{"tracker":{"kind":"local-md","root":".scratch","untyped":"task","label":"Sandcastle","hold":["ready-for-human","needs-triage","needs-info"]},"recorder":true,"audit":{"enabled":true,"commit":true},"dashboard":{"port":4173},"paths":{"status":".sandcastle/status.json","audit":".sandcastle/audit.jsonl","logs":".sandcastle/logs"}}' "$output"
}

test_config_partial_file_keeps_other_defaults() {
  mkdir -p "$TEST_TMP/c2/.sandcastle"
  echo '{"dashboard":{"port":9000},"audit":{"commit":false}}' > "$TEST_TMP/c2/.sandcastle/kastellan.json"
  cfg "$TEST_TMP/c2" '[c.dashboard.port,c.audit.commit,c.audit.enabled,c.recorder,c.tracker.root].join("|")'
  assert_eq "9000|false|true|true|.scratch" "$output"
}

test_config_env_overrides_file_for_every_key() {
  mkdir -p "$TEST_TMP/c3/.sandcastle"
  echo '{"dashboard":{"port":9000},"recorder":true,"tracker":{"root":"x"}}' > "$TEST_TMP/c3/.sandcastle/kastellan.json"
  KASTELLAN_DASHBOARD_PORT=1234 KASTELLAN_RECORDER=false KASTELLAN_TRACKER_ROOT=y KASTELLAN_TRACKER_KIND=k KASTELLAN_TRACKER_UNTYPED=u KASTELLAN_TRACKER_LABEL=L KASTELLAN_TRACKER_HOLD=" a, ,b" \
  KASTELLAN_AUDIT_ENABLED=0 KASTELLAN_AUDIT_COMMIT=off KASTELLAN_PATHS_STATUS=s KASTELLAN_PATHS_AUDIT=a KASTELLAN_PATHS_LOGS=l \
    cfg "$TEST_TMP/c3" 'JSON.stringify(c)'
  assert_eq '{"tracker":{"kind":"k","root":"y","untyped":"u","label":"L","hold":["a","b"]},"recorder":false,"audit":{"enabled":false,"commit":false},"dashboard":{"port":1234},"paths":{"status":"s","audit":"a","logs":"l"}}' "$output"
}

test_config_variant_is_env_only() {
  mkdir -p "$TEST_TMP/c4/.sandcastle"
  echo '{"variant":"fromfile"}' > "$TEST_TMP/c4/.sandcastle/kastellan.json"
  cfg "$TEST_TMP/c4" '"variant" in c'
  assert_eq false "$output"
}

test_config_bad_env_value_fails_loudly() {
  mkdir -p "$TEST_TMP/c5"
  KASTELLAN_DASHBOARD_PORT=abc run "$REPO/node_modules/.bin/tsx" "$REPO/tests/kastellan/cfg.mts" "$TEST_TMP/c5" ""
  assert_status 1
}

test_dropin_full_cycle_matches_instrument_with_env_variant() {
  drive dropin
  assert_eq "planner|finished;implementer|failed;implementer-escalated|finished;reviewer|finished;merger|finished" \
    "$(dj 't.status.agents.map(a=>a.name+"|"+(a.name==="implementer"?"failed":a.status)).join(";")')"
  assert_eq "true" "$(dj 't.audit.find(r=>r.agent==="implementer-escalated").escalatesFrom===t.audit.find(r=>r.agent==="implementer").recordId')"
  assert_eq "true" "$(dj 't.audit.every(r=>r.variant==="dv"&&r.cycle===1&&/^[0-9a-f-]{36}$/.test(r.sessionId)&&r.baseCommit.length>0)')"
  assert_eq "42" "$(dj 't.audit.find(r=>r.role==="reviewer").linesChanged')"
}

test_dropin_config_toggles_off_write_nothing() {
  drive dropin-off
  assert_eq "null|null|false" "$(dj '[JSON.stringify(t.status),JSON.stringify(t.audit),t.logs].join("|")')"
}

test_dropin_import_line_typechecks_strict() {
  run "$REPO/node_modules/.bin/tsc" --strict --noEmit -p "$REPO/tests/kastellan"
  assert_status 0
}

# --- kastellan init ---

kinit() { (cd "$TEST_TMP/proj" && "$REPO/node_modules/.bin/tsx" "$REPO/kastellan/src/cli.ts" init "$@" </dev/null); }

make_init_project() {
  mkdir -p "$TEST_TMP/proj"
  (cd "$TEST_TMP/proj" && git init -q && echo '{"name":"x","type":"module"}' > package.json)
}

test_init_blank_scaffolds_tracker_config_and_dropin_import() {
  make_init_project
  run kinit --template blank
  assert_status 0
  S="$TEST_TMP/proj/.sandcastle"
  assert_eq "{}" "$(tr -d ' \n' < "$S/kastellan.json")"
  grep -q '@ylefoll/kastellan/dropin' "$S/main.ts" || fail "dropin import missing"
  grep -q 'from "@ai-hero/sandcastle"' "$S/main.ts" || fail "claudeCode import dropped"
  [ ! -e "$S/SETUP_ISSUE_TRACKER.md" ] || fail "setup doc left behind"
  if grep -rq 'SETUP_ISSUE_TRACKER\|exit 1' "$S"/*.md; then fail "upstream sentinel remains"; fi
}

test_init_upstream_template_still_accepts_agent_model_sandbox_flags() {
  make_init_project
  run kinit --template blank --agent claude-code --model claude-opus-4-7 --sandbox docker
  case "$stderr" in *"not supported for kastellan/loop"*) fail "loop refusal leaked: $stderr" ;; esac
}

test_init_writes_only_non_default_config() {
  make_init_project
  run kinit --template simple-loop --dashboard-port 5000 --recorder true --audit false
  assert_status 0
  assert_eq '{"audit":{"enabled":false},"dashboard":{"port":5000}}' "$(tr -d ' \n' < "$TEST_TMP/proj/.sandcastle/kastellan.json")"
}

test_init_all_five_templates_scaffold() {
  local t
  for t in blank simple-loop sequential-reviewer parallel-planner parallel-planner-with-review; do
    rm -rf "$TEST_TMP/proj"; make_init_project
    run kinit --template "$t"
    assert_status 0
    grep -q '@ylefoll/kastellan/dropin' "$TEST_TMP/proj/.sandcastle/main.ts" || fail "$t: no dropin import"
  done
}

test_init_planner_family_has_bags_and_typechecks() {
  make_init_project
  run kinit --template parallel-planner-with-review
  assert_status 0
  M="$TEST_TMP/proj/.sandcastle/main.ts"
  grep -q 'kastellan: { role: "planner" }' "$M" || fail "planner bag missing"
  grep -q 'kastellan: { role: "implementer", ticket: issue.id }' "$M" || fail "implementer bag missing"
  cp "$M" "$REPO/tests/kastellan/_init_gen.mts"
  printf '{"extends":"./tsconfig.json","include":["_init_gen.mts"]}' > "$REPO/tests/kastellan/tsconfig.gen.json"
  run "$REPO/node_modules/.bin/tsc" --strict --noEmit -p "$REPO/tests/kastellan/tsconfig.gen.json"
  rm -f "$REPO/tests/kastellan/_init_gen.mts" "$REPO/tests/kastellan/tsconfig.gen.json"
  assert_status 0
}

test_init_unsupported_upstream_version_aborts_writing_nothing() {
  make_init_project
  mkdir -p "$TEST_TMP/proj/node_modules/@ai-hero/sandcastle"
  echo '{"name":"@ai-hero/sandcastle","version":"0.18.0","bin":{"sandcastle":"x.js"}}' > "$TEST_TMP/proj/node_modules/@ai-hero/sandcastle/package.json"
  run kinit --template blank
  assert_status 1
  case "$stderr" in *unsupported*0.18.0*) ;; *) fail "no loud message: $stderr" ;; esac
  [ ! -e "$TEST_TMP/proj/.sandcastle" ] || fail ".sandcastle written"
}

test_init_bare_and_explicit_loop_template_write_exactly_six_files() {
  local t
  for t in "" "--template kastellan/loop"; do
    rm -rf "$TEST_TMP/proj"; make_init_project
    run kinit $t
    assert_status 0
    assert_eq ".env.example .gitignore CODING_STANDARDS.md kastellan.json main.mts pipelines.yaml" "$(cd "$TEST_TMP/proj/.sandcastle" && ls -A | LC_ALL=C sort | tr '\n' ' ' | sed 's/ $//')"
    assert_eq ".git .sandcastle package.json" "$(cd "$TEST_TMP/proj" && ls -A | LC_ALL=C sort | tr '\n' ' ' | sed 's/ $//')"
    case "$output" in *"npx tsx .sandcastle/main.mts"*) ;; *) fail "steps missing: $output" ;; esac
    case "$output" in *".env.example"*) ;; *) fail "env step missing: $output" ;; esac
    case "$output" in *"install --save-dev tsx"*) fail "tsx step still printed: $output" ;; esac
    case "$output" in *"  2. npx tsx"*) ;; *) fail "steps not renumbered: $output" ;; esac
  done
}

test_init_loop_template_content_and_flags() {
  make_init_project
  run kinit --dashboard-port 5000
  assert_status 0
  S="$TEST_TMP/proj/.sandcastle"
  assert_eq '{"dashboard":{"port":5000}}' "$(tr -d ' \n' < "$S/kastellan.json")"
  grep -q 'CLAUDE_CODE_OAUTH_TOKEN=$' "$S/.env.example" || fail "env example"
  assert_eq ".env logs worktrees status.json" "$(tr '\n' ' ' < "$S/.gitignore" | sed 's/ $//')"
  assert_eq 2 "$(grep -c 'claude-' "$S/pipelines.yaml")"
  grep -q '^  // maxParallelSandboxes: 3,' "$S/main.mts" || fail "cap option line missing"
  assert_eq 1 "$(grep -c 'maxParallelSandboxes' "$S/main.mts")"
  run grep -Eq 'process\.argv|\bif\b|\bfor\b|\bwhile\b|parseArgs' "$S/main.mts"
  assert_status 1
}

test_init_loop_worktree_setup_follows_the_project() {
  local row f cmd
  for row in "package-lock.json|npm install" "pnpm-lock.yaml|pnpm install" "yarn.lock|yarn install" "bun.lock|bun install" "bun.lockb|bun install" "-|npm install" "package-lock.json pnpm-lock.yaml yarn.lock bun.lock|npm install" "pnpm-lock.yaml yarn.lock|pnpm install" "yarn.lock bun.lock|yarn install"; do
    f="${row%%|*}"; cmd="${row#*|}"
    rm -rf "$TEST_TMP/proj"; make_init_project
    [ "$f" = "-" ] || for x in $f; do : > "$TEST_TMP/proj/$x"; done
    run kinit
    assert_status 0
    M="$TEST_TMP/proj/.sandcastle/main.mts"
    grep -q "command: \"$cmd\"" "$M" || fail "$f: wanted $cmd"
    grep -q 'copyToWorktree: \["node_modules"\]' "$M" || fail "$f: no copy"
    [ "$(grep -c 'command:' "$M")" = 1 ] || fail "$f: several commands"
  done
}

test_init_loop_without_package_json_has_no_worktree_block() {
  mkdir -p "$TEST_TMP/proj"; (cd "$TEST_TMP/proj" && git init -q)
  run kinit
  assert_status 0
  M="$TEST_TMP/proj/.sandcastle/main.mts"
  run grep -q 'worktree' "$M"
  assert_status 1
  assert_eq ".git .sandcastle" "$(cd "$TEST_TMP/proj" && ls -A | LC_ALL=C sort | tr '\n' ' ' | sed 's/ $//')"
}

test_init_loop_entry_typechecks_with_and_without_worktree() {
  local mode
  for mode in with without; do
    rm -rf "$TEST_TMP/proj"; make_init_project
    [ "$mode" = with ] || rm "$TEST_TMP/proj/package.json"
    kinit >/dev/null
    cp "$TEST_TMP/proj/.sandcastle/main.mts" "$REPO/tests/kastellan/_init_gen.mts"
    printf '{"extends":"./tsconfig.json","include":["_init_gen.mts"]}' > "$REPO/tests/kastellan/tsconfig.gen.json"
    run "$REPO/node_modules/.bin/tsc" --strict --noEmit -p "$REPO/tests/kastellan/tsconfig.gen.json"
    rm -f "$REPO/tests/kastellan/_init_gen.mts" "$REPO/tests/kastellan/tsconfig.gen.json"
    assert_status 0
  done
}

test_init_loop_template_refusals_write_nothing() {
  local a
  for a in "--sandbox docker" "--agent x" "--model x" "--image-name x"; do
    rm -rf "$TEST_TMP/proj"; make_init_project
    run kinit $a
    assert_status 1
    [ ! -e "$TEST_TMP/proj/.sandcastle" ] || fail "$a: .sandcastle written"
  done
  rm -rf "$TEST_TMP/proj"; make_init_project
  kinit --sandbox bwrap >/dev/null
  run kinit
  assert_status 1
  case "$stderr" in *"already exists; nothing written"*) ;; *) fail "msg: $stderr" ;; esac
}

test_init_loop_refusal_messages_name_the_flag_named_or_default() {
  local a f t
  for t in "" "--template kastellan/loop"; do
    for a in "--sandbox docker:bwrap" "--agent x:--agent" "--model x:--model" "--image-name x:--image-name"; do
      f=${a#*:}; a=${a%:*}
      rm -rf "$TEST_TMP/proj"; make_init_project
      run kinit $t $a
      assert_status 1
      case "$stderr" in *"$f"*) ;; *) fail "$t $a: msg: $stderr" ;; esac
      [ ! -e "$TEST_TMP/proj/.sandcastle" ] || fail "$t $a: .sandcastle written"
    done
  done
}

test_init_loop_sandbox_bwrap_equals_default_scaffold() {
  make_init_project; kinit >/dev/null
  cp -r "$TEST_TMP/proj/.sandcastle" "$TEST_TMP/default"
  rm -rf "$TEST_TMP/proj"; make_init_project
  kinit --sandbox bwrap >/dev/null
  run diff -r "$TEST_TMP/default" "$TEST_TMP/proj/.sandcastle"
  assert_status 0
}

test_init_unknown_template_lists_six_names() {
  make_init_project
  run kinit --template nope
  assert_status 1
  case "$stderr" in *kastellan/loop*blank*parallel-planner-with-review*) ;; *) fail "list: $stderr" ;; esac
}

test_init_loop_main_typechecks_strict() {
  make_init_project
  run kinit
  assert_status 0
  cp "$TEST_TMP/proj/.sandcastle/main.mts" "$REPO/tests/kastellan/_init_loop_gen.mts"
  printf '{"extends":"./tsconfig.json","include":["_init_loop_gen.mts"]}' > "$REPO/tests/kastellan/tsconfig.gen.json"
  run "$REPO/node_modules/.bin/tsc" --strict --noEmit -p "$REPO/tests/kastellan/tsconfig.gen.json"
  rm -f "$REPO/tests/kastellan/_init_loop_gen.mts" "$REPO/tests/kastellan/tsconfig.gen.json"
  assert_status 0
}

test_init_loop_pipelines_start_the_real_loop_cleanly() {
  make_init_project
  kinit >/dev/null
  mkdir "$TEST_TMP/repo"
  run bash -c '"$@" 2>&1' _ "$REPO/node_modules/.bin/tsx" "$REPO/tests/thin-entry.mts" "$TEST_TMP/repo" "$TEST_TMP/proj/.sandcastle/pipelines.yaml"
  assert_status 0
  assert_eq "ran:0" "$(printf '%s\n' "$output" | tail -n1)"
}

test_init_unknown_template_aborts() {
  make_init_project
  run kinit --template nope
  assert_status 1
  [ ! -e "$TEST_TMP/proj/.sandcastle" ] || fail ".sandcastle written"
}

test_config_ignores_old_board_names() {
  mkdir -p "$TEST_TMP/c6/.sandcastle"
  echo '{"board":{"port":9000}}' > "$TEST_TMP/c6/.sandcastle/kastellan.json"
  KASTELLAN_BOARD_PORT=1234 cfg "$TEST_TMP/c6" 'c.dashboard.port'
  assert_eq 4173 "$output"
}

# --- release gate: tracker release / unrelease ---

make_release_fixture() {
  R="$TEST_TMP/fixture/.scratch"
  mkdir -p "$R/eff/issues" "$R/eff/sub/issues" "$R/other/issues" "$TEST_TMP/fixture/.sandcastle"
  printf 'pipelines:\n  task: {}\n  documentation: {}\n' > "$TEST_TMP/fixture/.sandcastle/pipelines.yaml"
  printf '# 01: Bold\n\n**Status:** ready-for-agent\n\nbody\n' > "$R/eff/issues/01-bold.md"
  printf '# 02: Plain\n\nStatus: ready-for-agent\n**Blocked by:** 01, 03\n' > "$R/eff/issues/02-plain.md"
  printf '# 03: Done\n\nStatus: done\n' > "$R/eff/issues/03-done.md"
  printf '# 04: Research\n\nStatus: ready-for-agent\nType: research\n' > "$R/eff/issues/04-research.md"
  printf '# 05: Already\n\nStatus: ready-for-agent\nLabels: bug, SANDCASTLE\n' > "$R/eff/issues/05-already.md"
  printf '# 06: Labelled\n\nStatus: ready-for-agent\nLabels: bug\n' > "$R/eff/issues/06-labelled.md"
  printf '# 07: No status\n\nbody\n' > "$R/eff/issues/07-nostatus.md"
  printf '# 01: Sub\n\nStatus: ready-for-agent\n' > "$R/eff/sub/issues/01-sub.md"
  printf '# 01: Other\n\nStatus: ready-for-agent\nType: documentation\n' > "$R/other/issues/01-other.md"
}

test_release_ticket_path_inserts_label_bold_and_plain() {
  make_release_fixture
  run kast tracker release .scratch/eff/issues/01-bold.md .scratch/eff/issues/02-plain.md
  assert_status 0
  assert_eq "# 01: Bold

**Status:** ready-for-agent
**Labels:** Sandcastle

body" "$(cat "$R/eff/issues/01-bold.md")"
  assert_eq "# 02: Plain

Status: ready-for-agent
Labels: Sandcastle
**Blocked by:** 01, 03" "$(cat "$R/eff/issues/02-plain.md")"
  case "$output" in *"released  .scratch/eff/issues/02-plain.md  ready-for-agent  blocked"*) ;; *) fail "no blocked note: $output" ;; esac
  case "$output" in *"2 ticket(s): 2 released"*) ;; *) fail "count line: $output" ;; esac
  make_release_fixture
  run kast tracker release .scratch/eff/issues/02-plain.md
  case "$output" in *"blocked; unreleased blockers: 01"*) ;; *) fail "unreleased blockers: $output" ;; esac
}

test_release_effort_covers_own_issues_not_sub_efforts() {
  make_release_fixture
  run kast tracker release eff --json
  assert_status 0
  assert_eq "released:01|released:02|closed:03|skipped:04|already-released:05|released:06|released:07" \
    "$(jq_node 't.map(x=>x.outcome+":"+x.id.match(/\/(\d+)-/)[1]).join("|")')"
  assert_eq "Status: ready-for-agent" "$(cat "$R/eff/sub/issues/01-sub.md" | sed -n 3p)"
  run grep -c Labels "$R/eff/sub/issues/01-sub.md"
  assert_eq "0" "$output"
  run kast tracker release .scratch/eff
  assert_status 0
  case "$output" in *"already-released  .scratch/eff/issues/01-bold.md"*) ;; *) fail "second run: $output" ;; esac
}

test_release_outcomes_notes_and_other_labels() {
  make_release_fixture
  run kast tracker release eff .scratch/eff/issues/04-research.md
  case "$output" in *"skipped  .scratch/eff/issues/04-research.md  ready-for-agent  type research not handled by any pipeline"*) ;; *) fail "skip: $output" ;; esac
  case "$output" in *"closed  .scratch/eff/issues/03-done.md  done"*) ;; *) fail "closed: $output" ;; esac
  case "$output" in *"ready-for-agent  blocked"$'\n'*) ;; *) fail "blocked, blockers released or closed: $output" ;; esac
  assert_eq "Labels: bug, Sandcastle" "$(grep Labels "$R/eff/issues/06-labelled.md")"
  assert_eq "Labels: bug, SANDCASTLE" "$(grep Labels "$R/eff/issues/05-already.md")"
  assert_eq "# 07: No status

Labels: Sandcastle

body" "$(cat "$R/eff/issues/07-nostatus.md")"
}

test_release_untyped_none_is_skipped_with_no_type() {
  make_release_fixture
  echo '{"tracker":{"untyped":""}}' > "$TEST_TMP/fixture/.sandcastle/kastellan.json"
  run kast tracker release .scratch/eff/issues/01-bold.md
  case "$output" in *"skipped  .scratch/eff/issues/01-bold.md  ready-for-agent  no type"*) ;; *) fail "$output" ;; esac
}

test_release_bare_lists_efforts_and_writes_nothing() {
  make_release_fixture
  run kast tracker release
  assert_status 0
  assert_eq "eff  4 releasable
eff/sub  1 releasable
other  1 releasable" "$output"
  run grep -rc "Labels: Sandcastle" "$R"
  case "$output" in *":1"*) fail "wrote a label: $output" ;; esac
  run kast tracker release --json
  assert_eq "eff:4" "$(jq_node 't.map(x=>x.effort+":"+x.releasable).slice(0,1).join()')"
}

test_release_missing_target_exits_nonzero_naming_it() {
  make_release_fixture
  run kast tracker release eff nope
  assert_status 1
  case "$stderr" in *nope*) ;; *) fail "$stderr" ;; esac
  run grep -c Labels "$R/eff/issues/01-bold.md"
  assert_eq "0" "$output"
}

test_unrelease_removes_label_keeps_others_and_drops_empty_line() {
  make_release_fixture
  kast tracker release eff >/dev/null
  run kast tracker unrelease eff .scratch/eff/issues/04-research.md
  assert_status 0
  case "$output" in *"unreleased  .scratch/eff/issues/01-bold.md"*) ;; *) fail "$output" ;; esac
  case "$output" in *"not-released  .scratch/eff/issues/04-research.md"*) ;; *) fail "$output" ;; esac
  assert_eq "# 01: Bold

**Status:** ready-for-agent

body" "$(cat "$R/eff/issues/01-bold.md")"
  assert_eq "Labels: bug" "$(grep Labels "$R/eff/issues/06-labelled.md")"
  assert_eq "Labels: bug" "$(grep Labels "$R/eff/issues/05-already.md")"
}

test_release_label_renamed_and_case_insensitive() {
  make_release_fixture
  echo '{"tracker":{"label":"Go"}}' > "$TEST_TMP/fixture/.sandcastle/kastellan.json"
  printf '# 08: x\n\nStatus: ready-for-agent\nLabels: GO\n' > "$R/eff/issues/08-x.md"
  run kast tracker release .scratch/eff/issues/06-labelled.md .scratch/eff/issues/08-x.md
  assert_eq "Labels: bug, Go" "$(grep Labels "$R/eff/issues/06-labelled.md")"
  case "$output" in *"already-released  .scratch/eff/issues/08-x.md"*) ;; *) fail "$output" ;; esac
}

test_release_and_unrelease_refuse_when_ungated() {
  make_release_fixture
  echo '{"tracker":{"label":""}}' > "$TEST_TMP/fixture/.sandcastle/kastellan.json"
  run kast tracker release eff
  assert_status 1
  case "$stderr" in *"ungated"*"already plannable"*) ;; *) fail "$stderr" ;; esac
  run kast tracker unrelease eff
  assert_status 1
  run kast tracker release
  assert_status 1
}


# --- status hold ---

make_hold_fixture() {
  make_release_fixture
  H="$R/hold/issues"
  mkdir -p "$H"
  printf '# 01: Human\n\nStatus: ready-for-human\n' > "$H/01-human.md"
  printf '# 02: Triage\n\n**Status:** Needs-Triage\n' > "$H/02-triage.md"
  printf '# 03: Info\n\nStatus: needs-info\n' > "$H/03-info.md"
  printf '# 04: Held labelled\n\nStatus: ready-for-human\nLabels: Sandcastle\n' > "$H/04-labelled.md"
  printf '# 05: Behind\n\nStatus: ready-for-agent\nBlocked by: 01\n' > "$H/05-behind.md"
  printf '# 06: Fine\n\nStatus: ready-for-agent\n' > "$H/06-fine.md"
}

test_release_skips_held_tickets_with_a_note_and_leaves_files_alone() {
  make_hold_fixture
  cp -r "$H" "$TEST_TMP/before"
  run kast tracker release hold
  assert_status 0
  case "$output" in *"skipped  .scratch/hold/issues/01-human.md  ready-for-human  held: ready-for-human"$'\n'*) ;; *) fail "human: $output" ;; esac
  case "$output" in *"skipped  .scratch/hold/issues/02-triage.md  Needs-Triage  held: Needs-Triage"$'\n'*) ;; *) fail "triage: $output" ;; esac
  case "$output" in *"skipped  .scratch/hold/issues/03-info.md  needs-info  held: needs-info"$'\n'*) ;; *) fail "info: $output" ;; esac
  case "$output" in *"skipped  .scratch/hold/issues/04-labelled.md  ready-for-human  held: ready-for-human, already released"*) ;; *) fail "labelled: $output" ;; esac
  case "$output" in *"blocked; unreleased blockers: 01"*) ;; *) fail "blocked: $output" ;; esac
  case "$output" in *"6 ticket(s): 4 skipped, 2 released"*) ;; *) fail "count: $output" ;; esac
  for f in 01-human 02-triage 03-info 04-labelled; do cmp "$H/$f.md" "$TEST_TMP/before/$f.md" || fail "$f changed"; done
  run kast tracker release hold --json
  assert_eq "skipped,skipped,skipped,skipped,already-released,already-released" "$(jq_node 't.map(x=>x.outcome).join(",")')"
}

test_release_skips_a_held_ticket_named_by_path() {
  make_hold_fixture
  run kast tracker release .scratch/hold/issues/01-human.md
  assert_status 0
  case "$output" in *"skipped  .scratch/hold/issues/01-human.md  ready-for-human  held: ready-for-human"*) ;; *) fail "$output" ;; esac
  assert_eq "0" "$(grep -c Labels "$H/01-human.md")"
}

test_release_hold_does_not_change_closed_no_type_or_unhandled_type() {
  make_hold_fixture
  printf '# 07: x\n\nStatus: done\n' > "$H/07-x.md"
  printf '# 08: y\n\nStatus: needs-info\nType: research\n' > "$H/08-y.md"
  run kast tracker release .scratch/hold/issues/07-x.md .scratch/hold/issues/08-y.md
  case "$output" in *"closed  .scratch/hold/issues/07-x.md"*) ;; *) fail "$output" ;; esac
  case "$output" in *"needs-info  type research not handled by any pipeline"*) ;; *) fail "$output" ;; esac
}

test_release_bare_does_not_count_held_tickets() {
  make_hold_fixture
  run kast tracker release
  case "$output" in *"hold  2 releasable"*) ;; *) fail "$output" ;; esac
}

test_unrelease_removes_the_label_from_a_held_ticket() {
  make_hold_fixture
  run kast tracker unrelease .scratch/hold/issues/04-labelled.md
  case "$output" in *"unreleased  .scratch/hold/issues/04-labelled.md"*) ;; *) fail "$output" ;; esac
  assert_eq "0" "$(grep -c Labels "$H/04-labelled.md")"
}

test_tracker_list_leaves_held_tickets_off_gated_and_ungated() {
  make_worklist_fixture
  printf '# 07: Held\n\nStatus: ready-for-human\nLabels: Sandcastle\n' > "$W/07-held.md"
  printf '# 08: Behind held\n\nStatus: ready-for-agent\nLabels: Sandcastle\nBlocked by: 07\n' > "$W/08-behind.md"
  run kast tracker list
  assert_eq "01-ready.md,06-docs.md" "$(ids)"
  ungated
  run kast tracker list
  case "$(ids)" in *07-held*|*08-behind*) fail "ungated: $(ids)" ;; esac
  rm "$TEST_TMP/fixture/.sandcastle/kastellan.json"
  printf '# 07: Held\n\nStatus: ready-for-agent\nLabels: Sandcastle\n' > "$W/07-held.md"
  run kast tracker list
  assert_eq "01-ready.md,06-docs.md,07-held.md" "$(ids)"
}

test_config_hold_file_array_replaces_empty_switches_off_and_bad_values_are_refused() {
  make_hold_fixture
  echo '{"tracker":{"hold":["needs-info"]}}' > "$TEST_TMP/fixture/.sandcastle/kastellan.json"
  run kast tracker release hold
  case "$output" in *"released  .scratch/hold/issues/01-human.md"*"skipped  .scratch/hold/issues/03-info.md"*) ;; *) fail "$output" ;; esac
  make_hold_fixture
  echo '{"tracker":{"hold":[]}}' > "$TEST_TMP/fixture/.sandcastle/kastellan.json"
  run kast tracker release .scratch/hold/issues/01-human.md
  case "$output" in *"released  .scratch/hold/issues/01-human.md"*) ;; *) fail "$output" ;; esac
  KASTELLAN_TRACKER_HOLD="ready-for-agent" run kast tracker release .scratch/hold/issues/06-fine.md
  case "$output" in *"skipped  .scratch/hold/issues/06-fine.md  ready-for-agent  held: ready-for-agent"*) ;; *) fail "env: $output" ;; esac
  for bad in '"x"' '[1]'; do
    echo "{\"tracker\":{\"hold\":$bad}}" > "$TEST_TMP/fixture/.sandcastle/kastellan.json"
    run kast tracker release
    assert_status 1
    case "$stderr" in *"tracker.hold must be an array of strings"*) ;; *) fail "$stderr" ;; esac
  done
}

test_config_hold_empty_array_releases_and_lists_and_env_overrides_file() {
  make_hold_fixture
  echo '{"tracker":{"hold":[]}}' > "$TEST_TMP/fixture/.sandcastle/kastellan.json"
  run kast tracker release hold
  case "$output" in *"released  .scratch/hold/issues/01-human.md"*"released  .scratch/hold/issues/03-info.md"*) ;; *) fail "$output" ;; esac
  case "$output" in *"held:"*) fail "still held: $output" ;; esac
  run kast tracker list
  case "$output" in *01-human*) ;; *) fail "list: $output" ;; esac
  echo '{"tracker":{"hold":["needs-info"]}}' > "$TEST_TMP/fixture/.sandcastle/kastellan.json"
  cfg "$TEST_TMP/fixture" 'JSON.stringify(c.tracker.hold)'
  assert_eq '["needs-info"]' "$output"
  KASTELLAN_TRACKER_HOLD="a, ,b" cfg "$TEST_TMP/fixture" 'JSON.stringify(c.tracker.hold)'
  assert_eq '["a","b"]' "$output"
  KASTELLAN_TRACKER_HOLD="" cfg "$TEST_TMP/fixture" 'JSON.stringify(c.tracker.hold)'
  assert_eq '["needs-info"]' "$output"
}
