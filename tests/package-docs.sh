# The kastellan package docs: the README covers the loop, and the packed file set carries the release notes.

pack_files() { (cd "$REPO/kastellan" && npm pack --dry-run --json 2>/dev/null) | grep -o '"path": *"[^"]*"'; }

test_dry_run_pack_lists_release_notes_and_every_shipped_prompt() {
  run pack_files
  assert_status 0
  case "$output" in *"RELEASE-NOTES.md"*) ;; *) fail "missing RELEASE-NOTES.md";; esac
  for p in "$REPO"/kastellan/src/prompts/*.md; do
    case "$output" in *"src/prompts/$(basename "$p")"*) ;; *) fail "missing src/prompts/$(basename "$p")";; esac
  done
}

test_readme_defines_handler_leg_and_loop() {
  for t in handler leg loop; do
    run grep -Eq "^- \*\*$t\*\*:" "$REPO/kastellan/README.md"
    assert_status 0
  done
}

test_readme_covers_the_loop_topics() {
  for t in '--pipelines' 'thin entry' 'documentation-implement-prompt.md' 'task-review-prompt.md' 'elow 1.0' 'RELEASE-NOTES.md' 'plan-prompt.md' 'anchor' 'has no registered handler' 'dirty'; do
    run grep -qF -- "$t" "$REPO/kastellan/README.md"
    assert_status 0
  done
}

test_release_notes_list_breaking_changes_and_additions() {
  for t in 'kastellan tracker list' 'kastellan dashboard' 'KASTELLAN_DASHBOARD_PORT' 'Added' 'Breaking' 'startLoop' 'tracker release'; do
    run grep -qF -- "$t" "$REPO/kastellan/RELEASE-NOTES.md"
    assert_status 0
  done
}

test_dry_run_pack_lists_the_loop_template_files() {
  run pack_files
  assert_status 0
  for f in main.mts.tmpl pipelines.yaml CODING_STANDARDS.md env.example gitignore; do
    case "$output" in *"src/templates/loop/$f"*) ;; *) fail "missing src/templates/loop/$f";; esac
  done
}

test_readme_has_a_set_up_a_project_section_naming_the_template() {
  for t in '## Set up a project' 'kastellan/loop' 'kastellan init' 'tsx' '.env.example' 'CLAUDE_CODE_OAUTH_TOKEN' 'pipelines.yaml' '--template' 'already exists' '--image-name' 'bwrap' 'lockfile'; do
    run grep -qF -- "$t" "$REPO/kastellan/README.md"
    assert_status 0
  done
}

test_shipped_leg_prompts_carry_the_focused_test_rule() {
  local d="$REPO/kastellan/src/prompts"
  for f in task-implement task-review; do
    grep -iqF 'run only the tests that cover what you changed; do not run the whole suite' "$d/$f-prompt.md" || fail "$f: rule missing"
    grep -qF "the ticket's own text asks for a full run" "$d/$f-prompt.md" || fail "$f: exception missing"
  done
  for f in task-document documentation-implement; do
    grep -qF 'Run only tests that check the docs you changed, if any exist; never the whole suite' "$d/$f-prompt.md" || fail "$f: rule missing"
    grep -qF "the ticket's own text asks for a full run" "$d/$f-prompt.md" || fail "$f: exception missing"
  done
  grep -qF 'Do not run tests' "$d/documentation-review-prompt.md" || fail "doc review lost its no-tests line"
}
