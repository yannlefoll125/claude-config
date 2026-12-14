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
  printf '# 01: Alt\n\nStatus: needs-info\n' > "$FIX/alt/issues/01-alt.md"
}

jq_node() { printf '%s' "$output" | node -e "const t=JSON.parse(require('fs').readFileSync(0));console.log($1)"; }

test_tracker_list_emits_open_tickets_as_json() {
  make_tracker_fixture
  run kast tracker list
  assert_status 0
  assert_eq ".scratch/alpha/issues/01-first.md|01: First|ready-for-agent|;.scratch/alpha/issues/02-second.md|02: Second|ready-for-agent|01,03;.scratch/alpha/issues/05-none.md|05: No status||;.scratch/alt/issues/01-alt.md|01: Alt|needs-info|" \
    "$(jq_node 't.map(x=>[x.id,x.title,x.status??"",x.blockedBy.join(",")].join("|")).join(";")')"
  assert_eq null "$(jq_node 'JSON.stringify(t[2].status)')"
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
  KASTELLAN_TRACKER_ROOT="$FIX/alt" run kast tracker list
  assert_status 0
  assert_eq ".scratch/alt/issues/01-alt.md" "$(jq_node 't.map(x=>x.id).join(";")')"
}

test_tracker_root_comes_from_config_file_and_env_wins() {
  make_tracker_fixture
  mkdir -p "$TEST_TMP/fixture/.sandcastle"
  echo '{"tracker":{"root":".scratch/alt"}}' > "$TEST_TMP/fixture/.sandcastle/kastellan.json"
  run kast tracker list
  assert_status 0
  assert_eq ".scratch/alt/issues/01-alt.md" "$(jq_node 't.map(x=>x.id).join(";")')"
  KASTELLAN_TRACKER_ROOT="$FIX/alpha" run kast tracker list
  assert_eq "3" "$(jq_node 't.length')"
}

test_tracker_list_omits_wontfix() {
  make_tracker_fixture
  printf '# 06: Nope\n\nStatus: wontfix\n' > "$FIX/alpha/issues/06-nope.md"
  run kast tracker list
  assert_status 0
  assert_eq "0" "$(jq_node 't.filter(x=>x.title.includes("Nope")).length')"
}

test_tracker_list_carries_normalized_effective_type() {
  make_tracker_fixture
  printf '# 07: A\n\n**Type:** Documentation\nStatus: ready-for-agent\n' > "$FIX/alpha/issues/07-a.md"
  printf '# 08: B\n\nType: documentation\nStatus: ready-for-agent\n' > "$FIX/alpha/issues/08-b.md"
  printf '# 09: C\n\nType:  DOCUMENTATION \nStatus: ready-for-agent\n' > "$FIX/alpha/issues/09-c.md"
  run kast tracker list
  assert_status 0
  assert_eq "task|documentation|documentation|documentation" "$(jq_node '[t[0],t[3],t[4],t[5]].map(x=>x.type).join("|")')"
}

test_tracker_untyped_default_comes_from_config_and_empty_means_no_type() {
  make_tracker_fixture
  mkdir -p "$TEST_TMP/fixture/.sandcastle"
  echo '{"tracker":{"untyped":"chore"}}' > "$TEST_TMP/fixture/.sandcastle/kastellan.json"
  run kast tracker list
  assert_eq "chore" "$(jq_node 't[0].type')"
  echo '{"tracker":{"untyped":""}}' > "$TEST_TMP/fixture/.sandcastle/kastellan.json"
  run kast tracker list
  assert_eq "null" "$(jq_node 'JSON.stringify(t[0].type)')"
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
  assert_eq '{"tracker":{"kind":"local-md","root":".scratch","untyped":"task"},"recorder":true,"audit":{"enabled":true,"commit":true},"dashboard":{"port":4173},"paths":{"status":".sandcastle/status.json","audit":".sandcastle/audit.jsonl","logs":".sandcastle/logs"}}' "$output"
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
  KASTELLAN_DASHBOARD_PORT=1234 KASTELLAN_RECORDER=false KASTELLAN_TRACKER_ROOT=y KASTELLAN_TRACKER_KIND=k KASTELLAN_TRACKER_UNTYPED=u \
  KASTELLAN_AUDIT_ENABLED=0 KASTELLAN_AUDIT_COMMIT=off KASTELLAN_PATHS_STATUS=s KASTELLAN_PATHS_AUDIT=a KASTELLAN_PATHS_LOGS=l \
    cfg "$TEST_TMP/c3" 'JSON.stringify(c)'
  assert_eq '{"tracker":{"kind":"k","root":"y","untyped":"u"},"recorder":false,"audit":{"enabled":false,"commit":false},"dashboard":{"port":1234},"paths":{"status":"s","audit":"a","logs":"l"}}' "$output"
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
