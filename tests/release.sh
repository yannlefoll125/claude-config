# The kastellan release script, driven through its command line in a fixture project: a git repo
# with a tiny dependency-free package, release notes, a releases/ dir holding the current
# version's tarball, and a root manifest that pins it and carries its own test script.
# The fixture's gate never calls this repo's suite and no test runs a release against this repo.

RELEASE="$REPO/kastellan/scripts/release.mjs"

make_release_fixture() {
  FX="$TEST_TMP/fx"
  mkdir -p "$FX/kastellan/src/prompts" "$FX/releases"
  export npm_config_offline=true npm_config_audit=false npm_config_fund=false npm_config_update_notifier=false
  cd "$FX"
  git init -q
  git config user.email fx@example.com
  git config user.name Fx
  printf 'node_modules/\n.test-reports/\n' > .gitignore
  cat > kastellan/package.json <<'J'
{
  "name": "@fx/pkg",
  "version": "0.1.0",
  "files": ["src", "RELEASE-NOTES.md"],
  "bin": { "fxpkg": "./src/cli.js" }
}
J
  printf '#!/usr/bin/env node\nprocess.exit(process.env.FX_SMOKE_FAIL ? 3 : 0);\n' > kastellan/src/cli.js
  chmod +x kastellan/src/cli.js
  echo 'prompt' > kastellan/src/prompts/a-prompt.md
  printf '# Release notes\n\nIntro.\n\n## 0.1.0\n\nFirst.\n' > kastellan/RELEASE-NOTES.md
  (cd kastellan && npm pack --pack-destination ../releases >/dev/null)
  cat > package.json <<'J'
{
  "name": "fx-root",
  "private": true,
  "scripts": { "test": "node -e \"if(process.env.GATE_MARK)require('fs').appendFileSync(process.env.GATE_MARK,'x');if(process.env.GATE_TOUCH)require('fs').writeFileSync(process.env.GATE_TOUCH,'x');process.exit(process.env.GATE_RED?1:0)\"" },
  "dependencies": { "@fx/pkg": "file:releases/fx-pkg-0.1.0.tgz" }
}
J
  npm install >/dev/null 2>&1
  git add -A
  git commit -qm init
}

version_of() { node -e 'console.log(require(process.argv[1]).version)' "$FX/kastellan/package.json"; }
assert_clean_tree() { [ -z "$(git -C "$FX" status --porcelain)" ] || fail "tree is dirty: $(git -C "$FX" status --porcelain)"; }

release() { (cd "$FX" && node "$RELEASE" "$@"); }

test_release_default_level_is_minor_and_cuts_and_pins() {
  make_release_fixture
  run release
  assert_status 0
  assert_eq 0.2.0 "$(version_of)"
  [ -f "$FX/releases/fx-pkg-0.2.0.tgz" ] || fail "new tarball missing"
  [ -f "$FX/releases/fx-pkg-0.1.0.tgz" ] || fail "earlier tarball removed"
  grep -q 'file:releases/fx-pkg-0.2.0.tgz' "$FX/package.json" || fail "pin not moved"
  grep -q 'fx-pkg-0.2.0.tgz' "$FX/package-lock.json" || fail "lockfile not moved"
  case "$output" in *"0.2.0"*"releases/fx-pkg-0.2.0.tgz"*"release 0.2.0"*) ;; *) fail "report incomplete: $output";; esac
}

test_release_patch_and_major_levels() {
  make_release_fixture
  run release patch
  assert_status 0
  assert_eq 0.1.1 "$(version_of)"
  git -C "$FX" checkout -q HEAD -- . && git -C "$FX" clean -qfd releases && (cd "$FX" && npm install >/dev/null 2>&1)
  run release major
  assert_status 0
  assert_eq 1.0.0 "$(version_of)"
}

test_release_makes_no_commit() {
  make_release_fixture
  local before; before="$(git -C "$FX" rev-parse HEAD)"
  run release
  assert_status 0
  assert_eq "$before" "$(git -C "$FX" rev-parse HEAD)" HEAD
  assert_eq 1 "$(git -C "$FX" rev-list --count HEAD)" commits
  assert_eq "" "$(git -C "$FX" tag)" tags
}

test_release_names_the_publish_step_after_the_commit() {
  make_release_fixture
  run release
  assert_status 0
  case "$output" in *"npm run kastellan:publish"*) ;; *) fail "publish step not named: $output";; esac
  case "$output" in *"npm publish"*) fail "release names a bare npm publish";; esac
}

test_release_unknown_level_stops_with_usage_and_exit_2() {
  make_release_fixture
  run release bogus
  assert_status 2
  case "$stderr" in *usage*) ;; *) fail "no usage: $stderr";; esac
  assert_clean_tree
}

test_release_refuses_a_dirty_tree_naming_the_paths() {
  make_release_fixture
  echo x > "$FX/stray.txt"
  run release
  assert_status 1
  case "$stderr" in *stray.txt*) ;; *) fail "dirty path not named: $stderr";; esac
  assert_eq 0.1.0 "$(version_of)"
  [ ! -f "$FX/releases/fx-pkg-0.2.0.tgz" ] || fail "tarball written"
}

test_release_red_gate_changes_nothing() {
  make_release_fixture
  GATE_RED=1 run release
  [ "$status" -ne 0 ] || fail "expected non-zero"
  assert_clean_tree
  assert_eq 0.1.0 "$(version_of)"
  [ ! -f "$FX/releases/fx-pkg-0.2.0.tgz" ] || fail "tarball written"
}

test_release_renames_the_unreleased_section() {
  make_release_fixture
  printf '# Release notes\n\nIntro.\n\n## Unreleased\n\nBroke a thing.\n\n## 0.1.0\n\nFirst.\n' > "$FX/kastellan/RELEASE-NOTES.md"
  git -C "$FX" commit -qam notes
  run release
  assert_status 0
  grep -q '^## 0.2.0$' "$FX/kastellan/RELEASE-NOTES.md" || fail "no version heading"
  ! grep -q Unreleased "$FX/kastellan/RELEASE-NOTES.md" || fail "Unreleased left"
  tar -xzOf "$FX/releases/fx-pkg-0.2.0.tgz" package/RELEASE-NOTES.md | grep -q '^## 0.2.0$' || fail "tarball notes lack heading"
  case "$stderr" in *warning*) fail "unexpected warning";; esac
}

test_release_without_unreleased_adds_a_section_and_warns() {
  make_release_fixture
  run release
  assert_status 0
  case "$stderr" in *warning*Unreleased*) ;; *) fail "no warning: $stderr";; esac
  local notes="$FX/kastellan/RELEASE-NOTES.md"
  grep -q '^## 0.2.0$' "$notes" || fail "no version heading"
  grep -q 'Nothing was recorded' "$notes" || fail "no placeholder text"
  local new old
  new="$(grep -n '^## 0.2.0$' "$notes" | cut -d: -f1)"; old="$(grep -n '^## 0.1.0$' "$notes" | cut -d: -f1)"
  [ "$new" -lt "$old" ] || fail "new section not above the previous release"
}

test_release_failure_after_the_bump_restores_everything() {
  make_release_fixture
  FX_SMOKE_FAIL=1 run release
  [ "$status" -ne 0 ] || fail "expected non-zero"
  case "$stderr" in *verify*) ;; *) fail "step not named: $stderr";; esac
  assert_clean_tree
  assert_eq 0.1.0 "$(version_of)"
  [ ! -f "$FX/releases/fx-pkg-0.2.0.tgz" ] || fail "new tarball left"
  grep -q '0.1.0' "$FX/node_modules/@fx/pkg/package.json" || fail "installed package not restored"
}

# Refusals: message, exit code, suite not run (marker), tree unchanged.
refusal_check() { # <message fragment>
  [ "$status" -eq 1 ] || fail "expected exit 1, got $status"
  case "$stderr" in *"$1"*) ;; *) fail "message lacks '$1': $stderr";; esac
  [ ! -e "$TEST_TMP/gate-ran" ] || fail "the suite ran"
  assert_clean_tree
  assert_eq 0.1.0 "$(version_of)"
  [ ! -f "$FX/releases/fx-pkg-0.2.0.tgz" ] || fail "tarball written"
}

test_release_refuses_with_a_linked_worktree() {
  make_release_fixture
  git -C "$FX" worktree add -q "$TEST_TMP/wt" -b wt
  GATE_MARK="$TEST_TMP/gate-ran" run release
  refusal_check "worktree prune"
}

test_release_refuses_when_source_and_pinned_versions_differ() {
  make_release_fixture
  (cd "$FX/kastellan" && npm version 0.1.5 --no-git-tag-version >/dev/null)
  git -C "$FX" commit -qam bump
  GATE_MARK="$TEST_TMP/gate-ran" run release
  [ "$status" -eq 1 ] || fail "expected exit 1"
  case "$stderr" in *0.1.5*0.1.0*) ;; *) fail "versions not named: $stderr";; esac
  [ ! -e "$TEST_TMP/gate-ran" ] || fail "the suite ran"
  assert_clean_tree
}

test_release_refuses_when_the_target_tarball_exists() {
  make_release_fixture
  echo keep > "$FX/releases/fx-pkg-0.2.0.tgz"
  git -C "$FX" add -A && git -C "$FX" commit -qm stray
  GATE_MARK="$TEST_TMP/gate-ran" run release
  [ "$status" -eq 1 ] || fail "expected exit 1"
  case "$stderr" in *fx-pkg-0.2.0.tgz*"never overwritten"*) ;; *) fail "message: $stderr";; esac
  [ ! -e "$TEST_TMP/gate-ran" ] || fail "the suite ran"
  assert_eq keep "$(cat "$FX/releases/fx-pkg-0.2.0.tgz")"
  assert_clean_tree
}

test_release_repairs_a_stale_install_before_the_suite_runs() {
  make_release_fixture
  rm -rf "$FX/node_modules/@fx"
  echo x > "$FX/node_modules/stray"
  release_marked
  assert_status 0
  [ -e "$TEST_TMP/gate-ran" ] || fail "the suite did not run"
  [ ! -e "$FX/node_modules/stray" ] || fail "npm ci did not run"
  case "$output" in *"npm ci"*) ;; *) fail "npm ci not announced: $output";; esac
  assert_eq 0.2.0 "$(version_of)"
}

test_release_with_a_reused_gate_runs_no_npm_ci_and_ignores_a_stale_install() {
  make_release_fixture
  put_record
  rm -rf "$FX/node_modules/@fx"
  local real; real="$(command -v npm)"
  mkdir -p "$TEST_TMP/bin"
  printf '#!/bin/sh\necho "$1" >> "%s/npm-calls"\nexec "%s" "$@"\n' "$TEST_TMP" "$real" > "$TEST_TMP/bin/npm"
  chmod +x "$TEST_TMP/bin/npm"
  PATH="$TEST_TMP/bin:$PATH" release_marked
  gate_reuse_check reused
  ! grep -qx ci "$TEST_TMP/npm-calls" || fail "npm ci ran"
  assert_eq 0.2.0 "$(version_of)"
}

test_release_refuses_when_npm_ci_fails() {
  make_release_fixture
  (cd "$FX" && node -e 'const p=require("./package.json");p.dependencies.nope="1.0.0";require("fs").writeFileSync("package.json",JSON.stringify(p,null,2))')
  git -C "$FX" commit -qam outofsync
  GATE_MARK="$TEST_TMP/gate-ran" run release
  refusal_check "npm ci"
}

test_release_rollback_reinstalls_with_npm_ci() {
  make_release_fixture
  put_record
  echo x > "$FX/node_modules/stray"
  FX_SMOKE_FAIL=1 run release
  [ "$status" -ne 0 ] || fail "expected non-zero"
  [ ! -e "$FX/node_modules/stray" ] || fail "rollback did not run npm ci"
  grep -q '0.1.0' "$FX/node_modules/@fx/pkg/package.json" || fail "installed package not restored"
  assert_clean_tree
}

test_release_refuses_when_the_source_moves_during_the_gate() {
  make_release_fixture
  GATE_TOUCH="$FX/kastellan/src/moved.js" run release
  [ "$status" -eq 1 ] || fail "expected exit 1"
  case "$stderr" in *"moved while the gate ran"*) ;; *) fail "message: $stderr";; esac
  assert_eq 0.1.0 "$(version_of)"
  [ ! -f "$FX/releases/fx-pkg-0.2.0.tgz" ] || fail "tarball written"
}

# Gate reuse: records go in the fixture's history file; the mark tells a rerun from a reuse.
put_record() { # <jq-ish overrides as JS object literal>
  local head; head="$(git -C "$FX" rev-parse HEAD)"
  mkdir -p "$FX/.test-reports"
  node -e 'const h=process.argv[1];const r=Object.assign({schemaVersion:1,startCommit:h,endCommit:h,startClean:true,endClean:true,filter:"",passed:5,failed:0,failedNames:[],startedAt:"2026-12-14T10:00:00Z",endedAt:"2026-12-14T10:01:00Z"},eval("("+process.argv[2]+")"));console.log(JSON.stringify(r))' "$head" "${1:-{\}}" >> "$FX/.test-reports/history.jsonl"
}
gate_reuse_check() { # <expect: reused|ran>
  assert_status 0
  if [ "$1" = reused ]; then
    [ ! -e "$TEST_TMP/gate-ran" ] || fail "the suite ran"
    case "$output$stderr" in *"gate: reused"*) ;; *) fail "no reuse message: $output";; esac
  else
    [ -e "$TEST_TMP/gate-ran" ] || fail "the suite did not run"
    case "$output$stderr" in *"gate: reused"*) fail "claimed reuse";; esac
  fi
}
release_marked() { GATE_MARK="$TEST_TMP/gate-ran" run release; }

test_release_reuses_a_qualifying_report_and_names_commit_and_time() {
  make_release_fixture
  put_record '{endedAt:"2026-12-14T09:00:00Z"}'
  put_record '{endedAt:"2026-12-14T11:22:33Z"}'
  put_record '{endedAt:"2026-12-14T10:00:00Z"}'
  release_marked
  gate_reuse_check reused
  case "$output" in *"$(git -C "$FX" rev-parse --short HEAD)"*"2026-12-14T11:22:33Z"*) ;; *) fail "commit/newest time not named: $output";; esac
  assert_eq 0.2.0 "$(version_of)"
}

test_release_reuse_skips_unreadable_lines_beside_a_good_record() {
  make_release_fixture
  mkdir -p "$FX/.test-reports"; printf 'garbage{\n' > "$FX/.test-reports/history.jsonl"
  put_record
  printf 'more garbage\n' >> "$FX/.test-reports/history.jsonl"
  release_marked
  gate_reuse_check reused
}

# One case per way of not qualifying: the suite must run.
assert_rerun_with() { # <record overrides>
  make_release_fixture
  put_record "$1"
  release_marked
  gate_reuse_check ran
}
test_release_reruns_when_the_record_is_of_another_commit() { assert_rerun_with '{startCommit:"abc",endCommit:"abc"}'; }
test_release_reruns_when_the_record_has_a_filter() { assert_rerun_with '{filter:"release"}'; }
test_release_reruns_when_the_record_has_a_failure() { assert_rerun_with '{failed:1,failedNames:["a b"]}'; }
test_release_reruns_when_the_record_has_zero_passed() { assert_rerun_with '{passed:0}'; }
test_release_reruns_when_the_record_tree_was_dirty_at_the_start() { assert_rerun_with '{startClean:false}'; }
test_release_reruns_when_the_record_tree_was_dirty_at_the_end() { assert_rerun_with '{endClean:false}'; }
test_release_reruns_when_the_record_start_and_end_commits_differ() { assert_rerun_with '{startCommit:"abc"}'; }

test_release_reruns_without_a_history_file() {
  make_release_fixture
  release_marked
  gate_reuse_check ran
}

test_release_reruns_when_the_only_line_is_unreadable() {
  make_release_fixture
  mkdir -p "$FX/.test-reports"; printf 'not json\n' > "$FX/.test-reports/history.jsonl"
  release_marked
  gate_reuse_check ran
}

test_release_a_later_commit_invalidates_earlier_reports() {
  make_release_fixture
  put_record
  echo x > "$FX/tracker.md"; git -C "$FX" add -A; git -C "$FX" commit -qm tracker
  release_marked
  gate_reuse_check ran
}

# Checked against this repo's own files, without running a release.
test_repo_test_script_runs_the_suite_runner() {
  run node -e 'process.exit(require(process.argv[1]).scripts.test === "tests/run" ? 0 : 1)' "$REPO/package.json"
  assert_status 0
}

test_repo_has_the_release_entry_and_not_the_old_pack_entry() {
  run node -e 'const s=require(process.argv[1]).scripts;process.exit(s["kastellan:release"]&&!s["kastellan:pack"]&&s["kastellan:pack:snapshot"]?0:1)' "$REPO/package.json"
  assert_status 0
}

test_release_script_is_not_in_the_packed_file_list() {
  run bash -c 'cd "$1/kastellan" && npm pack --dry-run --json 2>/dev/null' _ "$REPO"
  assert_status 0
  case "$output" in *release.mjs*) fail "release.mjs is packed";; esac
}

# Gate elsewhere: the fixture gets a tests/run that stands in for the suite runner; it leaves a
# report line in the history of the tree it runs in, like the real runner.
make_elsewhere_gate_fixture() {
  make_release_fixture
  RUNDIR="$TEST_TMP/rundir"
  mkdir -p "$FX/tests"
  cat > "$FX/tests/run" <<'S'
#!/usr/bin/env bash
h="$(git rev-parse HEAD)"
code=0; failed=0
[ -n "${GATE_RED:-}" ] && { code=1; failed=1; }
[ -n "${GATE_MARK:-}" ] && echo x >> "$GATE_MARK"
mkdir -p .test-reports
printf '{"schemaVersion":1,"startCommit":"%s","endCommit":"%s","startClean":true,"endClean":true,"filter":"","passed":5,"failed":%s,"failedNames":[],"startedAt":"2026-12-16T10:00:00Z","endedAt":"2026-12-16T10:01:00Z"}\n' "$h" "$h" "$failed" >> .test-reports/history.jsonl
exit $code
S
  chmod +x "$FX/tests/run"
  git -C "$FX" add -A && git -C "$FX" commit -qm gate-run
}
release_elsewhere() { KASTELLAN_RUN_DIR="$RUNDIR" GATE_MARK="$TEST_TMP/gate-ran" run release "$@"; }

test_release_with_a_run_dir_runs_the_suite_elsewhere_and_installs_nothing_here() {
  make_elsewhere_gate_fixture
  local real; real="$(command -v npm)"
  mkdir -p "$TEST_TMP/bin"
  printf '#!/bin/sh\necho "$1 $PWD" >> "%s/npm-calls"\nexec "%s" "$@"\n' "$TEST_TMP" "$real" > "$TEST_TMP/bin/npm"
  chmod +x "$TEST_TMP/bin/npm"
  PATH="$TEST_TMP/bin:$PATH" release_elsewhere
  assert_status 0
  ! grep -qx "ci $FX" "$TEST_TMP/npm-calls" || fail "npm ci ran in the main repo"
  case "$output" in *"suite elsewhere"*"$RUNDIR"*) ;; *) fail "not announced: $output";; esac
  [ -e "$TEST_TMP/gate-ran" ] || fail "the suite did not run"
  [ ! -e "$FX/.test-reports/history.jsonl" ] || ! grep -q '"failed":1' "$FX/.test-reports/history.jsonl" || fail "bad history"
  grep -q "\"runDir\":\"$RUNDIR\"" "$FX/.test-reports/history.jsonl" || fail "report not imported"
  assert_eq 0.2.0 "$(version_of)"
}

test_release_reuses_an_imported_report_and_says_where_it_ran() {
  make_elsewhere_gate_fixture
  release_elsewhere
  assert_status 0
  git -C "$FX" checkout -q HEAD -- . && git -C "$FX" clean -qfd releases && (cd "$FX" && npm install >/dev/null 2>&1)
  rm -f "$TEST_TMP/gate-ran"
  release_elsewhere
  gate_reuse_check reused
  case "$output" in *"in $RUNDIR"*) ;; *) fail "no run dir in message: $output";; esac
}

test_release_reuse_message_without_run_dir_field_is_unchanged() {
  make_release_fixture
  put_record
  release_marked
  case "$output" in *"test run of "*) ;; *) fail "message: $output";; esac
}

test_release_refuses_when_the_suite_fails_elsewhere() {
  make_elsewhere_gate_fixture
  GATE_RED=1 release_elsewhere
  [ "$status" -eq 1 ] || fail "expected exit 1, got $status"
  case "$stderr" in *"suite failed"*) ;; *) fail "message: $stderr";; esac
  assert_eq 0.1.0 "$(version_of)"
  assert_clean_tree
}

test_release_refuses_when_the_run_copy_cannot_be_used() {
  make_elsewhere_gate_fixture
  mkdir -p "$RUNDIR" && echo x > "$RUNDIR/.kastellan-run.lock" 2>/dev/null || true
  git -C "$FX" checkout -q --detach
  release_elsewhere
  [ "$status" -eq 1 ] || fail "expected exit 1, got $status"
  case "$stderr" in *"run copy could not be used"*"Take away the run-directory setting"*) ;; *) fail "message: $stderr";; esac
  [ ! -e "$TEST_TMP/gate-ran" ] || fail "suite ran"
  assert_clean_tree
}
