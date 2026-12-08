# Audit writer seam: synthetic lifecycle events -> JSONL lines. No agents, no git.

# audit <js> — run JS against the writer; `a` writes to $AUDIT_LOG, `t(ms)` sets the fake clock.
audit() {
  node --import "$REPO/node_modules/tsx/dist/loader.mjs" --input-type=module -e \
    "import { createAudit } from '$REPO/.sandcastle/audit.mts'; let T = Date.UTC(2026,0,1); const t = (ms) => { T = Date.UTC(2026,0,1) + ms; }; const a = createAudit('$AUDIT_LOG', () => new Date(T)); $1"
}

# audit_lines <node expr over L (array of parsed lines)> — print the expression.
audit_lines() {
  node -e "const L=require('fs').readFileSync('$AUDIT_LOG','utf8').trim().split('\n').map(JSON.parse);console.log(String($1))"
}

test_audit_finished_agent_has_complete_record() {
  AUDIT_LOG="$TEST_TMP/a/audit.jsonl"
  audit "a.startSession({sessionId:'s1', baseCommit:'abc123'}); a.setCycle(2);
         t(1000); const id = a.start('implementer','implementer',{model:'claude-sonnet-5-5',ticket:'.scratch/x/issues/01-a.md',branch:'sandcastle/x-01'});
         t(4500); a.finish(id);"
  assert_eq "1" "$(audit_lines 'L.length')"
  assert_eq "1|s1|2026-01-01T00:00:00.000Z|2|implementer|implementer" \
    "$(audit_lines 'L[0].schemaVersion+"|"+L[0].sessionId+"|"+L[0].sessionStart+"|"+L[0].cycle+"|"+L[0].role+"|"+L[0].agent')"
  assert_eq "claude-sonnet-5-5|.scratch/x/issues/01-a.md|sandcastle/x-01|abc123" \
    "$(audit_lines 'L[0].model+"|"+L[0].ticket+"|"+L[0].branch+"|"+L[0].baseCommit')"
  assert_eq "2026-01-01T00:00:01.000Z|2026-01-01T00:00:04.500Z|3500|finished" \
    "$(audit_lines 'L[0].startedAt+"|"+L[0].endedAt+"|"+L[0].durationMs+"|"+L[0].outcome')"
}

test_audit_failed_outcome() {
  AUDIT_LOG="$TEST_TMP/a/audit.jsonl"
  audit "a.startSession({sessionId:'s1', baseCommit:'abc'}); const id = a.start('reviewer','reviewer',{}); t(10); a.fail(id);"
  assert_eq "failed" "$(audit_lines 'L[0].outcome')"
}

test_audit_planner_and_merger_have_null_ticket() {
  AUDIT_LOG="$TEST_TMP/a/audit.jsonl"
  audit "a.startSession({sessionId:'s1', baseCommit:'abc'});
         a.finish(a.start('planner','planner',{ticket:'x.md'}));
         a.finish(a.start('merger','merger',{ticket:'y.md'}));
         a.finish(a.start('reviewer','reviewer',{ticket:'z.md'}));"
  assert_eq '[null,null,"z.md"]' "$(audit_lines 'JSON.stringify(L.map(r=>r.ticket))')"
}

test_audit_appends_across_sessions() {
  AUDIT_LOG="$TEST_TMP/a/audit.jsonl"
  audit "a.startSession({sessionId:'s1', baseCommit:'abc'}); a.finish(a.start('planner','planner',{}));"
  audit "a.startSession({sessionId:'s2', baseCommit:'def'}); a.finish(a.start('planner','planner',{}));"
  assert_eq "s1,s2" "$(audit_lines 'L.map(r=>r.sessionId)')"
}

test_audit_write_failure_is_swallowed() {
  mkdir -p "$TEST_TMP/f"; : > "$TEST_TMP/f/blocker"
  AUDIT_LOG="$TEST_TMP/f/blocker/audit.jsonl" # parent is a file: writes fail
  audit "a.startSession({sessionId:'s1', baseCommit:'abc'}); a.fail(a.start('x','planner',{})); a.finish('nope');"
}
