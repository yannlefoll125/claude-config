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
