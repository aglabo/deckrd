#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/__tests__/unit/module-update-session.unit.spec.sh
# @(#) : BDD unit tests for module.sh - update_session function
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC2034,SC2154

# ============================================================================
# Test infrastructure
# ============================================================================

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# ============================================================================
# Target
# ============================================================================

SCRIPT="${DECKRD_SCRIPTS_DIR}/module.sh"

# ============================================================================
# Internal helpers
# ============================================================================

# --- Constants ---

# ISO 8601 UTC timestamp pattern written by update_session (created_at / updated_at)
_ISO_UTC_PATTERN='^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$'

# modules entry written for my-ns/my-mod with scope MM
_SESSION_MODULE_ENTRY='{"current_step":"module","completed":["module"],"documents":{},"test_scope":"MM"}'

# Existing session.json with another module and an extra top-level key (MUS-02)
_SESSION_EXISTING='{"active":"old/mod","lang":"ja","modules":{"old/mod":{"current_step":"spec"}},"created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}'

# Two-module session for switch_session: ns/a is active with req progress, ns/b is untouched
_SESSION_SWITCH_MODULES='{"ns/a":{"current_step":"req","completed":["module","req"],"documents":{"req":"x.md"},"test_scope":"AAA"},"ns/b":{"current_step":"module","completed":["module"],"documents":{},"test_scope":"BBB"}}'
_SESSION_SWITCH="{\"active\":\"ns/a\",\"modules\":${_SESSION_SWITCH_MODULES},\"created_at\":\"2026-01-01T00:00:00Z\",\"updated_at\":\"2026-01-01T00:00:00Z\"}"

# --- Functions ---

##
# @description Source module.sh with validate_env stubbed out.
#   module.sh guards main() with BASH_SOURCE, so sourcing only defines functions.
# @return 0
_load_script_with_mocks() {
  # shellcheck disable=SC2329
  validate_env() { return 0; }
  export -f validate_env

  . "$SCRIPT"
}

##
# @description Create a per-example temp dir and point DECKRD_LOCAL_DATA and
#   SESSION_FILE into it.
# @set _SESSION_TMPDIR, DECKRD_LOCAL_DATA, SESSION_FILE
# @return 0
_setup_session() {
  _SESSION_TMPDIR="$(make_spec_tmpdir)"
  DECKRD_LOCAL_DATA="$_SESSION_TMPDIR"
  SESSION_FILE="${_SESSION_TMPDIR}/session.json"
}

##
# @description Remove the per-example temp dir created by _setup_session.
# @return 0
_teardown_session() {
  [[ -n "${_SESSION_TMPDIR:-}" && -d "$_SESSION_TMPDIR" ]] && rm -rf "$_SESSION_TMPDIR"
  unset _SESSION_TMPDIR
  return 0
}

##
# @description Write a fixture to SESSION_FILE verbatim (no trailing newline).
# @arg $1 string fixture contents (one of the _SESSION_* constants)
# @return 0
_write_session_fixture() {
  printf '%s' "$1" >"$SESSION_FILE"
}

##
# @description List temporary files (session.json.tmp*) left in DECKRD_LOCAL_DATA.
#   Blank output means no leftover tmp file.
# @stdout one path per leftover tmp file
# @return 0
_list_session_tmp() {
  find "$DECKRD_LOCAL_DATA" -name 'session.json.tmp*' 2>/dev/null
}

##
# @description Wrap kv_save to count its calls in _KV_SAVE_CALLS and then run the real one.
#   Call inside the example body, after module.sh is sourced (Before hook).
# @set _KV_SAVE_CALLS
# @return 0
_count_kv_save_calls() {
  _KV_SAVE_CALLS=0
  eval "_real_$(declare -f kv_save)"
  # shellcheck disable=SC2329
  kv_save() {
    _KV_SAVE_CALLS=$((_KV_SAVE_CALLS + 1))
    _real_kv_save "$@"
  }
}

##
# @description Stub session_save to fail without touching the filesystem.
#   Call inside the example body, after module.sh is sourced (Before hook).
# @return 0
_mock_session_save_fail() {
  # shellcheck disable=SC2329
  session_save() { return 1; }
}

##
# @description Stub write_json_file to fail without touching the filesystem.
#   Call inside the example body, after module.sh is sourced (Before hook), so
#   this definition overrides the real one from utils.lib.sh.
# @return 0
_mock_write_json_file_fail() {
  # shellcheck disable=SC2329
  write_json_file() { return 1; }
}

##
# @description Stub the steps main runs before update_session, so main reaches
#   update_session without touching the file system.
#   Call inside the example body, after module.sh is sourced (Before hook).
# @return 0
_stub_main_steps_before_session() {
  # shellcheck disable=SC2329
  validate_and_normalize_with_fallback() { printf '%s\n' "$1"; }
  # shellcheck disable=SC2329
  create_module_dirs() { :; }
  # shellcheck disable=SC2329
  read_declared_scope() { :; }
  # shellcheck disable=SC2329
  resolve_test_scope() { echo "MM"; }
  # shellcheck disable=SC2329
  create_module_meta() { :; }
}

##
# @description Write the two-module session fixture used by switch_session tests
#   (active ns/a with req progress, ns/b at module step).
# @return 0
_write_switch_fixture() {
  _write_session_fixture "$_SESSION_SWITCH"
}

##
# @description Query SESSION_FILE with jq (compact output, CR stripped).
# @arg ... jq options and filter (the filter last)
# @stdout jq result
# @return jq exit code
_session_query() {
  jq_read -c "$@" "$SESSION_FILE"
}

# ============================================================================
# Tests
# ============================================================================

# update_session writes session.json through the session library: a new file is
# created, an existing one is merged (other modules and keys kept).
Describe "T-CLI-MUS: module.sh: update_session"
  Before "_load_script_with_mocks" "_setup_session" "init_vars"
  After "_teardown_session"

  Describe "When: normal cases"
    It "[Normal] T-CLI-MUS-01: no session.json -> created with active/modules, created_at == updated_at (ISO), summary on stdout, no tmp left"
      When call update_session my-ns/my-mod MM
      The status should equal 0
      The stdout should include "Session updated: ${SESSION_FILE}"
      The stdout should include "  active module: my-ns/my-mod"
      The stderr should be blank
      The value "$(_session_query '{active, modules}')" should equal "{\"active\":\"my-ns/my-mod\",\"modules\":{\"my-ns/my-mod\":${_SESSION_MODULE_ENTRY}}}"
      # shellcheck disable=SC2016
      The value "$(_session_query --arg re "$_ISO_UTC_PATTERN" '.created_at == .updated_at and (.created_at | test($re))')" should equal "true"
      The value "$(_list_session_tmp)" should be blank
    End

    It "[Normal] T-CLI-MUS-02: existing session.json -> merged: active/module entry set, other module, lang and created_at kept, updated_at refreshed, no tmp left"
      _write_session_fixture "$_SESSION_EXISTING"
      When call update_session my-ns/my-mod MM
      The status should equal 0
      The stdout should include "Session updated: ${SESSION_FILE}"
      The value "$(_session_query '.active')" should equal '"my-ns/my-mod"'
      The value "$(_session_query '.modules["my-ns/my-mod"]')" should equal "$_SESSION_MODULE_ENTRY"
      The value "$(_session_query '.modules["old/mod"]')" should equal '{"current_step":"spec"}'
      The value "$(_session_query '[.lang, .created_at]')" should equal '["ja","2026-01-01T00:00:00Z"]'
      # shellcheck disable=SC2016
      The value "$(_session_query --arg re "$_ISO_UTC_PATTERN" '.updated_at | test($re) and . != "2026-01-01T00:00:00Z"')" should equal "true"
      The value "$(_list_session_tmp)" should be blank
    End
  End

  Describe "When: a legacy programming-language lang"
    It "[Normal] T-CLI-MUS-08: lang typescript with prog go -> prog go (not typescript), lang removed, module entry written"
      _write_session_fixture '{"active":null,"lang":"typescript"}'
      When call update_session my-ns/my-mod MM go
      The status should equal 0
      The stdout should include "Session updated: ${SESSION_FILE}"
      The value "$(session_prog_and_lang)" should equal "go,none"
      The value "$(_session_query '.modules["my-ns/my-mod"]')" should equal "$_SESSION_MODULE_ENTRY"
    End

    It "[Edge] T-CLI-MUS-09: lang ja (document language) with prog go -> prog go, lang ja kept"
      _write_session_fixture '{"active":null,"lang":"ja"}'
      When call update_session my-ns/my-mod MM go
      The status should equal 0
      The stdout should include "Session updated: ${SESSION_FILE}"
      The value "$(session_prog_and_lang)" should equal "go,ja"
    End

    It "[Edge] T-CLI-MUS-10: existing prog go with lang python and prog rust -> prog rust, lang python kept"
      _write_session_fixture '{"prog":"go","lang":"python"}'
      When call update_session my-ns/my-mod MM rust
      The status should equal 0
      The stdout should include "Session updated: ${SESSION_FILE}"
      The value "$(session_prog_and_lang)" should equal "rust,python"
    End

    It "[Edge] T-CLI-MUS-11: empty prog with lang python -> no prog added, lang python kept, module entry written"
      _write_session_fixture '{"active":null,"lang":"python"}'
      When call update_session my-ns/my-mod MM ""
      The status should equal 0
      The stdout should include "Session updated: ${SESSION_FILE}"
      The value "$(session_prog_and_lang)" should equal ",python"
      The value "$(_session_query '.modules["my-ns/my-mod"]')" should equal "$_SESSION_MODULE_ENTRY"
    End
  End

  Describe "When: prog is null or empty next to a legacy lang"
    It "[Edge] T-CLI-MUS-13: null prog counts as absent -> prog go, legacy lang python removed"
      _write_session_fixture '{"prog":null,"lang":"python"}'
      When call update_session my-ns/my-mod MM go
      The status should equal 0
      The stdout should include "Session updated: ${SESSION_FILE}"
      The value "$(session_prog_and_lang)" should equal "go,none"
    End

    It "[Edge] T-CLI-MUS-14: empty prog counts as absent -> prog go, legacy lang python removed"
      _write_session_fixture '{"prog":"","lang":"python"}'
      When call update_session my-ns/my-mod MM go
      The status should equal 0
      The stdout should include "Session updated: ${SESSION_FILE}"
      The value "$(session_prog_and_lang)" should equal "go,none"
    End
  End

  Describe "When: written through the session library"
    It "[Normal] T-CLI-MUS-15: write_json_file fails -> not used, status 0, active and module entry written"
      _write_session_fixture '{"active":"old/mod","modules":{}}'
      _mock_write_json_file_fail
      When call update_session my-ns/my-mod MM
      The status should equal 0
      The stdout should include "Session updated: ${SESSION_FILE}"
      The value "$(_session_query '.active')" should equal '"my-ns/my-mod"'
      The value "$(_session_query '.modules["my-ns/my-mod"]')" should equal "$_SESSION_MODULE_ENTRY"
    End

    It "[Normal] T-CLI-MUS-16: prog go on a legacy lang -> session.json is written by one kv_save call"
      _write_session_fixture '{"lang":"python","modules":{}}'
      _count_kv_save_calls
      When call update_session my-ns/my-mod MM go
      The status should equal 0
      The stdout should include "Session updated: ${SESSION_FILE}"
      The variable _KV_SAVE_CALLS should equal 1
      The value "$(session_prog_and_lang)" should equal "go,none"
    End

    It "[Normal] T-CLI-MUS-17: no session.json with prog go -> prog and created_at written, created_at == updated_at"
      When call update_session my-ns/my-mod MM go
      The status should equal 0
      The stdout should include "Session updated: ${SESSION_FILE}"
      The value "$(_session_query 'keys')" should equal '["active","created_at","modules","prog","updated_at"]'
      The value "$(_session_query '.prog')" should equal '"go"'
      The value "$(_session_query '.created_at == .updated_at')" should equal "true"
    End

    It "[Normal] T-CLI-MUS-18: existing entry of the same module -> replaced, no created_at, prog or lang added"
      _write_session_fixture '{"modules":{"my-ns/my-mod":{"current_step":"spec","completed":["module","req"],"documents":{"req":"x.md"},"test_scope":"OLD","extra":1}}}'
      When call update_session my-ns/my-mod MM
      The status should equal 0
      The stdout should include "Session updated: ${SESSION_FILE}"
      The value "$(_session_query '.modules["my-ns/my-mod"]')" should equal "$_SESSION_MODULE_ENTRY"
      The value "$(_session_query '[has("created_at"), has("prog"), has("lang")]')" should equal '[false,false,false]'
    End

    It "[Normal] T-CLI-MUS-19: other top-level keys and module entries -> kept with their JSON values and types"
      local input='{"ai_model":"opus","count":2,"flag":false,"nested":{"a":[1,null]},"modules":{"old/mod":{"current_step":"req","completed":["module","req"],"documents":{"req":"x.md"},"test_scope":"OM"}}}'
      local kept='[.ai_model, .count, .flag, .nested, .modules["old/mod"]]'
      _write_session_fixture "$input"
      When call update_session my-ns/my-mod MM
      The status should equal 0
      The stdout should include "Session updated: ${SESSION_FILE}"
      The value "$(_session_query "$kept")" should equal "$(jq_read -c "$kept" <<<"$input")"
      The value "$(_session_query '.modules["my-ns/my-mod"]')" should equal "$_SESSION_MODULE_ENTRY"
    End
  End

  Describe "When: unusual stored values"
    It "[Edge] T-CLI-MUS-20: non-string prog counts as absent -> prog go, legacy lang python removed"
      _write_session_fixture '{"prog":1,"lang":"python"}'
      When call update_session my-ns/my-mod MM go
      The status should equal 0
      The stdout should include "Session updated: ${SESSION_FILE}"
      The value "$(session_prog_and_lang)" should equal "go,none"
    End

    It "[Edge] T-CLI-MUS-21: modules null -> treated as empty, holds only the new entry"
      _write_session_fixture '{"modules":null}'
      When call update_session my-ns/my-mod MM
      The status should equal 0
      The stdout should include "Session updated: ${SESSION_FILE}"
      The value "$(_session_query '.modules')" should equal "{\"my-ns/my-mod\":${_SESSION_MODULE_ENTRY}}"
    End
  End

  Describe "When: error cases (session_save fails)"
    It "[Error] T-CLI-MUS-03: existing session.json + session_save fails -> Error on stderr, status 1, no summary, content unchanged, no tmp left"
      _write_session_fixture "$_SESSION_EXISTING"
      _mock_session_save_fail
      When call update_session my-ns/my-mod MM
      The status should equal 1
      The stderr should include "Error: update_session: failed to write: ${SESSION_FILE}"
      The stdout should not include "Session updated"
      The contents of file "$SESSION_FILE" should equal "$_SESSION_EXISTING"
      The value "$(_list_session_tmp)" should be blank
    End

    It "[Error] T-CLI-MUS-04: no session.json + session_save fails -> Error on stderr, status 1, no summary, no file created, no tmp left"
      _mock_session_save_fail
      When call update_session my-ns/my-mod MM
      The status should equal 1
      The stderr should include "Error: update_session: failed to write: ${SESSION_FILE}"
      The stdout should not include "Session updated"
      The path "$SESSION_FILE" should not be exist
      The value "$(_list_session_tmp)" should be blank
    End
  End

  Describe "When: error cases (session_save fails on a legacy session)"
    It "[Error] T-CLI-MUS-12: lang python with prog go + session_save fails -> Error on stderr, status 1, no summary, content unchanged (lang kept), no tmp left"
      _write_session_fixture '{"active":null,"lang":"python"}'
      _mock_session_save_fail
      When call update_session my-ns/my-mod MM go
      The status should equal 1
      The stderr should include "Error: update_session: failed to write: ${SESSION_FILE}"
      The stdout should not include "Session updated"
      The contents of file "$SESSION_FILE" should equal '{"active":null,"lang":"python"}'
      The value "$(_list_session_tmp)" should be blank
    End
  End

  Describe "When: edge cases (real write failure / boundary input)"
    It "[Edge] T-CLI-MUS-05: session.json is not valid JSON -> Error on stderr, status 1, no summary, content unchanged, no tmp left"
      _write_session_fixture "not json"
      When call update_session my-ns/my-mod MM
      The status should equal 1
      The stderr should include "Error: update_session: failed to write: ${SESSION_FILE}"
      The stdout should not include "Session updated"
      The contents of file "$SESSION_FILE" should equal "not json"
      The value "$(_list_session_tmp)" should be blank
    End

    It "[Edge] T-CLI-MUS-06: SESSION_FILE is a directory -> Error on stderr, status 1, no summary, directory kept empty, no tmp left"
      mkdir "$SESSION_FILE"
      When call update_session my-ns/my-mod MM
      The status should equal 1
      The stderr should include "Error: update_session: failed to write: ${SESSION_FILE}"
      The stdout should not include "Session updated"
      The path "$SESSION_FILE" should be directory
      The value "$(ls -A "$SESSION_FILE")" should be blank
      The value "$(_list_session_tmp)" should be blank
    End

    It "[Error] T-CLI-MUS-22: modules is an array -> Error on stderr, status 1, no summary, content unchanged, no tmp left"
      _write_session_fixture '{"modules":[]}'
      When call update_session my-ns/my-mod MM
      The status should equal 1
      The stderr should include "Error: update_session: failed to write: ${SESSION_FILE}"
      The stdout should not include "Session updated"
      The contents of file "$SESSION_FILE" should equal '{"modules":[]}'
      The value "$(_list_session_tmp)" should be blank
    End

    It "[Edge] T-CLI-MUS-07: session.json is {} -> status 0, active/modules created, updated_at ISO UTC, no tmp left"
      _write_session_fixture '{}'
      When call update_session my-ns/my-mod MM
      The status should equal 0
      The stdout should include "Session updated: ${SESSION_FILE}"
      The value "$(_session_query '{active, modules}')" should equal "{\"active\":\"my-ns/my-mod\",\"modules\":{\"my-ns/my-mod\":${_SESSION_MODULE_ENTRY}}}"
      # shellcheck disable=SC2016
      The value "$(_session_query --arg re "$_ISO_UTC_PATTERN" '.updated_at | test($re)')" should equal "true"
      The value "$(_list_session_tmp)" should be blank
    End
  End
End

# main stops with exit 1 when update_session fails to write session.json.
Describe "T-CLI-MUM: module.sh: main (update_session failure)"
  Before "_load_script_with_mocks" "_setup_session"
  After "_teardown_session"

  Describe "When: error cases (update_session fails)"
    # update_session is the last step of main today, so this passes with or
    # without `|| exit 1`; it guards against steps added after update_session.
    It "[Error] T-CLI-MUM-01: update_session returns 1 -> main exits with status 1"
      _stub_main_steps_before_session
      # shellcheck disable=SC2329
      update_session() { return 1; }
      When run main my-ns/my-mod
      The status should equal 1
    End
  End
End

# switch_session switches the active module of an existing session.json and
# keeps every module entry (progress) as it is.
Describe "T-CLI-MSS: module.sh: switch_session"
  Before "_load_script_with_mocks" "_setup_session" "init_vars"
  After "_teardown_session"

  Describe "When: normal cases"
    It "[Normal] T-CLI-MSS-01: switch ns/a -> ns/b -> active is ns/b, both module entries unchanged"
      _write_switch_fixture
      When call switch_session ns/b
      The status should equal 0
      The stdout should be present
      The value "$(_session_query '.active')" should equal '"ns/b"'
      The value "$(_session_query '.modules')" should equal "$_SESSION_SWITCH_MODULES"
    End

    It "[Normal] T-CLI-MSS-02: switch -> updated_at refreshed (ISO UTC), created_at kept"
      _write_switch_fixture
      When call switch_session ns/b
      The status should equal 0
      The stdout should be present
      # shellcheck disable=SC2016
      The value "$(_session_query --arg re "$_ISO_UTC_PATTERN" '.updated_at | test($re) and . != "2026-01-01T00:00:00Z"')" should equal "true"
      The value "$(_session_query '.created_at')" should equal '"2026-01-01T00:00:00Z"'
    End

    It "[Normal] T-CLI-MSS-03: switch -> 'Switched active module: ns/b' on stdout, stderr empty"
      _write_switch_fixture
      When call switch_session ns/b
      The status should equal 0
      The stdout should include "Switched active module: ns/b"
      The stderr should be blank
    End

    It "[Normal] T-CLI-MSS-08: write_json_file fails -> not used, switch succeeds, updated_at refreshed, no tmp left"
      _write_switch_fixture
      _mock_write_json_file_fail
      When call switch_session ns/b
      The status should equal 0
      The stdout should equal "Switched active module: ns/b"
      The stderr should be blank
      The value "$(_session_query '.active')" should equal '"ns/b"'
      # shellcheck disable=SC2016
      The value "$(_session_query --arg re "$_ISO_UTC_PATTERN" '.updated_at | test($re) and . != "2026-01-01T00:00:00Z"')" should equal "true"
      The value "$(_list_session_tmp)" should be blank
    End

    It "[Normal] T-CLI-MSS-09: session with extra keys -> only active and updated_at change, no prog added, lang kept"
      local input="{\"active\":\"ns/a\",\"lang\":\"python\",\"ai_model\":\"sonnet\",\"extra\":{\"k\":[1,true,null]},\"modules\":${_SESSION_SWITCH_MODULES},\"created_at\":\"2026-01-01T00:00:00Z\",\"updated_at\":\"2026-01-01T00:00:00Z\"}"
      local others='del(.active, .updated_at)'
      _write_session_fixture "$input"
      When call switch_session ns/b
      The status should equal 0
      The stdout should include "Switched active module: ns/b"
      The value "$(_session_query "$others")" should equal "$(jq_read -c "$others" <<<"$input")"
    End
  End

  Describe "When: error cases"
    It "[Error] T-CLI-MSS-04: no session.json -> status 1, stderr says session not found and names --force, no session.json created"
      When call switch_session ns/b
      The status should equal 1
      The stderr should include "Error: switch_session: session not found: ${SESSION_FILE} (use --force to create the module)"
      The stdout should not include "Switched"
      The path "$SESSION_FILE" should not be exist
    End

    It "[Error] T-CLI-MSS-05: no entry for ns/c -> status 1, stderr names ns/c and --force, session.json byte-identical"
      _write_switch_fixture
      When call switch_session ns/c
      The status should equal 1
      The stderr should include "Error: switch_session: no module entry for ns/c in ${SESSION_FILE} (use --force to create the module)"
      The stdout should not include "Switched"
      The contents of file "$SESSION_FILE" should equal "$_SESSION_SWITCH"
    End

    It "[Error] T-CLI-MSS-07: session_save fails -> Error on stderr, status 1, no summary, content unchanged, no tmp left"
      _write_switch_fixture
      _mock_session_save_fail
      When call switch_session ns/b
      The status should equal 1
      The stderr should include "Error: switch_session: failed to write: ${SESSION_FILE}"
      The stdout should not include "Switched active module"
      The contents of file "$SESSION_FILE" should equal "$_SESSION_SWITCH"
      The value "$(_list_session_tmp)" should be blank
    End

    It "[Error] T-CLI-MSS-10: kv_has returns 1 -> status 1, stderr says no module entry, session.json unchanged"
      _write_switch_fixture
      stub_kv_has 1
      When call switch_session ns/b
      The status should equal 1
      The stderr should include "Error: switch_session: no module entry for ns/b in ${SESSION_FILE} (use --force to create the module)"
      The stdout should not include "Switched"
      The contents of file "$SESSION_FILE" should equal "$_SESSION_SWITCH"
      The variable _KV_HAS_ARGS should equal "${SESSION_FILE} ns/b modules"
    End
  End

  Describe "When: edge cases"
    It "[Edge] T-CLI-MSS-12: session.json is not valid JSON -> status 1, stderr says no module entry, content unchanged"
      _write_session_fixture "not json"
      When call switch_session ns/b
      The status should equal 1
      The stderr should include "Error: switch_session: no module entry for ns/b in ${SESSION_FILE} (use --force to create the module)"
      The stdout should not include "Switched"
      The contents of file "$SESSION_FILE" should equal "not json"
    End

    It "[Error] T-CLI-MSS-13: modules is an array -> status 1, stderr says no module entry, content unchanged"
      _write_session_fixture '{"active":"ns/a","modules":[]}'
      When call switch_session ns/b
      The status should equal 1
      The stderr should include "Error: switch_session: no module entry for ns/b in ${SESSION_FILE} (use --force to create the module)"
      The stdout should not include "Switched"
      The contents of file "$SESSION_FILE" should equal '{"active":"ns/a","modules":[]}'
    End

    It "[Edge] T-CLI-MSS-06: switch to the already-active ns/a -> status 0, active stays ns/a, modules unchanged"
      _write_switch_fixture
      When call switch_session ns/a
      The status should equal 0
      The stdout should include "Switched active module: ns/a"
      The value "$(_session_query '.active')" should equal '"ns/a"'
      The value "$(_session_query '.modules')" should equal "$_SESSION_SWITCH_MODULES"
    End

    It "[Edge] T-CLI-MSS-11: entry whose value is null -> switches, modules unchanged"
      _write_session_fixture '{"active":"ns/a","modules":{"ns/a":{"current_step":"req"},"ns/b":null}}'
      When call switch_session ns/b
      The status should equal 0
      The stdout should include "Switched active module: ns/b"
      The value "$(_session_query '.active')" should equal '"ns/b"'
      The value "$(_session_query '.modules')" should equal '{"ns/a":{"current_step":"req"},"ns/b":null}'
    End
  End
End
