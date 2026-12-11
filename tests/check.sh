# Apply's read-only check mode (--check), driven through the Target's installed copy.

NO_INTENT_LINE='skipped intent: no .claude/claude-config.json; run /setup-claude-config to create it'
SUGGESTION_LINE='drift target: run /apply-claude-config to converge'

# converged_target — installed Target with a default Intent, Apply already run.
converged_target() {
  make_target
  install_target
  echo '{}' > "$TARGET/.claude/claude-config.json"
  run "$APPLY"
  assert_status 0
}

# The skill the suggestion names ships with the Payload.
test_check_suggested_skill_is_installed() {
  make_target
  install_target
  skill="$(sed 's|.* run /\([a-z0-9-]*\) .*|\1|' <<<"$SUGGESTION_LINE")"
  [ -f "$TARGET/.claude/skills/$skill/SKILL.md" ] || fail "suggested skill $skill not installed"
}

test_check_clean_is_silent() {
  converged_target
  before="$(snapshot "$TARGET")"
  run "$APPLY" --check
  assert_status 0
  assert_line_count 0
  assert_unchanged "$before" "$TARGET"
}

test_check_no_intent_exit_and_pointer_only() {
  make_target
  install_target
  before="$(snapshot "$TARGET")"
  run "$APPLY" --check
  assert_status 3
  assert_line "$NO_INTENT_LINE"
  assert_line_count 1
  assert_unchanged "$before" "$TARGET"
}

test_check_drift_names_skill_and_writes_nothing() {
  make_target
  install_target
  echo '{}' > "$TARGET/.claude/claude-config.json"
  before="$(snapshot "$TARGET")"
  run "$APPLY" --check
  assert_status 2
  assert_report
  assert_line "drift staleness-hook: SessionStart check missing from .claude/settings.local.json"
  assert_line "$SUGGESTION_LINE"
  assert_unchanged "$before" "$TARGET"
}

test_check_drift_when_hook_disabled_but_present() {
  converged_target
  echo '{"stalenessHook": false}' > "$TARGET/.claude/claude-config.json"
  before="$(snapshot "$TARGET")"
  run "$APPLY" --check
  assert_status 2
  assert_line "drift staleness-hook: SessionStart check present but disabled in Intent"
  assert_line "$SUGGESTION_LINE"
  assert_unchanged "$before" "$TARGET"
}

test_check_converged_by_apply() {
  make_target
  install_target
  echo '{}' > "$TARGET/.claude/claude-config.json"
  run "$APPLY" --check
  assert_status 2
  run "$APPLY"
  assert_status 0
  run "$APPLY" --check
  assert_status 0
  assert_line_count 0
}

test_check_detects_modified_payload_file() {
  converged_target
  echo '# local edit' >> "$TARGET/.claude/scripts/statusline.sh"
  before="$(snapshot "$TARGET")"
  run "$APPLY" --check
  assert_status 2
  assert_report
  grep -q '^drift payload: .*claude-config-install' <<<"$output" || fail "no payload drift line in: $output"
  # Re-installing cures it; converging can't, so no skill suggestion.
  if grep -Fxq "$SUGGESTION_LINE" <<<"$output"; then fail "payload-only drift must not suggest the skill"; fi
  assert_unchanged "$before" "$TARGET"
}

test_check_detects_missing_payload_file() {
  converged_target
  rm "$TARGET/.claude/scripts/statusline.sh"
  run "$APPLY" --check
  assert_status 2
  grep -q '^drift payload: ' <<<"$output" || fail "no payload drift line in: $output"
}

test_check_reinstall_cures_payload_drift() {
  converged_target
  echo '# local edit' >> "$TARGET/.claude/scripts/statusline.sh"
  install_target
  run "$APPLY" --check
  assert_status 0
  assert_line_count 0
}

test_check_project_files_in_managed_dirs_ignored() {
  converged_target
  mkdir -p "$TARGET/.claude/skills/project-own"
  echo 'mine' > "$TARGET/.claude/skills/project-own/SKILL.md"
  run "$APPLY" --check
  assert_status 0
  assert_line_count 0
}

test_check_invalid_intent_fails() {
  make_target
  install_target
  echo 'not json' > "$TARGET/.claude/claude-config.json"
  run "$APPLY" --check
  assert_status 1
  [ -n "$stderr" ] || fail "expected an error on stderr"
}

test_check_rejects_extra_arguments() {
  make_target
  install_target
  run "$APPLY" --check --bogus
  assert_status 1
  [ -z "$output" ] || fail "usage error must not print report lines"
}

# --- Residue report in a Target without an Intent ---------------------------------

residue_target() { # residue_target <settings-json> — installed Target, no Intent
  make_target
  install_target
  mkdir -p "$TARGET/.claude"
  [ -z "${1:-}" ] || echo "$1" > "$TARGET/.claude/settings.local.json"
}

# assert_residue <mode-flag-or-empty> <expected-residue-line or none> — runs Apply, checks
# the pointer, the optional residue line, the exit code, and that nothing changed.
assert_residue() {
  local flag="$1" want="$2" st
  before="$(snapshot "$TARGET")"
  run "$APPLY" $flag
  st=0; [ -z "$flag" ] || st=3
  assert_status "$st"
  assert_line "$NO_INTENT_LINE"
  if [ "$want" = none ]; then
    assert_line_count 1
  else
    assert_line "$want"
    assert_line_count 2
  fi
  assert_unchanged "$before" "$TARGET"
}

test_residue_bare_target_prints_only_pointer() {
  residue_target
  assert_residue "" none
  assert_residue --check none
}

test_residue_each_owned_settings_key_named() {
  local json concern
  while IFS='|' read -r concern json; do
    residue_target "$json"
    assert_residue "" "skipped residue: $concern"
    assert_residue --check "skipped residue: $concern"
  done <<'CASES'
model|{"model":"x"}
notifications|{"preferredNotifChannel":"notifications_disabled"}
permission-mode|{"permissions":{"defaultMode":"auto"}}
statusline|{"statusLine":{"type":"command","command":"old"}}
staleness-hook|{"hooks":{"SessionStart":[{"hooks":[{"type":"command","command":"\"$CLAUDE_PROJECT_DIR\"/.claude/scripts/apply --check || true"}]}]}}
CASES
}

test_residue_several_named_on_one_line() {
  residue_target '{"model":"x","statusLine":{"type":"command","command":"old"}}'
  assert_residue "" "skipped residue: model, statusline"
}

test_residue_armed_git_hook_named() {
  residue_target
  ln -s ../../.claude/scripts/git-hooks/commit-msg "$TARGET/.git/hooks/commit-msg"
  assert_residue "" "skipped residue: git-hooks (commit-msg)"
  assert_residue --check "skipped residue: git-hooks (commit-msg)"
}

test_residue_ignores_foreign_things() {
  residue_target '{"enabledPlugins":{"p@m":true},"theme":"dark","hooks":{"SessionStart":[{"hooks":[{"type":"command","command":"echo hi"}]}]}}'
  printf '#!/bin/sh\n' > "$TARGET/.git/hooks/commit-msg"
  mkdir -p "$TARGET/docs/agents"
  echo x > "$TARGET/docs/agents/issue-tracker.md"
  assert_residue "" none
  assert_residue --check none
}

# --- Candidate Intent (--check --intent <path>) -----------------------------------

CAND_DIR=""
candidate_file() { # candidate_file <json> — writes a candidate outside the Target
  CAND_DIR="$TEST_TMP/candidate"
  mkdir -p "$CAND_DIR"
  printf '%s\n' "$1" > "$CAND_DIR/cand.json"
}

test_candidate_matches_in_place_check_without_intent() {
  make_target
  install_target
  candidate_file '{}'
  before="$(snapshot "$TARGET")"
  run "$APPLY" --check --intent "$CAND_DIR/cand.json"
  assert_status 2
  assert_line "drift staleness-hook: SessionStart check missing from .claude/settings.local.json"
  assert_line "$SUGGESTION_LINE"
  assert_unchanged "$before" "$TARGET"
  [ ! -e "$TARGET/.claude/claude-config.json" ] || fail "no Intent may appear"
}

test_candidate_ignores_targets_own_intent() {
  converged_target
  candidate_file '{"stalenessHook": false, "model": "x"}'
  run "$APPLY" --check --intent "$CAND_DIR/cand.json"
  assert_status 2
  [ -n "$output" ] || fail "expected drift against the candidate"
}

test_candidate_already_matched_is_clean() {
  converged_target
  candidate_file '{}'
  before="$(snapshot "$TARGET")"
  run "$APPLY" --check --intent "$CAND_DIR/cand.json"
  assert_status 0
  assert_line_count 0
  assert_unchanged "$before" "$TARGET"
}

test_candidate_without_check_is_usage_error() {
  for flag in "" --refresh; do
    converged_target
    candidate_file '{}'
    before="$(snapshot "$TARGET")"
    run "$APPLY" $flag --intent "$CAND_DIR/cand.json"
    assert_status 1
    [ -z "$output" ] || fail "usage error must not print report lines"
    assert_unchanged "$before" "$TARGET"
  done
}

test_candidate_missing_or_bad_fails() {
  make_target
  install_target
  run "$APPLY" --check --intent /nonexistent/cand.json
  assert_status 1
  candidate_file '[1]'
  run "$APPLY" --check --intent "$CAND_DIR/cand.json"
  assert_status 1
  candidate_file 'nope'
  run "$APPLY" --check --intent "$CAND_DIR/cand.json"
  assert_status 1
  run "$APPLY" --check --intent
  assert_status 1
}
