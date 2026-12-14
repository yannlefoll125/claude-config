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
  printf 'node_modules/\n' > .gitignore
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

test_release_refuses_when_installed_packages_do_not_match_the_lockfile() {
  make_release_fixture
  rm -rf "$FX/node_modules/@fx"
  GATE_MARK="$TEST_TMP/gate-ran" run release
  refusal_check "npm install"
  [ ! -e "$FX/node_modules/@fx/pkg" ] || fail "a reinstall happened"
}

test_release_refuses_when_the_source_moves_during_the_gate() {
  make_release_fixture
  GATE_TOUCH="$FX/kastellan/src/moved.js" run release
  [ "$status" -eq 1 ] || fail "expected exit 1"
  case "$stderr" in *"moved while the gate ran"*) ;; *) fail "message: $stderr";; esac
  assert_eq 0.1.0 "$(version_of)"
  [ ! -f "$FX/releases/fx-pkg-0.2.0.tgz" ] || fail "tarball written"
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
