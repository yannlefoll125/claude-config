# agentctl-share, driven through its CLI with a fake `virsh` first on PATH.
# World, set by env vars the fake reads: DOMAINS (newline list), STATE (domstate answer),
# LIVE_FAIL=1 (live attach refused), ATTACH_FAIL=1 (any attach fails),
# SHARES (lines "name<TAB>dir": the virtiofs shares the persistent definition holds).

SHARE="$REPO/agentctl-share"

fake_virsh() {
  stub virsh 'args=("$@")
[ "${args[0]}" = "-c" ] && args=("${args[@]:2}")
case "${args[0]}" in
  list) printf "%s\n" "${DOMAINS:-}" ;;
  domstate) echo "${STATE:-running}" ;;
  dumpxml)
    [ -z "${SHARES:-}" ] || while IFS=$(printf "\\t") read -r n d; do
      printf "<filesystem type=\\047mount\\047>\\n  <driver type=\\047virtiofs\\047/>\\n  <source dir=\\047%s\\047/>\\n  <target dir=\\047%s\\047/>\\n</filesystem>\\n" "$d" "$n"
    done <<<"$SHARES" ;;
  detach-device)
    case " ${args[*]} " in *" --live "*) [ -z "${LIVE_FAIL:-}" ] || { echo "error: live refused" >&2; exit 1; };; esac
    cat "${args[2]}" > "$STUB_LOG.device"
    [ -z "${ATTACH_FAIL:-}" ] || { echo "error: libvirt says no" >&2; exit 1; }
    ;;
  attach-device)
    case " ${args[*]} " in *" --live "*) [ -z "${LIVE_FAIL:-}" ] || { echo "error: live refused" >&2; exit 1; };; esac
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

test_share_list_prints_name_and_directory_tab_separated() {
  fake_virsh
  SHARES=$'claude-config\t/data/git/claude-config\nproj\t/home/me/proj' run "$SHARE" list claude-config
  assert_status 0
  assert_eq $'claude-config\t/data/git/claude-config\nproj\t/home/me/proj' "$output" list
}

test_share_list_with_no_share_prints_nothing() {
  fake_virsh
  run "$SHARE" list claude-config
  assert_status 0
  assert_eq "" "$output" stdout
}

test_share_list_resolves_the_domain_and_uses_the_connection_like_add() {
  fake_virsh
  unset LIBVIRT_DEFAULT_URI
  run "$SHARE" list claude-config
  ! stub_calls virsh | grep -v '^virsh -c qemu:///system ' | grep -q . || fail "call without connection"
  stub_calls virsh | grep -q 'agentctl-claude-config' || fail "domain not resolved"
  run "$SHARE" list nope
  [ "$status" -ne 0 ] || fail "expected failure"
}

test_share_add_twice_changes_nothing_and_prints_the_commands_again() {
  fake_virsh; mkdir "$TEST_TMP/proj"
  SHARES="proj"$'\t'"$TEST_TMP/proj" run "$SHARE" add claude-config "$TEST_TMP/proj"
  assert_status 0
  assert_eq "" "$(attach_call)" attach
  assert_line_count 4
  assert_line "sudo mount /workspaces/proj"
}

test_share_add_refuses_a_name_used_for_another_directory() {
  fake_virsh; mkdir "$TEST_TMP/proj" "$TEST_TMP/other"
  SHARES="proj"$'\t'"$TEST_TMP/other" run "$SHARE" add claude-config "$TEST_TMP/proj"
  [ "$status" -ne 0 ] || fail "expected failure"
  case "$stderr" in *"$TEST_TMP/other"*) ;; *) fail "directory not named: $stderr";; esac
  assert_eq "" "$(attach_call)" attach
}

test_share_add_refuses_a_missing_or_non_directory() {
  fake_virsh; : > "$TEST_TMP/file"
  run "$SHARE" add claude-config "$TEST_TMP/nope"
  [ "$status" -ne 0 ] || fail "missing dir"
  run "$SHARE" add claude-config "$TEST_TMP/file"
  [ "$status" -ne 0 ] || fail "plain file"
  assert_eq "" "$(attach_call)" attach
}

test_share_add_refuses_an_invalid_name() {
  fake_virsh; mkdir "$TEST_TMP/proj" "$TEST_TMP/a b"
  run "$SHARE" add claude-config "$TEST_TMP/proj" "bad name"
  [ "$status" -ne 0 ] || fail "space"
  run "$SHARE" add claude-config "$TEST_TMP/proj" "x'y"
  [ "$status" -ne 0 ] || fail "quote"
  run "$SHARE" add claude-config "$TEST_TMP/a b"
  [ "$status" -ne 0 ] || fail "default name from directory"
  assert_eq "" "$(attach_call)" attach
}

test_share_add_accepts_the_same_directory_under_a_second_name() {
  fake_virsh; mkdir "$TEST_TMP/proj"
  SHARES="proj"$'\t'"$TEST_TMP/proj" run "$SHARE" add claude-config "$TEST_TMP/proj" second
  assert_status 0
  [ -n "$(attach_call)" ] || fail "no attach"
}

test_share_add_falls_back_to_persistent_only_when_the_live_attach_is_refused() {
  fake_virsh; mkdir "$TEST_TMP/proj"
  LIVE_FAIL=1 STATE=running run "$SHARE" add claude-config "$TEST_TMP/proj"
  assert_status 0
  case "$(attach_call)" in *" --config") ;; *) fail "last call: $(attach_call)";; esac
  case "$stderr" in *restart*) ;; *) fail "no restart message: $stderr";; esac
  assert_line_count 4
}

test_share_add_fails_when_the_persistent_fallback_fails_too() {
  fake_virsh; mkdir "$TEST_TMP/proj"
  LIVE_FAIL=1 ATTACH_FAIL=1 STATE=running run "$SHARE" add claude-config "$TEST_TMP/proj"
  [ "$status" -ne 0 ] || fail "expected failure"
  case "$stderr" in *"libvirt says no"*) ;; *) fail "no libvirt message: $stderr";; esac
  assert_eq "" "$output" stdout
}

detach_call() { stub_calls virsh | grep 'detach-device' || true; }

test_share_remove_detaches_live_and_persistent_on_a_running_domain() {
  fake_virsh
  SHARES="proj"$'\t'"/home/me/proj" STATE=running run "$SHARE" remove claude-config proj
  assert_status 0
  case "$(detach_call)" in *"detach-device agentctl-claude-config "*" --live --config") ;; *) fail "call: $(detach_call)";; esac
}

test_share_remove_detaches_persistent_only_on_a_shut_off_domain() {
  fake_virsh
  SHARES="proj"$'\t'"/home/me/proj" STATE="shut off" run "$SHARE" remove claude-config proj
  assert_status 0
  case "$(detach_call)" in *" --config") ;; *) fail "flags: $(detach_call)";; esac
  case "$(detach_call)" in *--live*) fail "live flag";; esac
}

test_share_remove_rebuilds_the_device_from_what_the_domain_holds() {
  fake_virsh
  SHARES="proj"$'\t'"/home/me/pro j&x" run "$SHARE" remove claude-config proj
  assert_status 0
  grep -q "<source dir='/home/me/pro j&amp;x'/>" "$STUB_LOG.device" || fail "directory: $(cat "$STUB_LOG.device")"
  grep -q "<target dir='proj'/>" "$STUB_LOG.device" || fail "name"
}

test_share_remove_prints_only_the_guest_cleanup_on_standard_output() {
  fake_virsh
  SHARES="a.b"$'\t'"/d" run "$SHARE" remove claude-config a.b
  assert_status 0
  assert_line_count 3
  assert_line "sudo umount /workspaces/a.b"
  assert_line "sudo rmdir /workspaces/a.b"
  grep -Fq 'a\.b /workspaces/a\.b virtiofs defaults,nofail 0 0$' <<<"$output" || fail "fstab line: $output"
  [ -n "$stderr" ] || fail "progress should go to stderr"
}

test_share_remove_fstab_delete_removes_only_the_matching_line() {
  fake_virsh
  SHARES="a.b"$'\t'"/d" run "$SHARE" remove claude-config a.b
  local cmd fstab="$TEST_TMP/fstab"
  cmd="$(grep ' /etc/fstab' <<<"$output" | sed "s#sudo sed#sed#; s#/etc/fstab#$fstab#")"
  printf '%s\n' "a.b /workspaces/a.b virtiofs defaults,nofail 0 0" "aXb /workspaces/aXb virtiofs defaults,nofail 0 0" "a.b /workspaces/a.b2 virtiofs defaults,nofail 0 0" > "$fstab"
  eval "$cmd"
  assert_eq $'aXb /workspaces/aXb virtiofs defaults,nofail 0 0\na.b /workspaces/a.b2 virtiofs defaults,nofail 0 0' "$(cat "$fstab")" fstab
}

test_share_remove_of_an_absent_name_makes_no_detach_call_and_exits_0() {
  fake_virsh
  SHARES="other"$'\t'"/d" run "$SHARE" remove claude-config proj
  assert_status 0
  assert_eq "" "$(detach_call)" detach
  assert_eq "" "$output" stdout
  [ -n "$stderr" ] || fail "no note"
}

test_share_remove_falls_back_to_persistent_only_when_the_live_detach_is_refused() {
  fake_virsh
  SHARES="proj"$'\t'"/d" LIVE_FAIL=1 STATE=running run "$SHARE" remove claude-config proj
  assert_status 0
  case "$(detach_call)" in *" --config") ;; *) fail "last call: $(detach_call)";; esac
  case "$stderr" in *"next restart"*) ;; *) fail "no restart message: $stderr";; esac
  assert_line_count 3
}

test_share_remove_fails_when_the_persistent_detach_fails_too() {
  fake_virsh
  SHARES="proj"$'\t'"/d" LIVE_FAIL=1 ATTACH_FAIL=1 STATE=running run "$SHARE" remove claude-config proj
  [ "$status" -ne 0 ] || fail "expected failure"
  case "$stderr" in *"libvirt says no"*) ;; *) fail "no libvirt message: $stderr";; esac
  assert_eq "" "$output" stdout
}

test_share_remove_resolves_and_connects_like_add_and_checks_usage() {
  fake_virsh
  unset LIBVIRT_DEFAULT_URI
  SHARES="proj"$'\t'"/d" run "$SHARE" remove claude-config proj
  ! stub_calls virsh | grep -v '^virsh -c qemu:///system ' | grep -q . || fail "call without connection"
  run "$SHARE" remove nope proj; [ "$status" -ne 0 ] || fail "unknown sandbox"
  run "$SHARE" remove claude-config; [ "$status" -ne 0 ] || fail "too few"
}
