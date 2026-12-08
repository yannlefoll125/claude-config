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

R1='{"type":"result","session_id":"c1","version":"2.1.9","total_cost_usd":0.5,"usage":{"input_tokens":10,"output_tokens":20,"cache_read_input_tokens":30,"cache_creation_input_tokens":40},"modelUsage":{"claude-sonnet-5-5":{"inputTokens":10,"outputTokens":20,"cacheReadInputTokens":30,"cacheCreationInputTokens":40}}}'
R2='{"type":"result","session_id":"c2","version":"2.1.9","total_cost_usd":0.25,"usage":{"input_tokens":1,"output_tokens":2,"cache_read_input_tokens":3,"cache_creation_input_tokens":4},"modelUsage":{"claude-sonnet-5-5":{"inputTokens":1,"outputTokens":2,"cacheReadInputTokens":3,"cacheCreationInputTokens":4},"claude-haiku-5-5":{"inputTokens":5,"outputTokens":6,"cacheReadInputTokens":7,"cacheCreationInputTokens":8}}}'

test_audit_sums_tokens_cost_version_and_pointers() {
  AUDIT_LOG="$TEST_TMP/a/audit.jsonl"
  export R1 R2
  audit "a.startSession({sessionId:'s1', baseCommit:'abc'}); const id = a.start('implementer','implementer',{});
         a.raw(id,'not json'); a.raw(id,'{\"type\":\"assistant\"}'); a.raw(id, process.env.R1); a.raw(id, process.env.R2);
         a.finish(id,[{sessionId:'c2',sessionFilePath:'/t/c2.jsonl'},{sessionId:'c1',sessionFilePath:'/t/c1.jsonl'}]);"
  assert_eq "11,22,33,44" "$(audit_lines 'Object.values(L[0].tokens)')"
  assert_eq '{"claude-sonnet-5-5":[11,22,33,44],"claude-haiku-5-5":[5,6,7,8]}' \
    "$(audit_lines 'JSON.stringify(Object.fromEntries(Object.entries(L[0].tokensByModel).map(([k,v])=>[k,Object.values(v)])))')"
  assert_eq "0.75|claude-code-reported-estimate|2.1.9" "$(audit_lines 'L[0].estimatedCost.usd+"|"+L[0].estimatedCost.basis+"|"+L[0].claudeCodeVersion')"
  assert_eq "c1:/t/c1.jsonl,c2:/t/c2.jsonl" "$(audit_lines 'L[0].iterations.map(p=>p.sessionId+":"+p.transcriptPath)')"
}

test_audit_missing_or_malformed_result_degrades() {
  AUDIT_LOG="$TEST_TMP/a/audit.jsonl"
  audit "a.startSession({sessionId:'s1', baseCommit:'abc'}); const id = a.start('x','reviewer',{});
         a.raw(id,'{\"type\":\"result\",\"usage\":5,\"modelUsage\":[1],\"total_cost_usd\":\"x\"}'); a.raw('nope','{\"type\":\"result\"}'); a.raw(id,'{\"type\":\"result\"'); a.finish(id);"
  assert_eq "finished|undefined|undefined" "$(audit_lines 'L[0].outcome+"|"+L[0].estimatedCost+"|"+L[0].tokensByModel')"
}

test_audit_escalation_pair_is_linked() {
  AUDIT_LOG="$TEST_TMP/a/audit.jsonl"
  export R1 R2
  audit "a.startSession({sessionId:'s1', baseCommit:'abc'});
         t(0); const f = a.start('implementer','implementer',{model:'fast',ticket:'x.md'});
         a.raw(f, process.env.R1); t(100); a.finish(f,[{sessionId:'c1'}],{outcome:'failed'});
         t(200); const e = a.start('implementer-escalated','implementer',{model:'big',ticket:'x.md',escalatesFrom:f});
         a.raw(e, process.env.R2); t(900); a.finish(e,[{sessionId:'c2'}]);"
  assert_eq "failed|finished" "$(audit_lines 'L[0].outcome+"|"+L[1].outcome')"
  assert_eq "null|$(audit_lines 'L[0].recordId')" "$(audit_lines 'L[0].escalatesFrom+"|"+L[1].escalatesFrom')"
  assert_eq "fast|big|100|700|10|1" "$(audit_lines 'L[0].model+"|"+L[1].model+"|"+L[0].durationMs+"|"+L[1].durationMs+"|"+L[0].tokens.input+"|"+L[1].tokens.input')"
}

test_audit_completion_signal_and_iterations() {
  AUDIT_LOG="$TEST_TMP/a/audit.jsonl"
  audit "a.startSession({sessionId:'s1', baseCommit:'abc'});
         a.finish(a.start('i','implementer',{}),[{sessionId:'a'},{sessionId:'b'},{sessionId:'c'}],{completionSignal:'<promise>COMPLETE</promise>'});
         a.finish(a.start('i','implementer',{}),[{sessionId:'a'}],{});
         a.fail(a.start('i','implementer',{}));"
  assert_eq "signaled:3,exhausted:1,undefined:undefined" \
    "$(audit_lines 'L.map(r=>r.completion+":"+r.innerIterations)')"
}

test_audit_commits_and_lines_changed() {
  AUDIT_LOG="$TEST_TMP/a/audit.jsonl"
  audit "a.startSession({sessionId:'s1', baseCommit:'abc'});
         a.finish(a.start('i','implementer',{}),[],{commits:['aaa','bbb']});
         a.finish(a.start('r','reviewer',{}),[],{commits:['ccc'],linesChanged:42});
         a.finish(a.start('r','reviewer',{}),[],{commits:[],linesChanged:0});
         a.finish(a.start('i','implementer',{}),[],{linesChanged:9});"
  assert_eq '[["aaa","bbb"],["ccc"],[],null]' "$(audit_lines 'JSON.stringify(L.map(r=>r.commits??null))')"
  assert_eq ',42,0,' "$(audit_lines 'L.map(r=>r.linesChanged)')"
}

test_audit_variant_label_passes_through_or_is_absent() {
  AUDIT_LOG="$TEST_TMP/a/audit.jsonl"
  audit "a.startSession({sessionId:'s1', baseCommit:'abc', variant:'opus-reviewer'}); a.finish(a.start('p','planner',{})); a.finish(a.start('r','reviewer',{}));"
  audit "a.startSession({sessionId:'s2', baseCommit:'abc'}); a.finish(a.start('p','planner',{}));"
  assert_eq "opus-reviewer,opus-reviewer," "$(audit_lines 'L.map(r=>r.variant)')"
  assert_eq "false" "$(audit_lines '"variant" in L[2]')"
}

# guard <js> — run JS against the git helpers in the scratch repo $G.
guard() {
  node --import "$REPO/node_modules/tsx/dist/loader.mjs" --input-type=module -e \
    "import { guardDirtyTree, commitAuditLog } from '$REPO/.sandcastle/audit-git.mts'; $1"
}

new_scratch_repo() {
  G="$TEST_TMP/g"; mkdir -p "$G/.sandcastle"
  git -C "$G" init -q; git -C "$G" config user.email t@t; git -C "$G" config user.name t
  echo x > "$G/a"; echo '{}' > "$G/.sandcastle/audit.jsonl"
  git -C "$G" add -A; git -C "$G" commit -qm init
}

test_guard_commits_leftover_audit_log_alone() {
  new_scratch_repo
  echo '{"n":1}' >> "$G/.sandcastle/audit.jsonl"
  assert_eq "" "$(guard "console.log(guardDirtyTree('$G'))")"
  assert_eq "" "$(git -C "$G" status --porcelain)"
  assert_eq "2" "$(git -C "$G" rev-list --count HEAD)"
}

test_guard_refuses_other_dirt_even_with_audit_log() {
  new_scratch_repo
  echo '{"n":1}' >> "$G/.sandcastle/audit.jsonl"; echo y >> "$G/a"
  assert_eq "2" "$(guard "console.log(guardDirtyTree('$G').split('\n').length)")"
  assert_eq "1" "$(git -C "$G" rev-list --count HEAD)"
}

test_commit_audit_log_noop_when_clean_and_commits_when_dirty() {
  new_scratch_repo
  assert_eq "false" "$(guard "console.log(commitAuditLog('$G'))")"
  echo '{"n":1}' >> "$G/.sandcastle/audit.jsonl"
  assert_eq "true" "$(guard "console.log(commitAuditLog('$G'))")"
  assert_eq "" "$(git -C "$G" status --porcelain)"
}
