# Lint the skills with the real claude CLI: `plugin validate --strict` fails
# on malformed frontmatter and other defects the runtime would tolerate.
# Covers the Payload's skills/ and this repo's own installed copies.

test_payload_skills_lint_clean() {
  run claude plugin validate "$REPO/skills" --strict
  assert_status 0
}

test_installed_skills_lint_clean() {
  run claude plugin validate "$REPO/.claude/skills" --strict
  assert_status 0
}

# The clean runs above prove nothing if the linter never looks at the files:
# a skill without frontmatter must fail under --strict.
test_lint_rejects_skill_without_frontmatter() {
  mkdir -p "$TEST_TMP/skills/broken-skill"
  printf 'body with no frontmatter\n' > "$TEST_TMP/skills/broken-skill/SKILL.md"
  run claude plugin validate "$TEST_TMP/skills" --strict
  assert_status 1
}
