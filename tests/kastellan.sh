# The kastellan workspace package: resolvable by scoped name, strict-clean.

test_kastellan_package_importable_from_repo_code() {
  cat > "$REPO/_kastellan_smoke.mts" <<'EOF'
import { kastellanSmoke } from "@ylefoll/kastellan";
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
