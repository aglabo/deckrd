#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/session.unit.spec.sh
# @(#) : ShellSpec tests for session.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090
# cspell:words

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${DECKRD_LIB_DIR}/session.lib.sh"
. "$SCRIPT"

# Schema used in tests
SESSION_SCHEMA_TEST="
active|false
ai_model|sonnet
lang|en
"

# Helper: session.json normalized with sorted keys, for structural comparison
session_json_sorted() {
  jq -c -S . "${DECKRD_LOCAL}/session.json"
}

# Helper: write session.json and keep a copy to compare with
_write_session() {
  printf '%s' "$1" | tee "${DECKRD_LOCAL}/session.orig" >"${DECKRD_LOCAL}/session.json"
}

Describe "session.sh"

  Describe "T-LIB-SINI: session_init"
    Describe "Given: a schema is registered"
      Before "declare -gA BUF=()"

      Describe "When: session_init is called"
        It "Then: [Normal] T-LIB-SINI-01: the schema is registered in _KV_SCHEMA"
          session_init BUF "$SESSION_SCHEMA_TEST"
          When call test -n "${_KV_SCHEMA[BUF]}"
          The status should equal 0
        End

        It "Then: [Normal] T-LIB-SINI-02: the default value false of active is set"
          session_init BUF "$SESSION_SCHEMA_TEST"
          When call session_get BUF "active"
          The status should equal 0
          The output should equal "false"
        End

        It "Then: [Normal] T-LIB-SINI-03: the SESSION_SCHEMA name is not defined"
          When call declare -p SESSION_SCHEMA
          The status should equal 1
          The stderr should include "not found"
        End
      End
    End
  End

  Describe "T-LIB-SGS: session_get / session_set"
    Before "declare -gA BUF=(); session_init BUF \"$SESSION_SCHEMA_TEST\""

    Describe "Given: a key is set in BUF"
      Before "session_set BUF active my-project"

      Describe "When: session_get is called"
        It "Then: [Normal] T-LIB-SGS-01: returns the value that was set"
          When call session_get BUF "active"
          The status should equal 0
          The output should equal "my-project"
        End

        It "Then: [Error] T-LIB-SGS-02: a key outside the schema returns exit 1"
          When call session_get BUF "no_such_key"
          The status should equal 1
          The stderr should include "Error:"
        End
      End
    End

    Describe "When: session_set is called"
      It "Then: [Normal] T-LIB-SGS-04: can overwrite an existing key"
        session_set BUF "lang" "first"
        session_set BUF "lang" "second"
        When call session_get BUF "lang"
        The status should equal 0
        The output should equal "second"
      End

      It "Then: [Normal] T-LIB-SGS-05: can set an empty string"
        session_set BUF "lang" ""
        When call session_get BUF "lang"
        The status should equal 0
        The output should equal ""
      End

      It "Then: [Normal] T-LIB-SGS-06: an omitted value stores the schema default"
        session_set BUF "lang" "ja"
        session_set BUF "lang"
        When call session_get BUF "lang"
        The status should equal 0
        The output should equal "en"
      End

      It "Then: [Error] T-LIB-SGS-07: an omitted value on a key outside the schema returns exit 1"
        When call session_set BUF "no_such_key"
        The status should equal 1
        The stderr should include "Error:"
      End
    End

    Describe "When: boundary arguments are given"
      It "Then: [Edge] T-LIB-SGS-09: whitespace around a value is kept"
        session_set BUF "lang" "  ja  "
        When call session_get BUF "lang"
        The output should equal "  ja  "
      End

      It "Then: [Error] T-LIB-SGS-08: an empty key returns 1"
        When call session_get BUF ""
        The status should equal 1
        The stderr should include "must not be empty"
      End
    End
  End

  Describe "T-LIB-SLOAD: session_load"
    _load_then_get_active() { session_load "$1" BUF "${@:2}" && session_get BUF "active"; }

    Describe "Given: a buffer with no schema registered"
      Before "setup_deckrd_tmpdir; declare -gA UNREGISTERED=([active]=stale)"
      After "teardown_deckrd_tmpdir"

      _get_unregistered_active() { printf '%s\n' "${UNREGISTERED[active]}"; }
      Describe "When: session_load is called"
        It "Then: [Error] T-LIB-SLOAD-01: returns exit 1, reports the missing schema and changes nothing [N-128-03]"
          _write_session '{"active":"x"}'
          When call session_load "${DECKRD_LOCAL}/session.json" UNREGISTERED
          The status should equal 1
          The stderr should include "Error:"
          The stderr should include "schema not registered"
          The result of function _get_unregistered_active should equal "stale"
          The result of function _session_unchanged should be successful
        End
      End
    End

    Describe "Given: the session file does not exist"
      Before "declare -gA BUF=(); session_init BUF \"$SESSION_SCHEMA_TEST\""

      Describe "When: session_load is called"
        It "Then: [Normal] T-LIB-SLOAD-03: returns exit 0 and restores the default over a set value"
          session_set BUF "active" "stale"
          session_load "/tmp/deckrd-nonexistent_session_$$" BUF
          When call session_get BUF "active"
          The status should equal 0
          The output should equal "false"
        End
      End
    End

    Describe "Given: a valid JSON file exists"
      Before "setup_deckrd_tmpdir; declare -gA BUF=(); session_init BUF \"$SESSION_SCHEMA_TEST\""
      After "teardown_deckrd_tmpdir"

      Describe "When: session_load is called"
        It "Then: [Normal] T-LIB-SLOAD-05: the active key is loaded"
          printf '{"active":"my-project","ai_model":"opus","lang":"ja"}' \
            > "${DECKRD_LOCAL}/session.kv"
          session_load "${DECKRD_LOCAL}/session.kv" BUF
          When call session_get BUF "active"
          The status should equal 0
          The output should equal "my-project"
        End

        It "Then: [Normal] T-LIB-SLOAD-08: a key absent from the JSON becomes its default value"
          printf '{"active":"only-active"}' \
            > "${DECKRD_LOCAL}/session.kv"
          session_load "${DECKRD_LOCAL}/session.kv" BUF
          When call session_get BUF "ai_model"
          The status should equal 0
          The output should equal "sonnet"
        End
      End

      Describe "When: session_load is called with a .json-extension path"
        It "Then: [Normal] T-LIB-SLOAD-10: the .json file is read and the sibling .kv store is ignored"
          printf '{"active":"from-kv"}' > "${DECKRD_LOCAL}/session.kv"
          printf '{"active":"from-json"}' > "${DECKRD_LOCAL}/session.json"
          session_load "${DECKRD_LOCAL}/session.json" BUF
          When call session_get BUF "active"
          The status should equal 0
          The output should equal "from-json"
        End

        It "Then: [Edge] T-LIB-SLOAD-11: a .json file without a .kv store is read"
          printf '{"active":"from-json"}' > "${DECKRD_LOCAL}/session.json"
          When call _load_then_get_active "${DECKRD_LOCAL}/session.json"
          The status should equal 0
          The output should equal "from-json"
        End
      End
    End

    Describe "Given: a 0-byte session file"
      Before "setup_deckrd_tmpdir; declare -gA BUF=(); session_init BUF \"$SESSION_SCHEMA_TEST\"; session_set BUF ai_model opus"
      After "teardown_deckrd_tmpdir"

      _get_empty_ai_model() { session_get BUF "ai_model"; }

      It "Then: [Error] T-LIB-SLOAD-09: loading returns 1 and keeps the current value"
        : >"${DECKRD_LOCAL}/session.kv"
        When call session_load "${DECKRD_LOCAL}/session.kv" BUF
        The status should equal 1
        The stderr should equal "Error: kv_load: no JSON content in file '${DECKRD_LOCAL}/session.kv'"
        The result of function _get_empty_ai_model should equal "opus"
      End
    End

    Describe "Given: a JSON file to load by segments"
      Before "setup_deckrd_tmpdir; declare -gA BUF=(); session_init BUF \"$SESSION_SCHEMA_TEST\""
      After "teardown_deckrd_tmpdir"

      Describe "When: session_load is called with segments"
        It "Then: [Normal] T-LIB-SLOAD-12: one segment selects a nested object"
          printf '{"active":"top","m":{"active":"nested"}}' > "${DECKRD_LOCAL}/s.json"
          When call _load_then_get_active "${DECKRD_LOCAL}/s.json" m
          The status should equal 0
          The output should equal "nested"
        End

        It "Then: [Normal] T-LIB-SLOAD-13: several segments are walked in the given order"
          printf '{"a":{"b":{"active":"ab"}},"b":{"a":{"active":"ba"}}}' > "${DECKRD_LOCAL}/s.json"
          When call _load_then_get_active "${DECKRD_LOCAL}/s.json" a b
          The status should equal 0
          The output should equal "ab"
        End
      End

      Describe "When: session_load is called with a path without an extension"
        It "Then: [Normal] T-LIB-SLOAD-14: the file is read, not its .kv sibling"
          printf '{"active":"plain"}' > "${DECKRD_LOCAL}/state"
          printf '{"active":"kv"}' > "${DECKRD_LOCAL}/state.kv"
          When call _load_then_get_active "${DECKRD_LOCAL}/state"
          The status should equal 0
          The output should equal "plain"
        End
      End

      Describe "When: session_load is called on a file with a key outside the schema"
        It "Then: [Normal] T-LIB-SLOAD-15: the key is ignored and the load succeeds"
          printf '{"active":"p","extra":"x"}' > "${DECKRD_LOCAL}/s.json"
          When call _load_then_get_active "${DECKRD_LOCAL}/s.json"
          The status should equal 0
          The output should equal "p"
          The stderr should equal ""
        End
      End

      Describe "When: session_load is called with a segment that the shell could alter"
        It "Then: [Edge] T-LIB-SLOAD-16: a segment containing a space stays one segment"
          printf '{"my mod":{"active":"spaced"},"my":{"mod":{"active":"split"}}}' > "${DECKRD_LOCAL}/s.json"
          When call _load_then_get_active "${DECKRD_LOCAL}/s.json" "my mod"
          The status should equal 0
          The output should equal "spaced"
        End

        It "Then: [Edge] T-LIB-SLOAD-17: a glob character segment is not expanded"
          printf '{"*":{"active":"star"}}' > "${DECKRD_LOCAL}/s.json"
          cd "${DECKRD_LOCAL}" || return 1
          When call _load_then_get_active s.json "*"
          The status should equal 0
          The output should equal "star"
        End

        It "Then: [Edge] T-LIB-SLOAD-18: an empty string segment is a literal key, not dropped"
          printf '{"active":"top","":{"active":"empty-key"}}' > "${DECKRD_LOCAL}/s.json"
          When call _load_then_get_active "${DECKRD_LOCAL}/s.json" ""
          The status should equal 0
          The output should equal "empty-key"
        End
      End
    End

    Describe "Given: an unloadable session file"
      Before "setup_deckrd_tmpdir; declare -gA BUF=(); session_init BUF \"$SESSION_SCHEMA_TEST\"; session_set BUF active stale"
      After "teardown_deckrd_tmpdir"

      _get_active() { session_get BUF "active"; }

      Describe "When: session_load is called"
        Describe "Then: [N-128-03] - returns 1 and changes nothing"
          It "[Error] T-LIB-SLOAD-19: invalid JSON is reported"
            _write_session '{"active":'
            When call session_load "${DECKRD_LOCAL}/session.json" BUF
            The status should equal 1
            The stderr should include "Error: kv_load: invalid JSON file '${DECKRD_LOCAL}/session.json'"
            The result of function _get_active should equal "stale"
            The result of function _session_unchanged should be successful
          End

          It "[Error] T-LIB-SLOAD-20: a top-level array is rejected"
            _write_session '["a"]'
            When call session_load "${DECKRD_LOCAL}/session.json" BUF
            The status should equal 1
            The stderr should include "Error:"
            The stderr should include "top-level JSON array is not supported"
            The result of function _get_active should equal "stale"
            The result of function _session_unchanged should be successful
          End

          It "[Error] T-LIB-SLOAD-21: a non-object value on the segment path is rejected"
            _write_session '{"a":{"b":1}}'
            When call session_load "${DECKRD_LOCAL}/session.json" BUF a b
            The status should equal 1
            The stderr should include "Error:"
            The stderr should include "JSON number on the path is not an object"
            The result of function _get_active should equal "stale"
            The result of function _session_unchanged should be successful
          End
        End
      End
    End

    Describe "Given: a missing session file or segment path and stale values in BUF"
      Before "setup_deckrd_tmpdir; declare -gA BUF=(); session_init BUF \"$SESSION_SCHEMA_TEST\"; session_set BUF active stale; session_set BUF ai_model opus; session_set BUF lang ja"
      After "teardown_deckrd_tmpdir"

      _buf_values() { printf '%s %s %s\n' "$(session_get BUF active)" "$(session_get BUF ai_model)" "$(session_get BUF lang)"; }

      Describe "When: session_load is called"
        Describe "Then: [N-128-04] - returns 0 and loads all schema defaults"
          It "[Normal] T-LIB-SLOAD-22: a missing file with two segments loads the defaults and creates no file"
            When call session_load "${DECKRD_LOCAL}/missing.json" BUF modules auth
            The status should equal 0
            The stderr should equal ""
            The result of function _buf_values should equal "false sonnet en"
            The path "${DECKRD_LOCAL}/missing.json" should not be exist
          End

          It "[Normal] T-LIB-SLOAD-23: a missing segment path in an existing file loads the defaults"
            _write_session '{"active":"top","ai_model":"haiku","lang":"fr","modules":{"api":{"lang":"de"}}}'
            When call session_load "${DECKRD_LOCAL}/session.json" BUF modules auth
            The status should equal 0
            The stderr should equal ""
            The result of function _buf_values should equal "false sonnet en"
            The result of function _session_unchanged should be successful
          End

          It "[Edge] T-LIB-SLOAD-24: a missing file with no segment loads the defaults"
            When call session_load "${DECKRD_LOCAL}/missing.json" BUF
            The status should equal 0
            The stderr should equal ""
            The result of function _buf_values should equal "false sonnet en"
          End
        End
      End
    End
  End

  Describe "T-LIB-SSAVE: session_save"
    Describe "Given: data is set in BUF"
      Before "setup_deckrd_tmpdir; declare -gA BUF=(); session_init BUF \"$SESSION_SCHEMA_TEST\""
      After "teardown_deckrd_tmpdir"

      _json_exists_kv_absent() { [[ -f "$1/session.json" && ! -e "$1/session.kv" ]]; }

      Describe "When: session_save is called"
        It "Then: [Normal] T-LIB-SSAVE-02: the directory is created automatically"
          session_set BUF "active" "testproj"
          session_save "${DECKRD_LOCAL}/nested/dir/session" BUF
          When call test -f "${DECKRD_LOCAL}/nested/dir/session"
          The status should equal 0
        End

        It "Then: [Normal] T-LIB-SSAVE-04: a .json-extension path creates that file and no .kv file"
          session_set BUF "active" "testproj"
          session_save "${DECKRD_LOCAL}/session.json" BUF
          When call _json_exists_kv_absent "${DECKRD_LOCAL}"
          The status should equal 0
        End
      End
    End
    Describe "Given: a buffer with no schema registered"
      Before "setup_deckrd_tmpdir; declare -gA UNREGISTERED=([active]=stale)"
      After "teardown_deckrd_tmpdir"

      It "Then: [Error] T-LIB-SSAVE-05: returns 1, reports the missing schema and keeps the file [N-128-03]"
        _write_session '{"active":"x"}'
        When call session_save "${DECKRD_LOCAL}/session.json" UNREGISTERED
        The status should equal 1
        The stderr should include "Error:"
        The stderr should include "schema not registered"
        The result of function _session_unchanged should be successful
      End
    End

    Describe "Given: a JSON file to save by segments"
      Before "setup_deckrd_tmpdir; declare -gA BUF=(); session_init BUF \"$SESSION_SCHEMA_TEST\"; session_set BUF active p"
      After "teardown_deckrd_tmpdir"

      _save_then_print() { session_save "$1" BUF "${@:2}" && jq -cS . "$1"; }

      Describe "When: session_save is called with segments"
        It "Then: [Normal] T-LIB-SSAVE-06: one segment merges into a nested object"
          printf '{"top":1}' > "${DECKRD_LOCAL}/s.json"
          When call _save_then_print "${DECKRD_LOCAL}/s.json" m
          The status should equal 0
          The output should equal '{"m":{"active":"p","ai_model":"sonnet","lang":"en"},"top":1}'
        End

        It "Then: [Normal] T-LIB-SSAVE-07: several segments are walked in the given order"
          When call _save_then_print "${DECKRD_LOCAL}/s.json" a b
          The status should equal 0
          The output should equal '{"a":{"b":{"active":"p","ai_model":"sonnet","lang":"en"}}}'
        End
      End

      Describe "When: session_save is called with a path without an extension"
        It "Then: [Normal] T-LIB-SSAVE-08: the path is written and no .kv file is created"
          When call _save_then_print "${DECKRD_LOCAL}/state"
          The status should equal 0
          The output should equal '{"active":"p","ai_model":"sonnet","lang":"en"}'
          The path "${DECKRD_LOCAL}/state.kv" should not be exist
        End
      End

      Describe "When: session_save is called on a file with a key outside the schema"
        It "Then: [Normal] T-LIB-SSAVE-09: the key survives the save"
          printf '{"active":"old","extra":{"n":1}}' > "${DECKRD_LOCAL}/s.json"
          When call _save_then_print "${DECKRD_LOCAL}/s.json"
          The status should equal 0
          The output should equal '{"active":"p","ai_model":"sonnet","extra":{"n":1},"lang":"en"}'
        End
      End

      Describe "When: session_save is called with a segment that the shell could alter"
        It "Then: [Edge] T-LIB-SSAVE-10: a segment containing a space stays one segment"
          When call _save_then_print "${DECKRD_LOCAL}/s.json" "my mod"
          The status should equal 0
          The output should equal '{"my mod":{"active":"p","ai_model":"sonnet","lang":"en"}}'
        End

        It "Then: [Edge] T-LIB-SSAVE-11: a glob character segment is not expanded"
          : > "${DECKRD_LOCAL}/f1"
          cd "${DECKRD_LOCAL}" || return 1
          When call _save_then_print s.json "*"
          The status should equal 0
          The output should equal '{"*":{"active":"p","ai_model":"sonnet","lang":"en"}}'
        End

        It "Then: [Edge] T-LIB-SSAVE-12: an empty string segment is a literal key, not dropped"
          When call _save_then_print "${DECKRD_LOCAL}/s.json" ""
          The status should equal 0
          The output should equal '{"":{"active":"p","ai_model":"sonnet","lang":"en"}}'
        End
      End
    End


    Describe "Given: a session file that cannot be saved"
      Before "setup_deckrd_tmpdir; declare -gA BUF=(); session_init BUF \"$SESSION_SCHEMA_TEST\""
      After "teardown_deckrd_tmpdir"

      Describe "When: session_save is called"
        Describe "Then: [N-128-03] - returns 1 and keeps the file"
          It "[Error] T-LIB-SSAVE-13: invalid JSON is reported"
            _write_session '{"active":'
            When call session_save "${DECKRD_LOCAL}/session.json" BUF
            The status should equal 1
            The stderr should include "Error: kv_save: invalid JSON file '${DECKRD_LOCAL}/session.json'"
            The result of function _session_unchanged should be successful
          End

          It "[Error] T-LIB-SSAVE-14: a top-level array is rejected"
            _write_session '["a"]'
            When call session_save "${DECKRD_LOCAL}/session.json" BUF
            The status should equal 1
            The stderr should include "Error: kv_save: JSON array on the path is not an object"
            The result of function _session_unchanged should be successful
          End

          It "[Error] T-LIB-SSAVE-15: a non-object value on the segment path is rejected"
            _write_session '{"a":{"b":1}}'
            When call session_save "${DECKRD_LOCAL}/session.json" BUF a b
            The status should equal 1
            The stderr should include "Error: kv_save: JSON number on the path is not an object"
            The result of function _session_unchanged should be successful
          End
        End
      End
    End

    Describe "Given: defaults loaded from a missing file or segment path"
      Before "setup_deckrd_tmpdir; declare -gA BUF=(); session_init BUF \"$SESSION_SCHEMA_TEST\""
      After "teardown_deckrd_tmpdir"

      _load_save_then_print() { session_load "$1" BUF "${@:2}" && session_save "$1" BUF "${@:2}" && jq -cS . "$1"; }

      Describe "When: session_save is called"
        Describe "Then: [N-128-04] - returns 0 and creates what is missing"
          It "[Normal] T-LIB-SSAVE-16: a missing file and its parent directory are created for two segments"
            When call _load_save_then_print "${DECKRD_LOCAL}/nested/new.json" modules auth
            The status should equal 0
            The stderr should equal ""
            The output should equal '{"modules":{"auth":{"active":"false","ai_model":"sonnet","lang":"en"}}}'
          End

          It "[Normal] T-LIB-SSAVE-17: a missing segment path is created and other values are kept"
            _write_session '{"lang":"fr","num":3}'
            When call _load_save_then_print "${DECKRD_LOCAL}/session.json" modules auth
            The status should equal 0
            The stderr should equal ""
            The output should equal '{"lang":"fr","modules":{"auth":{"active":"false","ai_model":"sonnet","lang":"en"}},"num":3}'
          End

          It "[Edge] T-LIB-SSAVE-18: a missing file with no segment is created with the defaults"
            When call _load_save_then_print "${DECKRD_LOCAL}/new.json"
            The status should equal 0
            The stderr should equal ""
            The output should equal '{"active":"false","ai_model":"sonnet","lang":"en"}'
          End
        End
      End
    End

    Describe "Given: a save -> load round trip"
      Before "setup_deckrd_tmpdir; declare -gA BUF=(); session_init BUF \"$SESSION_SCHEMA_TEST\""
      After "teardown_deckrd_tmpdir"

      Describe "When: load after save"
        It "Then: [Normal] T-LIB-SSAVE-03: the value of active is restored"
          session_set BUF "active" "roundtrip-proj"
          session_set BUF "ai_model" "claude-3-5"
          session_set BUF "lang" "ja"
          session_save "${DECKRD_LOCAL}/session" BUF
          unset BUF
          declare -gA BUF
          session_init BUF "$SESSION_SCHEMA_TEST"
          session_load "${DECKRD_LOCAL}/session" BUF
          When call session_get BUF "active"
          The status should equal 0
          The output should equal "roundtrip-proj"
        End
      End
    End
  End

  Describe "T-LIB-SMIG: session_migrate_lang_to_prog"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    # Helper: entries of DECKRD_LOCAL (including dotfiles), for leftover-file checks
    session_dir_entries() {
      ls -A "${DECKRD_LOCAL}"
    }

    Describe "Given: a session.json whose lang holds a programming language and that has no prog"
      Describe "When: session_migrate_lang_to_prog is called"
        Describe "Then: migrates lang to prog"
          It "[Normal] T-LIB-SMIG-02: all keys other than lang are kept"
            printf '%s' '{"active":"deckrd/core","ai_model":"sonnet","lang":"go","modules":["deckrd/core"],"bdd_coder":{"enabled":true},"created_at":"2026-01-01T00:00:00Z"}' \
              > "${DECKRD_LOCAL}/session.json"
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The result of function session_json_sorted should equal '{"active":"deckrd/core","ai_model":"sonnet","bdd_coder":{"enabled":true},"created_at":"2026-01-01T00:00:00Z","modules":["deckrd/core"],"prog":"go"}'
          End

          It "[Normal] T-LIB-SMIG-17: the notice line on stderr matches the wording exactly"
            printf '{"lang":"python"}' > "${DECKRD_LOCAL}/session.json"
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The output should equal ""
            The stderr should equal "session: migrated programming language from 'lang' to 'prog' in ${DECKRD_LOCAL}/session.json"
          End
        End
      End
    End

    Describe "Given: a session.json that needs no migration"
      Describe "When: session_migrate_lang_to_prog is called"
        Describe "Then: does nothing, leaves the content unchanged, and returns 0"
          It "[Normal] T-LIB-SMIG-04: does not change anything when prog already exists"
            _write_session '{"lang":"typescript","prog":"go"}'
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The stderr should equal ""
            The result of function _session_unchanged should be successful
          End

          It "[Normal] T-LIB-SMIG-06: does not change anything when lang is the document language code ja"
            _write_session '{"lang":"ja"}'
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The stderr should equal ""
            The result of function _session_unchanged should be successful
          End
        End
      End
    End

    Describe "Given: session.json is missing or cannot be read as a JSON object"
      Describe "When: session_migrate_lang_to_prog is called"
        Describe "Then: reports an error and returns 1"
          It "[Error] T-LIB-SMIG-08: a nonexistent path returns 1 and creates no file"
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/missing.json"
            The status should equal 1
            The stderr should include "Error"
            The path "${DECKRD_LOCAL}/missing.json" should not be exist
          End

          It "[Error] T-LIB-SMIG-09: invalid JSON returns 1 and leaves the file unchanged"
            printf '{"lang":' > "${DECKRD_LOCAL}/session.json"
            before="$(cat "${DECKRD_LOCAL}/session.json")"
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The stderr should include "Error"
            The contents of file "${DECKRD_LOCAL}/session.json" should equal "$before"
          End
        End
      End
    End

    Describe "Given: a session.json with boundary or special values"
      Describe "When: session_migrate_lang_to_prog is called"
        Describe "Then: migrates only exact matches of the allow list"
          It "[Edge] T-LIB-SMIG-11: bash, the last entry of the allow list, is migrated"
            printf '{"lang":"bash"}' > "${DECKRD_LOCAL}/session.json"
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The stderr should be present
            The result of function session_json_sorted should equal '{"prog":"bash"}'
          End
        End
      End
    End

    Describe "Given: a directory that has only session.json"
      Describe "When: migrated with session_migrate_lang_to_prog"
        Describe "Then: writes through a temp file and leaves no leftovers"
          It "[Normal] T-LIB-SMIG-15: only session.json remains in the directory after migration"
            printf '{"lang":"rust"}' > "${DECKRD_LOCAL}/session.json"
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The stderr should be present
            The result of function session_json_sorted should equal '{"prog":"rust"}'
            The result of function session_dir_entries should equal "session.json"
          End
        End
      End
    End

    Describe "Given: a session.json that has been migrated once"
      Describe "When: session_migrate_lang_to_prog is called again"
        Describe "Then: the second call is a no-op (idempotent)"
          It "[Normal] T-LIB-SMIG-16: the second call returns 0 with empty stderr and the content stays as the first result"
            printf '{"lang":"typescript"}' > "${DECKRD_LOCAL}/session.json"
            session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json" 2>/dev/null
            after_first="$(cat "${DECKRD_LOCAL}/session.json")"
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The stderr should equal ""
            The contents of file "${DECKRD_LOCAL}/session.json" should equal "$after_first"
            The result of function session_json_sorted should equal '{"prog":"typescript"}'
          End
        End
      End
    End

    Describe "Given: a session.json that needs migration and an environment where writing fails"
      Describe "When: session_migrate_lang_to_prog is called"
        Describe "Then: prints an error line, returns 1, leaves the file unchanged, and leaves no tmp"
          It "[Error] T-LIB-SMIG-18: when mv fails, returns 1 with an error line, the content is unchanged and no tmp remains"
            printf '{"lang":"typescript"}' > "${DECKRD_LOCAL}/session.json"
            # shellcheck disable=SC2329
            mv() { return 1; }
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The stderr should equal "Error: session_migrate_lang_to_prog: failed to write: ${DECKRD_LOCAL}/session.json"
            The contents of file "${DECKRD_LOCAL}/session.json" should equal '{"lang":"typescript"}'
            The result of function session_dir_entries should equal "session.json"
          End
        End
      End
    End

    Describe "Given: a session.json holding JSON values of several types"
      Describe "When: session_migrate_lang_to_prog is called"
        Describe "Then: [T-02-01] - other keys keep their values"
          It "[Normal] T-LIB-SMIG-19: null, number and boolean are kept and an object prog is replaced"
            _write_session '{"lang":"go","prog":{"a":[1]},"active":null,"n":1,"flag":false}'
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The stderr should equal "session: migrated programming language from 'lang' to 'prog' in ${DECKRD_LOCAL}/session.json"
            The result of function session_json_sorted should equal '{"active":null,"flag":false,"n":1,"prog":"go"}'
          End
        End
      End
    End

    Describe "Given: a session.json whose prog is not a string and whose lang is a legacy language"
      Describe "When: session_migrate_lang_to_prog is called"
        Describe "Then: [T-01-03] - prog counts as absent"
          Parameters
            '01' '{"prog":5,"lang":"go"}'
            '02' '{"prog":["rust"],"lang":"go"}'
          End

          It "[Edge] T-LIB-SMIG-25-$1: content '$2' is migrated to prog go"
            _write_session "$2"
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The stderr should equal "session: migrated programming language from 'lang' to 'prog' in ${DECKRD_LOCAL}/session.json"
            The result of function session_json_sorted should equal '{"prog":"go"}'
          End
        End
      End
    End

    Describe "Given: a session.json whose lang is not a string"
      Describe "When: session_migrate_lang_to_prog is called"
        Describe "Then: [T-02-02] - a non-string lang is a no-op"
          It "[Edge] T-LIB-SMIG-20: an array lang returns 0 with empty stderr and keeps the file"
            _write_session '{"lang":["go"]}'
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The stderr should equal ""
            The result of function _session_unchanged should be successful
          End

          It "[Edge] T-LIB-SMIG-24: an object lang returns 0 with empty stderr and keeps the file"
            _write_session '{"lang":{"name":"go"}}'
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The stderr should equal ""
            The result of function _session_unchanged should be successful
          End
        End
      End
    End

    Describe "Given: a session.json that needs migration, written through the store"
      Describe "When: session_migrate_lang_to_prog is called"
        Describe "Then: [T-02-03] - the file is written through the store, once"
          _save_call_count() { wc -l <"${DECKRD_LOCAL}/save.log" | tr -d ' '; }

          It "[Normal] T-LIB-SMIG-21: migrates even when write_json_file fails"
            _write_session '{"lang":"go"}'
            # shellcheck disable=SC2329
            write_json_file() { return 1; }
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The stderr should be present
            The result of function session_json_sorted should equal '{"prog":"go"}'
          End

          It "[Normal] T-LIB-SMIG-22: one migration calls session_save exactly once"
            _write_session '{"lang":"go"}'
            # shellcheck disable=SC2329
            session_save() { echo call >>"${DECKRD_LOCAL}/save.log"; }
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The stderr should be present
            The result of function _save_call_count should equal "1"
          End
        End
      End
    End

    Describe "Given: a session.json that needs migration and a failing save"
      Describe "When: session_migrate_lang_to_prog is called"
        Describe "Then: [T-02-04] - a failed save is reported"
          It "[Error] T-LIB-SMIG-23: a failing session_save returns 1 with one Error line and keeps the file"
            _write_session '{"lang":"go"}'
            # shellcheck disable=SC2329
            session_save() { return 1; }
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The stderr should equal "Error: session_migrate_lang_to_prog: failed to write: ${DECKRD_LOCAL}/session.json"
            The result of function _session_unchanged should be successful
          End
        End
      End
    End

    Describe "Given: a lang that holds a language name followed by CR or a newline"
      Parameters
        '01' '{"lang":"go\r"}'
        '02' '{"lang":"go\n"}'
      End

      It "[Edge] T-LIB-SMIG-26-$1: content '$2' is not an exact match and the file is kept"
        _write_session "$2"
        When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
        The status should equal 0
        The stderr should equal ""
        The result of function _session_unchanged should be successful
      End
    End

    Describe "Given: a prog that holds only CR or a newline next to a legacy lang"
      Parameters
        '01' '{"prog":"\r","lang":"go"}'
        '02' '{"prog":"\n","lang":"go"}'
      End

      It "[Edge] T-LIB-SMIG-27-$1: content '$2' counts as having a prog and the file is kept"
        _write_session "$2"
        When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
        The status should equal 0
        The stderr should equal ""
        The result of function _session_unchanged should be successful
      End
    End

    It "[Edge] T-LIB-SMIG-28: CR and newlines in another key are kept by the migration"
      _write_session '{"lang":"go","note":"a\r\nb\n"}'
      When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
      The status should equal 0
      The stderr should be present
      The result of function session_json_sorted should equal '{"note":"a\r\nb\n","prog":"go"}'
    End
  End

  Describe "T-LIB-SLMN: session_lang_migration_needed"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Describe "Given: a session.json whose lang holds a programming language and that has no prog"
      Describe "When: session_lang_migration_needed is called"
        Describe "Then: returns 0 when migration is needed"
          It "[Normal] T-LIB-SLMN-01: lang=typescript returns 0 with no output and the file is unchanged"
            printf '{"active":"true","lang":"typescript"}' > "${DECKRD_LOCAL}/session.json"
            before="$(cat "${DECKRD_LOCAL}/session.json")"
            When call session_lang_migration_needed "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The output should equal ""
            The stderr should equal ""
            The contents of file "${DECKRD_LOCAL}/session.json" should equal "$before"
          End
        End
      End
    End

    Describe "Given: a session.json that is a JSON object and needs no migration"
      Describe "When: session_lang_migration_needed is called"
        Describe "Then: returns 1 when migration is not needed"
          It "[Normal] T-LIB-SLMN-02: returns 1 with no output when prog already exists"
            printf '{"lang":"typescript","prog":"go"}' > "${DECKRD_LOCAL}/session.json"
            When call session_lang_migration_needed "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The output should equal ""
            The stderr should equal ""
          End

          It "[Normal] T-LIB-SLMN-03: returns 1 with no output when lang is the document language code ja"
            printf '{"lang":"ja"}' > "${DECKRD_LOCAL}/session.json"
            When call session_lang_migration_needed "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The output should equal ""
            The stderr should equal ""
          End

          It "[Normal] T-LIB-SLMN-04: returns 1 with no output when there is no lang key"
            printf '{"active":"true"}' > "${DECKRD_LOCAL}/session.json"
            When call session_lang_migration_needed "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The output should equal ""
            The stderr should equal ""
          End
        End
      End
    End

    Describe "Given: session.json is missing or cannot be read as a JSON object"
      Describe "When: session_lang_migration_needed is called"
        Describe "Then: reports an error and returns 2"
          It "[Error] T-LIB-SLMN-05: a nonexistent path returns 2 and creates no file"
            When call session_lang_migration_needed "${DECKRD_LOCAL}/missing/session.json"
            The status should equal 2
            The output should equal ""
            The stderr should include "Error:"
            The path "${DECKRD_LOCAL}/missing/session.json" should not be exist
          End

          It "[Error] T-LIB-SLMN-06: a JSON array (not an object) returns 2"
            printf '["lang","typescript"]' > "${DECKRD_LOCAL}/session.json"
            When call session_lang_migration_needed "${DECKRD_LOCAL}/session.json"
            The status should equal 2
            The output should equal ""
            The stderr should include "Error:"
          End

          It "[Error] T-LIB-SLMN-07: invalid JSON (no closing bracket) returns 2"
            printf '{"lang":"typescript"' > "${DECKRD_LOCAL}/session.json"
            When call session_lang_migration_needed "${DECKRD_LOCAL}/session.json"
            The status should equal 2
            The output should equal ""
            The stderr should include "Error:"
          End
        End
      End
    End

    Describe "Given: a session.json with boundary or special values"
      Describe "When: session_lang_migration_needed is called"
        Describe "Then: only exact matches of the allow list need migration, and an empty file is an error"
          It "[Edge] T-LIB-SLMN-08: bash, the last entry of the allow list, returns 0 with no output"
            printf '{"lang":"bash"}' > "${DECKRD_LOCAL}/session.json"
            When call session_lang_migration_needed "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The output should equal ""
            The stderr should equal ""
          End

          It "[Edge] T-LIB-SLMN-09: typescripts, a prefix-only match, returns 1 with no output"
            printf '{"lang":"typescripts"}' > "${DECKRD_LOCAL}/session.json"
            When call session_lang_migration_needed "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The output should equal ""
            The stderr should equal ""
          End

          It "[Edge] T-LIB-SLMN-10: a 0-byte file returns 2 and stays 0 bytes"
            : > "${DECKRD_LOCAL}/session.json"
            When call session_lang_migration_needed "${DECKRD_LOCAL}/session.json"
            The status should equal 2
            The output should equal ""
            The stderr should include "Error:"
            The file "${DECKRD_LOCAL}/session.json" should be empty file
          End
        End
      End
    End

    Describe "Given: empty, null or padded inputs"
      Parameters
        '1' '  \n\t\n' 2
        '2' '{"lang":" go "}' 1
        '3' '{"lang":null}' 1
        '4' 'null' 2
        '5' '{"lang":"go","prog":""}' 0
        '6' '{"lang":"go","prog":null}' 0
        '7' '{"lang":"go","prog":5}' 0
        '8' '{"lang":""}' 1
        '9' '{"lang":"system"}' 1
        '10' '{"lang":"shell"}' 0
        '11' '{"lang":"Go"}' 1
      End

      It "[Edge] T-LIB-SLMN-16-$1: content '$2' returns $3"
        printf "$2" >"${DECKRD_LOCAL}/session.json"
        When call session_lang_migration_needed "${DECKRD_LOCAL}/session.json"
        The status should equal "$3"
        The output should equal ""
        if [ "$3" = 2 ]; then
          The stderr should include "Error:"
        else
          The stderr should equal ""
        fi
      End
    End

    Describe "Given: values whose JSON type or escapes decide the verdict"
      Describe "When: session_lang_migration_needed is called"
        Describe "Then: [T-01-01] - value types of prog and lang keep their verdict"
          It "[Edge] T-LIB-SLMN-17: an object prog counts as absent, returns 0 and keeps the file"
            _write_session '{"lang":"go","prog":{"a":1}}'
            When call session_lang_migration_needed "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The output should equal ""
            The stderr should equal ""
            The result of function _session_unchanged should be successful
          End

          It "[Edge] T-LIB-SLMN-18: a string \"null\" prog counts as present and returns 1"
            _write_session '{"lang":"go","prog":"null"}'
            When call session_lang_migration_needed "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The output should equal ""
            The stderr should equal ""
          End

          It "[Edge] T-LIB-SLMN-19: an array lang is not a language and returns 1 without a load error"
            _write_session '{"lang":["go"]}'
            When call session_lang_migration_needed "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The output should equal ""
            The stderr should equal ""
          End

          It "[Edge] T-LIB-SLMN-20: a lang with a trailing CR escape is not an exact match and returns 1"
            _write_session '{"lang":"go\r"}'
            When call session_lang_migration_needed "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The output should equal ""
            The stderr should equal ""
          End
        End

        Describe "Then: [T-01-02] - a rejected file gives exactly one Error line"
          It "[Error] T-LIB-SLMN-21: a top-level array returns 2 with one Error line"
            _write_session '["lang","go"]'
            When call session_lang_migration_needed "${DECKRD_LOCAL}/session.json"
            The status should equal 2
            The output should equal ""
            The stderr should equal "Error: session_lang_migration_needed: not a JSON object: ${DECKRD_LOCAL}/session.json"
          End

          It "[Error] T-LIB-SLMN-22: truncated JSON returns 2 with one Error line"
            _write_session '{"lang":"go"'
            When call session_lang_migration_needed "${DECKRD_LOCAL}/session.json"
            The status should equal 2
            The output should equal ""
            The stderr should equal "Error: session_lang_migration_needed: not a JSON object: ${DECKRD_LOCAL}/session.json"
          End
        End

        Describe "Then: [T-01-03] - the file is read through the store"
          It "[Error] T-LIB-SLMN-23: a failing session_load returns 2 with one Error line"
            _write_session '{"lang":"go"}'
            # shellcheck disable=SC2329
            session_load() { return 1; }
            When call session_lang_migration_needed "${DECKRD_LOCAL}/session.json"
            The status should equal 2
            The output should equal ""
            The stderr should equal "Error: session_lang_migration_needed: not a JSON object: ${DECKRD_LOCAL}/session.json"
          End
        End

        Describe "Then: [T-01-04] - a migration target is found through one load"
          _load_call_count() { wc -l <"${DECKRD_LOCAL}/load.log" | tr -d ' '; }

          It "[Normal] T-LIB-SLMN-24: returns 0 after exactly one session_load call"
            _write_session '{"lang":"go"}'
            eval "_orig_$(declare -f session_load)"
            # shellcheck disable=SC2329
            session_load() {
              echo call >>"${DECKRD_LOCAL}/load.log"
              _orig_session_load "$@"
            }
            When call session_lang_migration_needed "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The output should equal ""
            The stderr should equal ""
            The result of function _load_call_count should equal "1"
          End
        End
      End
    End
  End

  Describe "T-LIB-SSPR: session_set_prog"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Normal] T-LIB-SSPR-01: sets prog and keeps the other keys"
      _write_session '{"active":null,"prog":"typescript","modules":{}}'
      When call session_set_prog "${DECKRD_LOCAL}/session.json" go
      The status should equal 0
      The result of function session_json_sorted should equal '{"active":null,"modules":{},"prog":"go"}'
    End

    It "[Edge] T-LIB-SSPR-02: a missing file is a no-op and is not created"
      When call session_set_prog "${DECKRD_LOCAL}/session.json" go
      The status should equal 0
      The path "${DECKRD_LOCAL}/session.json" should not be exist
    End

    It "[Edge] T-LIB-SSPR-04: an empty language is stored as an empty string"
      _write_session '{"prog":"go"}'
      When call session_set_prog "${DECKRD_LOCAL}/session.json" ""
      The status should equal 0
      The result of function session_json_sorted should equal '{"prog":""}'
    End

    It "[Error] T-LIB-SSPR-07: invalid JSON returns 1 and keeps the file"
      _write_session '{"prog":'
      When call session_set_prog "${DECKRD_LOCAL}/session.json" go
      The status should equal 1
      The stderr should include "Error: session_set_prog"
      The contents of file "${DECKRD_LOCAL}/session.json" should equal '{"prog":'
    End

    It "[Normal] T-LIB-SSPR-08: a language key is an unrelated key and is kept"
      _write_session '{"active":null,"language":"go"}'
      When call session_set_prog "${DECKRD_LOCAL}/session.json" rust
      The status should equal 0
      The result of function session_json_sorted should equal '{"active":null,"language":"go","prog":"rust"}'
    End

    It "[Edge] T-LIB-SSPR-09: a null prog counts as absent, so a legacy lang python is deleted"
      _write_session '{"prog":null,"lang":"python"}'
      When call session_set_prog "${DECKRD_LOCAL}/session.json" go
      The status should equal 0
      The result of function session_json_sorted should equal '{"prog":"go"}'
    End

    It "[Edge] T-LIB-SSPR-12: a document-language lang without prog is kept"
      _write_session '{"lang":"ja"}'
      When call session_set_prog "${DECKRD_LOCAL}/session.json" go
      The status should equal 0
      The result of function session_json_sorted should equal '{"lang":"ja","prog":"go"}'
    End

    It "[Edge] T-LIB-SSPR-13: a programming-language lang next to an existing prog is kept"
      _write_session '{"prog":"rust","lang":"go"}'
      When call session_set_prog "${DECKRD_LOCAL}/session.json" python
      The status should equal 0
      The result of function session_json_sorted should equal '{"lang":"go","prog":"python"}'
    End

    It "[Error] T-LIB-SSPR-11: a 0-byte session.json returns 1, stays 0 bytes, leaves no tmp, and reports nothing on stdout"
      : > "${DECKRD_LOCAL}/session.json"
      When call session_set_prog "${DECKRD_LOCAL}/session.json" go
      The status should equal 1
      The output should equal ""
      The stderr should include "Error: session_set_prog: failed to write"
      The path "${DECKRD_LOCAL}/session.json" should be empty file
      The value "$(find "${DECKRD_LOCAL}" -name '*.tmp.*')" should be blank
    End

    Describe "Given: a session.json that is not a JSON object"
      Parameters
        "01" 'null' "JSON null"
        "02" '[1,2]' "a JSON array"
      End

      It "[Error] T-LIB-SSPR-16-$1: $3 returns 1 and keeps the file"
        _write_session "$2"
        When call session_set_prog "${DECKRD_LOCAL}/session.json" go
        The status should equal 1
        The stderr should include "Error: session_set_prog"
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "$2"
      End
    End

    It "[Error] T-LIB-SSPR-17: a failed write returns 1, keeps the file and leaves no tmp"
      _write_session '{"prog":"go","language":"go"}'
      # shellcheck disable=SC2329
      mv() { return 1; }
      When call session_set_prog "${DECKRD_LOCAL}/session.json" rust
      The status should equal 1
      The stderr should include "Error: session_set_prog: failed to write"
      The result of function _session_unchanged should be successful
      The value "$(find "${DECKRD_LOCAL}" -name '*.tmp.*')" should be blank
    End

    It "[Normal] T-LIB-SSPR-14: does not write through write_json_file, and other keys keep their values and types"
      _write_session '{"active":null,"prog":"typescript","modules":{"a/b":{"x":1}},"n":5}'
      # shellcheck disable=SC2329
      write_json_file() { return 1; }
      When call session_set_prog "${DECKRD_LOCAL}/session.json" go
      The status should equal 0
      The result of function session_json_sorted should equal '{"active":null,"modules":{"a/b":{"x":1}},"n":5,"prog":"go"}'
    End

    It "[Normal] T-LIB-SSPR-15: a legacy lang is removed while a language key is kept"
      _write_session '{"active":null,"language":"go","lang":"python"}'
      When call session_set_prog "${DECKRD_LOCAL}/session.json" rust
      The status should equal 0
      The result of function session_json_sorted should equal '{"active":null,"language":"go","prog":"rust"}'
    End

    It "[Edge] T-LIB-SSPR-18: a non-string prog counts as absent, so a legacy lang is deleted"
      _write_session '{"prog":5,"lang":"go"}'
      When call session_set_prog "${DECKRD_LOCAL}/session.json" rust
      The status should equal 0
      The result of function session_json_sorted should equal '{"prog":"rust"}'
    End

    It "[Edge] T-LIB-SSPR-19: the alias bash is a legacy programming language"
      _write_session '{"lang":"bash"}'
      When call session_set_prog "${DECKRD_LOCAL}/session.json" shell
      The status should equal 0
      The result of function session_json_sorted should equal '{"prog":"shell"}'
    End

    It "[Edge] T-LIB-SSPR-20: a non-string lang is kept and is not an error"
      _write_session '{"lang":["go"]}'
      When call session_set_prog "${DECKRD_LOCAL}/session.json" go
      The status should equal 0
      The stderr should equal ""
      The result of function session_json_sorted should equal '{"lang":["go"],"prog":"go"}'
    End
  End

  Describe "T-LIB-SSAM: session_set_ai_model"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Normal] T-LIB-SSAM-01: adds ai_model and keeps the other keys"
      _write_session '{"active":null,"prog":"go","modules":{}}'
      When call session_set_ai_model "${DECKRD_LOCAL}/session.json" opus
      The status should equal 0
      The result of function session_json_sorted should equal '{"active":null,"ai_model":"opus","modules":{},"prog":"go"}'
    End

    It "[Normal] T-LIB-SSAM-02: replaces an existing ai_model value"
      _write_session '{"active":"a/b","ai_model":"sonnet","prog":"go"}'
      When call session_set_ai_model "${DECKRD_LOCAL}/session.json" opus
      The status should equal 0
      The result of function session_json_sorted should equal '{"active":"a/b","ai_model":"opus","prog":"go"}'
    End

    Describe "Given: a session.json that is not a JSON object"
      Parameters
        "01" '{"ai_model": ' "invalid JSON"
        "02" '[1,2]' "a JSON array"
        "04" 'null' "JSON null"
        "05" '' "an empty file"
      End

      It "[Error] T-LIB-SSAM-03-$1: $3 returns 1 and keeps the file"
        _write_session "$2"
        When call session_set_ai_model "${DECKRD_LOCAL}/session.json" opus
        The status should equal 1
        The stderr should include "Error: session_set_ai_model"
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "$2"
        The value "$(find "${DECKRD_LOCAL}" -name '*.tmp.*')" should be blank
      End
    End

    It "[Edge] T-LIB-SSAM-07: a missing file is a no-op and is not created"
      When call session_set_ai_model "${DECKRD_LOCAL}/session.json" opus
      The status should equal 0
      The path "${DECKRD_LOCAL}/session.json" should not be exist
    End

    It "[Normal] T-LIB-SSAM-08: does not write through write_json_file, and every other key keeps its value"
      _write_session '{"lang":"go","language":"go","prog":null,"modules":{},"n":5}'
      # shellcheck disable=SC2329
      write_json_file() { return 1; }
      When call session_set_ai_model "${DECKRD_LOCAL}/session.json" opus
      The status should equal 0
      The result of function session_json_sorted should equal '{"ai_model":"opus","lang":"go","language":"go","modules":{},"n":5,"prog":null}'
    End

    It "[Error] T-LIB-SSAM-09: a failed write returns 1, keeps the file and leaves no tmp"
      _write_session '{"ai_model":"sonnet"}'
      # shellcheck disable=SC2329
      mv() { return 1; }
      When call session_set_ai_model "${DECKRD_LOCAL}/session.json" opus
      The status should equal 1
      The stderr should include "Error: session_set_ai_model: failed to write"
      The result of function _session_unchanged should be successful
      The value "$(find "${DECKRD_LOCAL}" -name '*.tmp.*')" should be blank
    End

    It "[Edge] T-LIB-SSAM-10: an empty model is stored as an empty string"
      _write_session '{"ai_model":"opus"}'
      When call session_set_ai_model "${DECKRD_LOCAL}/session.json" ""
      The status should equal 0
      The result of function session_json_sorted should equal '{"ai_model":""}'
    End
  End

  Describe "T-LIB-SSTP: session_stored_prog"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    _write_project() {
      printf '%s' "$1" > "${DECKRD_LOCAL}/.project.json"
    }

    Describe "Given: a settings file that holds a programming language"
      Parameters
        '01' '{"prog":"go"}' 'go'
        '02' '{"prog":"cobol"}' 'cobol'
        '06' '{"prog":"python","language":"go"}' 'python'
      End

      It "[Normal] T-LIB-SSTP-01-$1: $2 prints $3"
        _write_project "$2"
        When call session_stored_prog "${DECKRD_LOCAL}/.project.json"
        The status should equal 0
        The output should equal "$3"
        The stderr should equal ""
      End
    End

    Describe "Given: a settings file with a value that must be left alone"
      It "[Edge] T-LIB-SSTP-05: an array prog counts as absent and does not fail the load"
        _write_project '{"prog":["x"],"language":"go"}'
        When call session_stored_prog "${DECKRD_LOCAL}/.project.json"
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
        The contents of file "${DECKRD_LOCAL}/.project.json" should equal '{"prog":["x"],"language":"go"}'
      End

      It "[Edge] T-LIB-SSTP-08: an object prog counts as absent and does not fail the load"
        _write_project '{"prog":{"name":"rust"},"language":"go"}'
        When call session_stored_prog "${DECKRD_LOCAL}/.project.json"
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
        The contents of file "${DECKRD_LOCAL}/.project.json" should equal '{"prog":{"name":"rust"},"language":"go"}'
      End

      It "[Edge] T-LIB-SSTP-06: the settings file is not rewritten"
        _write_project '{ "prog":"go" }'
        When call session_stored_prog "${DECKRD_LOCAL}/.project.json"
        The output should equal "go"
        The contents of file "${DECKRD_LOCAL}/.project.json" should equal '{ "prog":"go" }'
      End
    End

    Describe "Given: a settings file that holds none"
      It "[Edge] T-LIB-SSTP-12: a numeric prog counts as absent"
        _write_project '{"prog":5}'
        When call session_stored_prog "${DECKRD_LOCAL}/.project.json"
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
        The contents of file "${DECKRD_LOCAL}/.project.json" should equal '{"prog":5}'
      End

      It "[Edge] T-LIB-SSTP-02: a language key is not read, without a warning"
        _write_project '{"language":"go"}'
        When call session_stored_prog "${DECKRD_LOCAL}/.project.json"
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
        The contents of file "${DECKRD_LOCAL}/.project.json" should equal '{"language":"go"}'
      End

      It "[Edge] T-LIB-SSTP-03: a missing file prints nothing"
        When call session_stored_prog "${DECKRD_LOCAL}/.project.json"
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
        The path "${DECKRD_LOCAL}/.project.json" should not be exist
      End

      It "[Edge] T-LIB-SSTP-04: invalid JSON prints nothing"
        _write_project '{"prog":'
        When call session_stored_prog "${DECKRD_LOCAL}/.project.json"
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
      End

      It "[Error] T-LIB-SSTP-07: a failing kv_load means the file is not read another way"
        _write_project '{"prog":"go"}'
        kv_load() { return 1; }
        When call session_stored_prog "${DECKRD_LOCAL}/.project.json"
        The status should equal 0
        The output should equal ""
      End
    End

    Describe "Given: a prog that decodes to empty"
      Parameters
        '01' '{"prog":"\n"}'
        '02' '{"prog":"\r","language":"go"}'
        '03' '{"prog":"\u0000","language":"go"}'
      End

      It "[Edge] T-LIB-SSTP-11-$1: content '$2' prints nothing and succeeds"
        _write_project "$2"
        When call session_stored_prog "${DECKRD_LOCAL}/.project.json"
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
      End
    End
  End


  Describe "session functions on a sandboxed session.json"
    Before "_setup_session_sandbox"
    After "teardown_deckrd_tmpdir"

    _setup_session_sandbox() {
      setup_deckrd_tmpdir
      _SESSION_PATH="${DECKRD_LOCAL}/session.json"
    }

    # The module entry that the session functions create, in the key order they write it
    _new_module_entry() {
      printf '{"current_step":"module","completed":["module"],"documents":{},"test_scope":"%s"}' "$1"
    }

    Describe "T-LIB-SHAS: session_has_module"
      It "[Normal] T-LIB-SHAS-01: a registered module returns 0 with no output and keeps the file"
        _write_session '{"modules":{"ns/a":{"current_step":"req"}}}'
        When call session_has_module "$_SESSION_PATH" ns/a
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
        The result of function _session_unchanged should be successful
      End

      It "[Normal] T-LIB-SHAS-02: an unregistered module returns 1 with no output and keeps the file"
        _write_session '{"modules":{"ns/a":{"current_step":"req"}}}'
        When call session_has_module "$_SESSION_PATH" ns/c
        The status should equal 1
        The output should equal ""
        The stderr should equal ""
        The result of function _session_unchanged should be successful
      End
    End

    Describe "T-LIB-SMWE: _session_modules_with_entry"
      _fresh_modules="{\"ns/mod\":$(_new_module_entry MOD)}"
      _entry_for_ns_mod() { _session_modules_with_entry "$_SESSION_PATH" ns/mod MOD; }

      It "[Edge] T-LIB-SMWE-01: a missing file counts as an empty modules object and is not created"
        When call _entry_for_ns_mod
        The status should equal 0
        The output should equal "$_fresh_modules"
        The stderr should equal ""
        The path "$_SESSION_PATH" should not be exist
      End

      It "[Edge] T-LIB-SMWE-02: a missing modules key counts as an empty modules object"
        _write_session '{"active":"ns/a"}'
        When call _entry_for_ns_mod
        The status should equal 0
        The output should equal "$_fresh_modules"
        The stderr should equal ""
        The result of function _session_unchanged should be successful
      End

      It "[Edge] T-LIB-SMWE-03: a null modules counts as an empty modules object"
        _write_session '{"modules":null}'
        When call _entry_for_ns_mod
        The status should equal 0
        The output should equal "$_fresh_modules"
        The stderr should equal ""
        The result of function _session_unchanged should be successful
      End
    End

    Describe "T-LIB-SSMO: session_save_module"
      _new_entry="$(_new_module_entry MM | jq -cS .)"
      _save_my_mod() { session_save_module "$_SESSION_PATH" my-ns/my-mod MM "${1-}" 2026-01-02T03:04:05Z; }

      It "[Normal] T-LIB-SSMO-01: a missing file is created with the new module entry and timestamps"
        When call _save_my_mod
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
        The result of function session_json_sorted should equal "{\"active\":\"my-ns/my-mod\",\"created_at\":\"2026-01-02T03:04:05Z\",\"modules\":{\"my-ns/my-mod\":${_new_entry}},\"updated_at\":\"2026-01-02T03:04:05Z\"}"
      End

      It "[Normal] T-LIB-SSMO-02: an existing file is merged, keeping other keys and module entries"
        _write_session '{"lang":"python","ai_model":"opus","modules":{"old/mod":{"current_step":"req"}},"created_at":"2026-01-01T00:00:00Z"}'
        When call _save_my_mod
        The status should equal 0
        The result of function session_json_sorted should equal "{\"active\":\"my-ns/my-mod\",\"ai_model\":\"opus\",\"created_at\":\"2026-01-01T00:00:00Z\",\"lang\":\"python\",\"modules\":{\"my-ns/my-mod\":${_new_entry},\"old/mod\":{\"current_step\":\"req\"}},\"updated_at\":\"2026-01-02T03:04:05Z\"}"
      End

      It "[Normal] T-LIB-SSMO-03: a given prog replaces the legacy lang in one kv_save call"
        _write_session '{"lang":"python","modules":{}}'
        eval "_orig_$(declare -f kv_save)"
        # shellcheck disable=SC2329
        kv_save() {
          echo call >>"${DECKRD_LOCAL}/save.log"
          _orig_kv_save "$@"
        }
        When call _save_my_mod go
        The status should equal 0
        The result of function session_json_sorted should equal "{\"active\":\"my-ns/my-mod\",\"modules\":{\"my-ns/my-mod\":${_new_entry}},\"prog\":\"go\",\"updated_at\":\"2026-01-02T03:04:05Z\"}"
        The contents of file "${DECKRD_LOCAL}/save.log" should equal "call"
      End
    End

    Describe "T-LIB-SACT: session_set_active"
      It "[Normal] T-LIB-SACT-01: sets active and updated_at only, keeping every module entry and other key"
        _write_session '{"active":"ns/a","lang":"python","modules":{"ns/a":{"current_step":"req"},"ns/b":{"current_step":"spec"}},"created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}'
        When call session_set_active "$_SESSION_PATH" ns/b 2026-01-02T03:04:05Z
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
        The result of function session_json_sorted should equal '{"active":"ns/b","created_at":"2026-01-01T00:00:00Z","lang":"python","modules":{"ns/a":{"current_step":"req"},"ns/b":{"current_step":"spec"}},"updated_at":"2026-01-02T03:04:05Z"}'
      End
    End

    Describe "T-LIB-SCRE: session_create"
      _created_iso() { session_query '.created_at == .updated_at and (.created_at | test("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$"))'; }
      _without_timestamps() { jq -cS 'del(.created_at, .updated_at)' "$_SESSION_PATH"; }

      It "[Normal] T-LIB-SCRE-01: creates a new session.json without lang"
        When call session_create "$_SESSION_PATH" typescript sonnet
        The status should equal 0
        The stderr should include "Session created: ${_SESSION_PATH}"
        The result of function _without_timestamps should equal '{"active":null,"ai_model":"sonnet","modules":{},"prog":"typescript"}'
        The result of function _created_iso should equal "true"
      End

      It "[Normal] T-LIB-SCRE-02: a given lang is written to the new file"
        When call session_create "$_SESSION_PATH" go opus ja
        The status should equal 0
        The stderr should include "Session created: ${_SESSION_PATH}"
        The result of function _without_timestamps should equal '{"active":null,"ai_model":"opus","lang":"ja","modules":{},"prog":"go"}'
      End

      _timestamps() { jq -r '"\(.created_at) \(.updated_at)"' "$_SESSION_PATH" | tr -d '\r'; }

      It "[Normal] T-LIB-SCRE-03: created_at and updated_at are the value of utc_timestamp"
        utc_timestamp() { echo "2000-01-02T03:04:05Z"; }
        When call session_create "$_SESSION_PATH" go sonnet
        The status should equal 0
        The stderr should include "Session created: ${_SESSION_PATH}"
        The result of function _timestamps should equal "2000-01-02T03:04:05Z 2000-01-02T03:04:05Z"
      End
    End

    Describe "T-LIB-SPRE: session_preserve"
      _preserve_fixture='{"active":"core/auth","prog":"go","lang":"en","ai_model":"opus","modules":{},"extra":1,"created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}'
      _preserve() { session_preserve "$_SESSION_PATH" "$@"; }

      It "[Normal] T-LIB-SPRE-01: with no option the file is kept byte for byte"
        _write_session "$_preserve_fixture"
        When call _preserve
        The status should equal 0
        The stderr should include "Session preserved: ${_SESSION_PATH}"
        The result of function _session_unchanged should be successful
      End

      It "[Normal] T-LIB-SPRE-02: only ai_model given changes only ai_model"
        _write_session "$_preserve_fixture"
        When call _preserve ai_model=sonnet
        The status should equal 0
        The stderr should include "Session preserved: ${_SESSION_PATH}"
        The result of function session_json_sorted should equal '{"active":"core/auth","ai_model":"sonnet","created_at":"2026-01-01T00:00:00Z","extra":1,"lang":"en","modules":{},"prog":"go","updated_at":"2026-01-01T00:00:00Z"}'
      End

      It "[Normal] T-LIB-SPRE-03: an old-format file is migrated and every given option is written"
        _write_session '{"active":"core/auth","lang":"typescript","ai_model":"sonnet","modules":{},"created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}'
        When call _preserve prog=go ai_model=opus lang=ja
        The status should equal 0
        The stderr should include "migrated programming language from 'lang' to 'prog'"
        The stderr should include "Session preserved: ${_SESSION_PATH}"
        The result of function session_json_sorted should equal '{"active":"core/auth","ai_model":"opus","created_at":"2026-01-01T00:00:00Z","lang":"ja","modules":{},"prog":"go","updated_at":"2026-01-01T00:00:00Z"}'
      End
    End

    Describe "T-LIB-SAMD: session_active_module"
      It "[Normal] T-LIB-SAMD-01: prints the active module"
        _write_session '{"active":"ns/mod"}'
        When call session_active_module "$_SESSION_PATH"
        The status should equal 0
        The output should equal "ns/mod"
        The stderr should equal ""
      End

      It "[Error] T-LIB-SAMD-02: a broken session returns 1 with no output and keeps the file"
        _write_session '{'
        When call session_active_module "$_SESSION_PATH"
        The status should equal 1
        The output should equal ""
        The stderr should include "Error:"
        The result of function _session_unchanged should be successful
      End

      It "[Edge] T-LIB-SAMD-03: a 0-byte session has no active module and stays 0 bytes"
        _write_session ''
        When call session_active_module "$_SESSION_PATH"
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
        The result of function _session_unchanged should be successful
      End
    End

    Describe "T-LIB-SBDP: session_bdd_path"
      It "[Normal] T-LIB-SBDP-01: prints a string path recorded in bdd_coder"
        _write_session '{"bdd_coder":{"tasklist":"temp/tasklist/ns/mod/T-01.tasklist.md"}}'
        When call session_bdd_path "$_SESSION_PATH" tasklist
        The status should equal 0
        The output should equal "temp/tasklist/ns/mod/T-01.tasklist.md"
        The stderr should equal ""
      End
    End

    Describe "T-LIB-SDBD: session_delete_bdd"
      It "[Normal] T-LIB-SDBD-01: deletes only the bdd_coder entry"
        _write_session '{"active":"ns/mod","bdd_coder":{"tasklist":"t"}}'
        When call session_delete_bdd "$_SESSION_PATH"
        The status should equal 0
        The result of function session_json_sorted should equal '{"active":"ns/mod"}'
      End
    End

    Describe "T-LIB-SBDE: session_bdd_entry"
      It "[Normal] T-LIB-SBDE-01: prints the bdd_coder entry as JSON text"
        _write_session '{"active":"ns/mod","bdd_coder":{"tasklist":"t"}}'
        When call session_bdd_entry "$_SESSION_PATH"
        The status should equal 0
        The output should equal '{"tasklist":"t"}'
        The stderr should equal ""
      End
    End

    Describe "T-LIB-SDEF: session_default_file"
      _default_with() {
        local SESSION_FILE DECKRD_LOCAL_DATA="${DECKRD_TMPDIR}/local"
        unset SESSION_FILE
        [[ -z ${1-} ]] || SESSION_FILE="$1"
        session_default_file && printf '%s\n' "$SESSION_FILE"
      }

      It "[Normal] T-LIB-SDEF-01: an unset SESSION_FILE gets session.json under DECKRD_LOCAL_DATA"
        When call _default_with
        The status should equal 0
        The output should equal "${DECKRD_TMPDIR}/local/session.json"
        The stderr should equal ""
      End

      It "[Normal] T-LIB-SDEF-02: a preset SESSION_FILE wins"
        When call _default_with "${DECKRD_TMPDIR}/custom.json"
        The status should equal 0
        The output should equal "${DECKRD_TMPDIR}/custom.json"
      End
    End
  End

  Describe "T-LIB-SDFO: the SESSION_FILE default"
    _default_definitions() {
      (cd "${DECKRD_LIB_DIR}/.." && grep -rF --include='*.sh' --exclude-dir=__tests__ -o '${SESSION_FILE:-' .)
    }

    It "[Normal] T-LIB-SDFO-01: the default expansion appears only in libs/session.lib.sh"
      When call _default_definitions
      The status should equal 0
      The output should equal './libs/session.lib.sh:${SESSION_FILE:-'
    End
  End
End
