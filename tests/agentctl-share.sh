# agentctl-share, driven through its CLI with a fake `virsh` first on PATH.
# World, set by env vars the fake reads: DOMAINS (newline list), STATE (domstate answer),
# LIVE_FAIL=1 (live attach refused), ATTACH_FAIL=1 (any attach fails).

SHARE="$REPO/agentctl-share"

fake_virsh() {
  stub virsh 'args=("$@")
[ "${args[0]}" = "-c" ] && args=("${args[@]:2}")
case "${args[0]}" in
  list) printf "%s\n" "${DOMAINS:-}" ;;
  domstate) echo "${STATE:-running}" ;;
  attach-device)
    cat "${args[2]}" > "$STUB_LOG.device"
    [ -z "${ATTACH_FAIL:-}" ] || { echo "error: libvirt says no" >&2; exit 1; }
    ;;
esac'
  export DOMAINS=$'agentctl-claude-config\nother'
}

attach_call() { stub_calls virsh | grep 'attach-device' || true; }

test_share_add_prefers_the_agentctl_prefixed_domain() {
  fake_virsh; mkdir "$TEST_TMP/d"
  DOMAINS=$'claude-config\nagentctl-claude-config'
  export DOMAINS
  run "$SHARE" add claude-config "$TEST_TMP/d"
  assert_status 0
  case "$(attach_call)" in *"attach-device agentctl-claude-config "*) ;; *) fail "wrong domain: $(attach_call)";; esac
}

test_share_add_falls_back_to_the_bare_domain_name() {
  fake_virsh; mkdir "$TEST_TMP/d"
  DOMAINS=other; export DOMAINS
  run "$SHARE" add other "$TEST_TMP/d"
  assert_status 0
  case "$(attach_call)" in *"attach-device other "*) ;; *) fail "wrong domain: $(attach_call)";; esac
}

test_share_add_with_no_such_domain_lists_the_domains() {
  fake_virsh; mkdir "$TEST_TMP/d"
  run "$SHARE" add nope "$TEST_TMP/d"
  [ "$status" -ne 0 ] || fail "expected failure"
  case "$stderr" in *agentctl-claude-config*other*) ;; *) fail "no domain list: $stderr";; esac
  assert_eq "" "$(attach_call)" attach
}

test_share_add_passes_the_system_connection_by_default() {
  fake_virsh; mkdir "$TEST_TMP/d"
  unset LIBVIRT_DEFAULT_URI
  run "$SHARE" add claude-config "$TEST_TMP/d"
  assert_status 0
  ! stub_calls virsh | grep -v '^virsh -c qemu:///system ' | grep -q . || fail "call without connection: $(stub_calls virsh)"
}

test_share_add_passes_no_connection_when_libvirt_default_uri_is_set() {
  fake_virsh; mkdir "$TEST_TMP/d"
  export LIBVIRT_DEFAULT_URI=test:///default
  run "$SHARE" add claude-config "$TEST_TMP/d"
  assert_status 0
  ! stub_calls virsh | grep -q -- ' -c ' || fail "connection passed: $(stub_calls virsh)"
}

test_share_add_attaches_live_and_persistent_on_a_running_domain() {
  fake_virsh; mkdir "$TEST_TMP/d"
  STATE=running run "$SHARE" add claude-config "$TEST_TMP/d"
  assert_status 0
  case "$(attach_call)" in *" --live --config") ;; *) fail "flags: $(attach_call)";; esac
}

test_share_add_attaches_persistent_only_on_a_shut_off_domain() {
  fake_virsh; mkdir "$TEST_TMP/d"
  STATE="shut off" run "$SHARE" add claude-config "$TEST_TMP/d"
  assert_status 0
  case "$(attach_call)" in *" --config") ;; *) fail "flags: $(attach_call)";; esac
  case "$(attach_call)" in *--live*) fail "live flag: $(attach_call)";; esac
}

test_share_add_device_definition_matches_the_seed_fixture() {
  fake_virsh; mkdir -p "$TEST_TMP/scoop/lotusfx"
  # The fixture names /data/scoop/git/lotusfx; make that path real in the test by sed on the fixture.
  local want got
  want="$(sed "s#/data/scoop/git/lotusfx#$TEST_TMP/scoop/lotusfx#" "$REPO/tests/fixtures/share.xml" | tr -d ' \n')"
  run "$SHARE" add claude-config "$TEST_TMP/scoop/lotusfx"
  assert_status 0
  got="$(tr -d ' \n' < "$STUB_LOG.device")"
  assert_eq "$want" "$got" "device xml"
}

test_share_add_name_defaults_to_the_last_component_and_can_be_replaced() {
  fake_virsh; mkdir -p "$TEST_TMP/a/proj"
  run "$SHARE" add claude-config "$TEST_TMP/a/proj"
  grep -q "<target dir='proj'/>" "$STUB_LOG.device" || fail "default name"
  assert_line "sudo mkdir -p /workspaces/proj"
  run "$SHARE" add claude-config "$TEST_TMP/a/proj" other.name_1
  grep -q "<target dir='other.name_1'/>" "$STUB_LOG.device" || fail "explicit name"
  assert_line "sudo mkdir -p /workspaces/other.name_1"
}

test_share_add_makes_a_relative_directory_absolute() {
  fake_virsh; mkdir -p "$TEST_TMP/a/proj"
  cd "$TEST_TMP/a"
  run "$SHARE" add claude-config proj
  assert_status 0
  grep -q "<source dir='$TEST_TMP/a/proj'/>" "$STUB_LOG.device" || fail "not absolute: $(cat "$STUB_LOG.device")"
}

test_share_add_standard_output_holds_only_the_guest_commands() {
  fake_virsh; mkdir "$TEST_TMP/proj"
  run "$SHARE" add claude-config "$TEST_TMP/proj"
  assert_status 0
  assert_line_count 4
  assert_line "sudo mkdir -p /workspaces/proj"
  grep -Fq "proj /workspaces/proj virtiofs defaults,nofail 0 0" <<<"$output" || fail "fstab line"
  assert_line "sudo systemctl daemon-reload"
  assert_line "sudo mount /workspaces/proj"
  [ -n "$stderr" ] || fail "progress should go to stderr"
}

test_share_add_shows_libvirts_message_when_the_attach_fails() {
  fake_virsh; mkdir "$TEST_TMP/proj"
  ATTACH_FAIL=1 run "$SHARE" add claude-config "$TEST_TMP/proj"
  [ "$status" -ne 0 ] || fail "expected failure"
  case "$stderr" in *"libvirt says no"*) ;; *) fail "no libvirt message: $stderr";; esac
  assert_eq "" "$output" stdout
}

test_share_usage_errors_exit_non_zero() {
  fake_virsh
  run "$SHARE"; [ "$status" -ne 0 ] || fail "no args"
  case "$stderr" in *usage*) ;; *) fail "no usage: $stderr";; esac
  run "$SHARE" frobnicate; [ "$status" -ne 0 ] || fail "unknown subcommand"
  case "$stderr" in *usage*) ;; *) fail "no usage: $stderr";; esac
  run "$SHARE" add onlyone; [ "$status" -ne 0 ] || fail "too few"
  run "$SHARE" add a b c d; [ "$status" -ne 0 ] || fail "too many"
  assert_eq "" "$(attach_call)" attach
}

test_share_without_virsh_the_command_says_it_needs_libvirt() {
  local bin="$TEST_TMP/nobin" t
  mkdir "$bin"
  for t in bash env dirname basename mktemp cat rm grep; do ln -s "$(command -v "$t")" "$bin/$t"; done
  PATH="$bin" run "$BASH" "$SHARE" add claude-config /tmp
  [ "$status" -ne 0 ] || fail "expected failure"
  assert_eq 1 "$(wc -l <<<"$stderr")" "stderr lines"
  case "$stderr" in *libvirt*) ;; *) fail "message: $stderr";; esac
}
