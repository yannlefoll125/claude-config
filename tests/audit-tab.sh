# Audit tab seam: real audit writer -> JSONL -> real dashboard server -> JSON from /api/audit.
source "$TESTS_DIR/lib/dashboard.sh"

start_audit_dashboard() {
  mkdir -p "$TEST_TMP/empty/.scratch"
  KASTELLAN_PATHS_AUDIT="$AUDIT_LOG" start_dashboard "$TEST_TMP/empty/.scratch"
}

audit() {
  node --import "$REPO/node_modules/tsx/dist/loader.mjs" --input-type=module -e \
    "import { createAudit } from '$REPO/kastellan/src/index.ts'; let T = Date.UTC(2026,0,1); const t = (ms) => { T = Date.UTC(2026,0,1) + ms; }; const a = createAudit('$AUDIT_LOG', () => new Date(T)); $1"
}

# audit_json <node expr over d> — fetch the endpoint and print the expression.
audit_json() {
  run curl -fsS "$DASHBOARD_URL/api/audit"
  assert_status 0
  printf '%s' "$output" | node -e "const d=JSON.parse(require('fs').readFileSync(0));console.log(String($1))"
}

AR1='{"type":"result","session_id":"c1","version":"2.1.9","total_cost_usd":0.5,"usage":{"input_tokens":10,"output_tokens":20,"cache_read_input_tokens":30,"cache_creation_input_tokens":40},"modelUsage":{"claude-sonnet-5-5":{"inputTokens":10,"outputTokens":20,"cacheReadInputTokens":30,"cacheCreationInputTokens":40}}}'

test_audit_tab_serves_records_verbatim_in_order() {
  AUDIT_LOG="$TEST_TMP/a/audit.jsonl"; export AR1
  audit "a.startSession({sessionId:'s1', baseCommit:'abc', variant:'v1'});
         t(0); const f = a.start('implementer','implementer',{model:'fast',ticket:'.scratch/x/issues/01-a.md'});
         a.raw(f, process.env.AR1); t(100); a.finish(f,[{sessionId:'c1',sessionFilePath:'/t/c1.jsonl'}],{outcome:'failed'});
         t(200); const e = a.start('implementer-escalated','implementer',{model:'big',ticket:'.scratch/x/issues/01-a.md',escalatesFrom:f});
         t(900); a.finish(e,[{sessionId:'c2'}]);
         a.finish(a.start('planner','planner',{}));"
  start_audit_dashboard
  assert_eq "implementer,implementer-escalated,planner" "$(audit_json 'd.records.map(r=>r.agent)')"
  assert_eq "s1|v1|failed|10,20,30,40" "$(audit_json 'd.records[0].sessionId+"|"+d.records[0].variant+"|"+d.records[0].outcome+"|"+Object.values(d.records[0].tokens)')"
  assert_eq "0.5|claude-code-reported-estimate|c1:/t/c1.jsonl" "$(audit_json 'd.records[0].estimatedCost.usd+"|"+d.records[0].estimatedCost.basis+"|"+d.records[0].iterations.map(p=>p.sessionId+":"+p.transcriptPath)')"
  assert_eq "true|null" "$(audit_json '(d.records[1].escalatesFrom===d.records[0].recordId)+"|"+d.records[2].ticket')"
}

test_audit_tab_distinguishes_sessions() {
  AUDIT_LOG="$TEST_TMP/a/audit.jsonl"
  audit "a.startSession({sessionId:'s1', baseCommit:'abc'}); a.finish(a.start('planner','planner',{}));"
  audit "a.startSession({sessionId:'s2', baseCommit:'def'}); a.finish(a.start('planner','planner',{}));"
  start_audit_dashboard
  assert_eq "s1,s2" "$(audit_json 'd.records.map(r=>r.sessionId)')"
}

test_audit_tab_skips_malformed_lines() {
  AUDIT_LOG="$TEST_TMP/a/audit.jsonl"
  audit "a.startSession({sessionId:'s1', baseCommit:'abc'}); a.finish(a.start('planner','planner',{}));"
  printf 'not json\n{"truncated":\n' >> "$AUDIT_LOG"
  audit "a.startSession({sessionId:'s2', baseCommit:'def'}); a.finish(a.start('merger','merger',{}));"
  start_audit_dashboard
  assert_eq "planner,merger" "$(audit_json 'd.records.map(r=>r.agent)')"
}

test_audit_tab_missing_file_is_empty_list() {
  AUDIT_LOG="$TEST_TMP/none/audit.jsonl"
  start_audit_dashboard
  assert_eq "0" "$(audit_json 'd.records.length')"
}

test_audit_tab_endpoint_is_read_only() {
  AUDIT_LOG="$TEST_TMP/none/audit.jsonl"
  start_audit_dashboard
  run curl -sS -o /dev/null -w '%{http_code}' -X POST "$DASHBOARD_URL/api/audit"
  assert_eq 405 "$output"
}

test_audit_tab_page_has_tab_button() {
  run grep -c 'Audit Records' "$REPO/kastellan/src/dashboard/index.html"
  assert_status 0
}

test_audit_tab_card_title_uses_fixed_columns() {
  run grep -c 'grid-template-columns' "$REPO/kastellan/src/dashboard/index.html"
  assert_status 0
}
