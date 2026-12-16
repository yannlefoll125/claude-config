# The kastellan publish script, driven through its command line in a fixture project (git repo,
# tiny package, committed tarball, root manifest that pins it). A stand-in `npm` first on PATH
# records its calls; nothing here reaches the registry or runs the script against this repo.

PUBLISH="$REPO/kastellan/scripts/publish.mjs"

make_publish_fixture() {
  FX="$TEST_TMP/fx"
  mkdir -p "$FX/kastellan/src" "$FX/releases"
  cd "$FX"
  git init -q
  git config user.email fx@example.com
  git config user.name Fx
  printf '{\n  "name": "@fx/pkg",\n  "version": "0.1.0",\n  "files": ["src"]\n}\n' > kastellan/package.json
  echo 'x' > kastellan/src/a.js
  printf 'tarball-bytes' > releases/fx-pkg-0.1.0.tgz
  printf '{\n  "name": "fx-root",\n  "private": true,\n  "dependencies": { "@fx/pkg": "file:releases/fx-pkg-0.1.0.tgz" }\n}\n' > package.json
  git add -A
  git commit -qm init
  # Stand-in npm: records every call. WHOAMI_FAIL=1 fails the login query; VIEW=exists|e404|error
  # answers the version query; PUBLISH_FAIL makes the publish fail.
  stub npm 'case "$1" in
  whoami) exit "${WHOAMI_FAIL:-0}" ;;
  view) case "${VIEW:-e404}" in
    exists) echo "0.1.0" ;;
    e404) echo "npm error code E404" >&2; exit 1 ;;
    *) echo "npm error code ECONNREFUSED" >&2; exit 1 ;;
    esac ;;
  publish) exit "${PUBLISH_FAIL:-0}" ;;
esac'
}

publish() { (cd "$FX" && node "$PUBLISH" "$@"); }
assert_clean_fx() { [ -z "$(git -C "$FX" status --porcelain)" ] || fail "tree is dirty"; }
assert_no_publish() { ! stub_calls npm | grep -q '^npm publish' || fail "npm publish was called: $(stub_calls npm)"; }
refused() { # <message fragment>
  assert_status 1
  case "$stderr" in *"$1"*) ;; *) fail "message lacks '$1': $stderr";; esac
  assert_no_publish
}

test_publish_sends_exactly_the_pinned_tarball() {
  make_publish_fixture
  run publish
  assert_status 0
  assert_eq "npm publish ./releases/fx-pkg-0.1.0.tgz" "$(stub_calls npm | grep '^npm publish')" "npm calls"
  assert_eq "publish: published @fx/pkg 0.1.0 from releases/fx-pkg-0.1.0.tgz" "$(tail -n 1 <<<"$output")" "last line"
  assert_clean_fx
}

test_publish_makes_no_commit_tag_or_push() {
  make_publish_fixture
  run publish
  assert_status 0
  assert_eq 1 "$(git -C "$FX" rev-list --count HEAD)" commits
  assert_eq "" "$(git -C "$FX" tag)" tags
}

test_publish_takes_the_version_from_the_pin_not_an_argument() {
  make_publish_fixture
  run publish 0.2.0
  assert_status 2
  case "$stderr" in *usage*) ;; *) fail "no usage: $stderr";; esac
  assert_no_publish
}

test_publish_unknown_flag_exits_2() {
  make_publish_fixture
  run publish --bogus
  assert_status 2
  assert_no_publish
}

test_publish_refuses_a_dirty_tree_naming_the_paths() {
  make_publish_fixture
  echo x > "$FX/stray.txt"
  run publish
  refused stray.txt
  [ -f "$FX/stray.txt" ] || fail "stray removed"
}

test_publish_refuses_a_source_version_that_differs_from_the_pin() {
  make_publish_fixture
  sed -i 's/0.1.0/0.2.0/' "$FX/kastellan/package.json"
  git -C "$FX" commit -qam bump
  run publish
  refused 0.2.0
  case "$stderr" in *0.1.0*) ;; *) fail "pinned version not named: $stderr";; esac
  assert_clean_fx
}

test_publish_refuses_a_missing_tarball() {
  make_publish_fixture
  git -C "$FX" rm -q releases/fx-pkg-0.1.0.tgz
  git -C "$FX" commit -qm rm
  run publish
  refused fx-pkg-0.1.0.tgz
  assert_clean_fx
}

test_publish_refuses_an_untracked_tarball() {
  make_publish_fixture
  git -C "$FX" rm -q --cached releases/fx-pkg-0.1.0.tgz
  echo 'releases/' > "$FX/.gitignore"
  git -C "$FX" add .gitignore
  git -C "$FX" commit -qm untrack
  run publish
  refused fx-pkg-0.1.0.tgz
  assert_clean_fx
}

test_publish_refuses_a_tarball_that_differs_from_the_committed_file() {
  make_publish_fixture
  printf 'other' > "$FX/releases/fx-pkg-0.1.0.tgz"
  git -C "$FX" update-index --assume-unchanged releases/fx-pkg-0.1.0.tgz
  run publish
  refused fx-pkg-0.1.0.tgz
  assert_eq other "$(cat "$FX/releases/fx-pkg-0.1.0.tgz")" "tarball"
}

test_publish_failure_exits_1_and_says_so() {
  make_publish_fixture
  PUBLISH_FAIL=7 run publish
  assert_status 1
  case "$stderr" in *"publish failed"*) ;; *) fail "no failure message: $stderr";; esac
  assert_clean_fx
}

test_publish_refuses_when_not_logged_in() {
  make_publish_fixture
  WHOAMI_FAIL=1 run publish
  refused "npm login"
  assert_clean_fx
}

test_publish_refuses_a_version_already_published() {
  make_publish_fixture
  VIEW=exists run publish
  refused "already published"
  assert_clean_fx
}

test_publish_goes_on_when_the_version_or_package_is_not_found() {
  make_publish_fixture
  VIEW=e404 run publish
  assert_status 0
  stub_calls npm | grep -q '^npm publish ./releases/fx-pkg-0.1.0.tgz$' || fail "no publish: $(stub_calls npm)"
}

test_publish_refuses_when_the_registry_cannot_be_asked() {
  make_publish_fixture
  VIEW=error run publish
  refused "could not be asked"
  assert_clean_fx
}

test_publish_local_refusal_comes_before_any_registry_query() {
  make_publish_fixture
  echo x > "$FX/stray.txt"
  run publish
  refused stray.txt
  assert_eq "" "$(stub_calls npm)" "npm calls"
}

test_publish_dry_run_runs_all_checks_then_a_dry_publish() {
  make_publish_fixture
  run publish --dry-run
  assert_status 0
  assert_eq "npm publish ./releases/fx-pkg-0.1.0.tgz --dry-run" "$(stub_calls npm | grep '^npm publish')" "publish calls"
  case "$output" in *"nothing was published"*) ;; *) fail "no notice: $output";; esac
  assert_clean_fx
}

test_publish_dry_run_still_refuses_a_published_version() {
  make_publish_fixture
  VIEW=exists run publish --dry-run
  refused "already published"
}

test_publish_dry_run_is_the_only_argument() {
  make_publish_fixture
  run publish --dry-run extra
  assert_status 2
  assert_no_publish
}

# Checked against this repo's own files, without running the script.
test_repo_has_the_publish_entry() {
  run node -e 'process.exit(require(process.argv[1]).scripts["kastellan:publish"] ? 0 : 1)' "$REPO/package.json"
  assert_status 0
}

test_publish_script_is_not_in_the_packed_file_list() {
  run bash -c 'cd "$1/kastellan" && npm pack --dry-run --json 2>/dev/null' _ "$REPO"
  assert_status 0
  case "$output" in *publish.mjs*) fail "publish.mjs is packed";; esac
}
