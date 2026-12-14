# Sandcastle tab seam: synthetic lifecycle events -> recorder -> real dashboard
# server -> JSON from /api/sandcastle. Needs start_dashboard from lib/dashboard.sh.
source "$TESTS_DIR/lib/dashboard.sh"

# start_sc_dashboard — dashboard on an empty tracker, serving $SC_STATUS.
start_sc_dashboard() {
  mkdir -p "$TEST_TMP/empty/.scratch"
  KASTELLAN_PATHS_STATUS="$SC_STATUS" start_dashboard "$TEST_TMP/empty/.scratch"
}

# record <js> — run JS against the recorder; `r` is a recorder on $SC_STATUS.
record() {
  node --import "$REPO/node_modules/tsx/dist/loader.mjs" --input-type=module -e \
    "import { createRecorder } from '$REPO/kastellan/src/index.ts'; const r = createRecorder('$SC_STATUS'); $1"
}

# sc_json <node expr over d> — fetch the endpoint and print the expression.
sc_json() {
  run curl -fsS "$DASHBOARD_URL/api/sandcastle"
  assert_status 0
  printf '%s' "$output" | node -e "const d=JSON.parse(require('fs').readFileSync(0));console.log(String($1))"
}

test_sandcastle_empty_payload_when_no_status_file() {
  SC_STATUS="$TEST_TMP/none/status.json"
  start_sc_dashboard
  assert_eq "null|0" "$(sc_json 'd.session+"|"+d.agents.length')"
}

test_sandcastle_agent_lifecycle() {
  SC_STATUS="$TEST_TMP/sc/status.json"
  start_sc_dashboard
  record "r.startSession(); r.setCycle(2); const a = r.queue('planner','planner');"
  assert_eq "2|planner/planner/queued" "$(sc_json 'd.session.cycle+"|"+d.agents.map(a=>a.name+"/"+a.role+"/"+a.status)')"
  record "r.startSession(); const a = r.queue('planner','planner'); r.start(a);"
  assert_eq "planner/running" "$(sc_json 'd.agents.map(a=>a.name+"/"+a.status)')"
  record "r.startSession(); const a = r.queue('planner','planner'); r.start(a); r.finish(a);
          const b = r.queue('implementer','implementer'); r.start(b); r.fail(b);"
  assert_eq "planner/finished,implementer/failed" "$(sc_json 'd.agents.map(a=>a.name+"/"+a.status)')"
}

test_sandcastle_new_session_replaces_old() {
  SC_STATUS="$TEST_TMP/sc/status.json"
  start_sc_dashboard
  record "r.startSession(); r.queue('old','merger');"
  record "r.startSession(); r.queue('new','reviewer');"
  assert_eq "new" "$(sc_json 'd.agents.map(a=>a.name)')"
}

test_sandcastle_endpoint_is_read_only() {
  SC_STATUS="$TEST_TMP/none/status.json"
  start_sc_dashboard
  run curl -sS -o /dev/null -w '%{http_code}' -X POST "$DASHBOARD_URL/api/sandcastle"
  assert_eq 405 "$output"
}

test_sandcastle_recorder_failure_is_swallowed() {
  mkdir -p "$TEST_TMP/f"; : > "$TEST_TMP/f/blocker"
  SC_STATUS="$TEST_TMP/f/blocker/status.json" # parent is a file: writes fail
  record "r.startSession(); const a = r.queue('x','planner'); r.start(a); r.finish(a); r.fail(a);"
}

test_sandcastle_model_ticket_branch_pass_through_verbatim() {
  SC_STATUS="$TEST_TMP/sc/status.json"
  start_sc_dashboard
  record "r.startSession();
          const a = r.queue('implementer','implementer',{model:'claude-opus-5-5',ticket:'.scratch/x/issues/02-a.md',branch:'sandcastle/x-02'});
          r.queue('planner','planner',{model:'claude-fable-5'});"
  assert_eq "claude-opus-5-5|.scratch/x/issues/02-a.md|sandcastle/x-02" "$(sc_json 'd.agents[0].model+"|"+d.agents[0].ticket+"|"+d.agents[0].branch')"
  assert_eq "claude-fable-5|null|null" "$(sc_json 'd.agents[1].model+"|"+d.agents[1].ticket+"|"+d.agents[1].branch')"
}

# clocked <js> — like record, but `r` uses a fake clock: t(ms) sets the time.
clocked() {
  node --import "$REPO/node_modules/tsx/dist/loader.mjs" --input-type=module -e \
    "import { createRecorder } from '$REPO/kastellan/src/index.ts'; let T = Date.UTC(2026,0,1); const t = (ms) => { T = Date.UTC(2026,0,1) + ms; }; const r = createRecorder('$SC_STATUS', () => new Date(T)); $1"
}

test_sandcastle_heartbeat_moves_last_activity() {
  SC_STATUS="$TEST_TMP/sc/status.json"
  start_sc_dashboard
  clocked "r.startSession(); const a = r.queue('x','implementer'); r.start(a);
           t(5000); r.heartbeat(a); t(10000); r.heartbeat(a);"
  assert_eq "2026-01-01T00:00:10.000Z" "$(sc_json 'd.agents[0].lastActivityAt')"
}

test_sandcastle_heartbeat_is_throttled_but_keeps_moving() {
  SC_STATUS="$TEST_TMP/sc/status.json"
  start_sc_dashboard
  clocked "r.startSession(); const a = r.queue('x','implementer'); r.start(a);
           t(100); r.heartbeat(a);"
  assert_eq "2026-01-01T00:00:00.000Z" "$(sc_json 'd.agents[0].lastActivityAt')"
  clocked "r.startSession(); const a = r.queue('x','implementer'); r.start(a);
           t(100); r.heartbeat(a); t(2000); r.heartbeat(a);"
  assert_eq "2026-01-01T00:00:02.000Z" "$(sc_json 'd.agents[0].lastActivityAt')"
}

test_sandcastle_queued_agent_has_no_activity() {
  SC_STATUS="$TEST_TMP/sc/status.json"
  start_sc_dashboard
  clocked "r.startSession(); const a = r.queue('x','implementer'); r.heartbeat(a);"
  assert_eq "null" "$(sc_json 'd.agents[0].lastActivityAt')"
}

test_sandcastle_page_has_no_dead_flagging() {
  run grep -n -i -E "dead|stuck|wedged|stalled" "$REPO/kastellan/src/dashboard/index.html"
  assert_status 1
}

test_sandcastle_escalation_chain_links_legs() {
  SC_STATUS="$TEST_TMP/sc/status.json"
  start_sc_dashboard
  record "r.startSession(); const i={ticket:'.scratch/x/issues/04-a.md',branch:'sandcastle/x-04'};
          const a = r.queue('implementer','implementer',{...i,model:'claude-sonnet-5-5'}); r.start(a); r.fail(a);
          const b = r.queue('implementer-escalated','implementer',{...i,model:'claude-opus-5-5',escalatesFrom:a}); r.start(b);
          r.queue('reviewer','reviewer',{...i});"
  assert_eq "implementer/claude-sonnet-5-5/failed/null,implementer-escalated/claude-opus-5-5/running/implementer#1,reviewer/null/queued/null" \
    "$(sc_json 'd.agents.map(a=>a.name+"/"+a.model+"/"+a.status+"/"+a.escalatesFrom)')"
}

test_sandcastle_session_start_and_cycle_in_json() {
  SC_STATUS="$TEST_TMP/sc/status.json"
  start_sc_dashboard
  clocked "r.startSession(); r.setCycle(2, 10);"
  assert_eq "2026-01-01T00:00:00.000Z|2|10" "$(sc_json 'd.session.startedAt+"|"+d.session.cycle+"|"+d.session.maxCycles')"
}
