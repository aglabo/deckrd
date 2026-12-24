#!/usr/bin/env bash
# session.spec.sh - ShellSpec tests for session.sh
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

Describe "session.sh"

  Describe "T-LIB-SINI: session_init"
    Describe "Given: a schema is registered"
      Before "declare -gA BUF=()"

      Describe "When: session_init is called"
        It "Then: [Normal] T-LIB-SINI-01: the schema is registered in SESSION_SCHEMA"
          session_init BUF "$SESSION_SCHEMA_TEST"
          When call test -n "${SESSION_SCHEMA[BUF]}"
          The status should equal 0
        End

        It "Then: [Normal] T-LIB-SINI-02: the default value false of active is set"
          session_init BUF "$SESSION_SCHEMA_TEST"
          When call session_get BUF "active"
          The status should equal 0
          The output should equal "false"
        End

        It "Then: [Normal] T-LIB-SINI-03: the default value sonnet of ai_model is set"
          session_init BUF "$SESSION_SCHEMA_TEST"
          When call session_get BUF "ai_model"
          The status should equal 0
          The output should equal "sonnet"
        End

        It "Then: [Normal] T-LIB-SINI-04: the default value en of lang is set"
          session_init BUF "$SESSION_SCHEMA_TEST"
          When call session_get BUF "lang"
          The status should equal 0
          The output should equal "en"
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
      It "Then: [Normal] T-LIB-SGS-03: can set a value for a new key"
        session_set BUF "ai_model" "claude-3-5"
        When call session_get BUF "ai_model"
        The status should equal 0
        The output should equal "claude-3-5"
      End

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
    Describe "Given: a buffer with no schema registered"
      Before "declare -gA UNREGISTERED=()"

      Describe "When: session_load is called"
        It "Then: [Error] T-LIB-SLOAD-01: returns exit 1 and prints Error: to stderr"
          When call session_load "/tmp/any.json" UNREGISTERED
          The status should equal 1
          The stderr should include "Error:"
        End
      End
    End

    Describe "Given: the session file does not exist"
      Before "declare -gA BUF=(); session_init BUF \"$SESSION_SCHEMA_TEST\""

      Describe "When: session_load is called"
        It "Then: [Normal] T-LIB-SLOAD-02: returns exit 0 and initializes with defaults"
          When call session_load "/tmp/nonexistent_session_$$" BUF
          The status should equal 0
        End

        It "Then: [Normal] T-LIB-SLOAD-03: active becomes the default value false"
          session_load "/tmp/nonexistent_session_$$" BUF
          When call session_get BUF "active"
          The output should equal "false"
        End

        It "Then: [Normal] T-LIB-SLOAD-04: ai_model becomes the default value sonnet"
          session_load "/tmp/nonexistent_session_$$" BUF
          When call session_get BUF "ai_model"
          The output should equal "sonnet"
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
          session_load "${DECKRD_LOCAL}/session" BUF
          When call session_get BUF "active"
          The status should equal 0
          The output should equal "my-project"
        End

        It "Then: [Normal] T-LIB-SLOAD-06: the ai_model key is loaded"
          printf '{"active":"my-project","ai_model":"opus","lang":"ja"}' \
            > "${DECKRD_LOCAL}/session.kv"
          session_load "${DECKRD_LOCAL}/session" BUF
          When call session_get BUF "ai_model"
          The status should equal 0
          The output should equal "opus"
        End

        It "Then: [Normal] T-LIB-SLOAD-07: the lang key is loaded"
          printf '{"active":"my-project","ai_model":"opus","lang":"ja"}' \
            > "${DECKRD_LOCAL}/session.kv"
          session_load "${DECKRD_LOCAL}/session" BUF
          When call session_get BUF "lang"
          The status should equal 0
          The output should equal "ja"
        End

        It "Then: [Normal] T-LIB-SLOAD-08: a key absent from the JSON becomes its default value"
          printf '{"active":"only-active"}' \
            > "${DECKRD_LOCAL}/session.kv"
          session_load "${DECKRD_LOCAL}/session" BUF
          When call session_get BUF "ai_model"
          The status should equal 0
          The output should equal "sonnet"
        End
      End

      _load_then_get_active() { session_load "$1" BUF && session_get BUF "active"; }

      Describe "When: session_load is called with a .json-extension path"
        It "Then: [Normal] T-LIB-SLOAD-10: the sibling .kv store is read and the .json file is ignored"
          printf '{"active":"from-kv"}' > "${DECKRD_LOCAL}/session.kv"
          printf '{"active":"from-json"}' > "${DECKRD_LOCAL}/session.json"
          session_load "${DECKRD_LOCAL}/session.json" BUF
          When call session_get BUF "active"
          The status should equal 0
          The output should equal "from-kv"
        End

        It "Then: [Edge] T-LIB-SLOAD-11: a .json file without a .kv store is not read and the defaults stay"
          printf '{"active":"from-json"}' > "${DECKRD_LOCAL}/session.json"
          When call _load_then_get_active "${DECKRD_LOCAL}/session.json"
          The status should equal 0
          The output should equal "false"
        End
      End
    End

    Describe "Given: a 0-byte session file"
      Before "setup_deckrd_tmpdir; declare -gA BUF=(); session_init BUF \"$SESSION_SCHEMA_TEST\"; session_set BUF ai_model opus"
      After "teardown_deckrd_tmpdir"

      _get_empty_ai_model() { session_get BUF "ai_model"; }

      It "Then: [Error] T-LIB-SLOAD-09: loading returns 1 and keeps the current value"
        : >"${DECKRD_LOCAL}/session.kv"
        When call session_load "${DECKRD_LOCAL}/session" BUF
        The status should equal 1
        The stderr should equal "Error: kv_load: no JSON content in file '${DECKRD_LOCAL}/session.kv'"
        The result of function _get_empty_ai_model should equal "opus"
      End
    End
  End

  Describe "T-LIB-SSAVE: session_save"
    Describe "Given: data is set in BUF"
      Before "setup_deckrd_tmpdir; declare -gA BUF=(); session_init BUF \"$SESSION_SCHEMA_TEST\""
      After "teardown_deckrd_tmpdir"

      _kv_exists_json_absent() { [[ -f "$1/session.kv" && ! -e "$1/session.json" ]]; }

      Describe "When: session_save is called"
        It "Then: [Normal] T-LIB-SSAVE-01: the file is created"
          session_set BUF "active" "testproj"
          session_save "${DECKRD_LOCAL}/session" BUF
          When call test -f "${DECKRD_LOCAL}/session.kv"
          The status should equal 0
        End

        It "Then: [Normal] T-LIB-SSAVE-02: the directory is created automatically"
          session_set BUF "active" "testproj"
          session_save "${DECKRD_LOCAL}/nested/dir/session" BUF
          When call test -f "${DECKRD_LOCAL}/nested/dir/session.kv"
          The status should equal 0
        End

        It "Then: [Normal] T-LIB-SSAVE-04: a .json-extension path creates the .kv store and no .json file"
          session_set BUF "active" "testproj"
          session_save "${DECKRD_LOCAL}/session.json" BUF
          When call _kv_exists_json_absent "${DECKRD_LOCAL}"
          The status should equal 0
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
          It "[Normal] T-LIB-SMIG-01: lang=typescript moves to prog=typescript and lang is removed"
            printf '{"lang":"typescript"}' > "${DECKRD_LOCAL}/session.json"
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The result of function session_json_sorted should equal '{"prog":"typescript"}'
          End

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
            printf '{"lang":"typescript","prog":"go"}' > "${DECKRD_LOCAL}/session.json"
            before="$(cat "${DECKRD_LOCAL}/session.json")"
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The stderr should equal ""
            The contents of file "${DECKRD_LOCAL}/session.json" should equal "$before"
          End

          It "[Normal] T-LIB-SMIG-05: does not change anything when there is no lang key"
            printf '{"active":"deckrd/core"}' > "${DECKRD_LOCAL}/session.json"
            before="$(cat "${DECKRD_LOCAL}/session.json")"
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The stderr should equal ""
            The contents of file "${DECKRD_LOCAL}/session.json" should equal "$before"
          End

          It "[Normal] T-LIB-SMIG-06: does not change anything when lang is the document language code ja"
            printf '{"lang":"ja"}' > "${DECKRD_LOCAL}/session.json"
            before="$(cat "${DECKRD_LOCAL}/session.json")"
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The stderr should equal ""
            The contents of file "${DECKRD_LOCAL}/session.json" should equal "$before"
          End

          It "[Normal] T-LIB-SMIG-07: does not change anything when lang is the special value system"
            printf '{"lang":"system"}' > "${DECKRD_LOCAL}/session.json"
            before="$(cat "${DECKRD_LOCAL}/session.json")"
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The stderr should equal ""
            The contents of file "${DECKRD_LOCAL}/session.json" should equal "$before"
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

          It "[Error] T-LIB-SMIG-10: a JSON array (not an object) returns 1 and leaves the file unchanged"
            printf '["typescript"]' > "${DECKRD_LOCAL}/session.json"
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

          It "[Edge] T-LIB-SMIG-12: does not change anything when lang is an empty string"
            printf '{"lang":""}' > "${DECKRD_LOCAL}/session.json"
            before="$(cat "${DECKRD_LOCAL}/session.json")"
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The stderr should equal ""
            The contents of file "${DECKRD_LOCAL}/session.json" should equal "$before"
          End

          It "[Edge] T-LIB-SMIG-13: typescripts, a prefix-only match, is not changed"
            printf '{"lang":"typescripts"}' > "${DECKRD_LOCAL}/session.json"
            before="$(cat "${DECKRD_LOCAL}/session.json")"
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 0
            The stderr should equal ""
            The contents of file "${DECKRD_LOCAL}/session.json" should equal "$before"
          End

          It "[Edge] T-LIB-SMIG-14: a 0-byte file returns 1 and stays 0 bytes"
            : > "${DECKRD_LOCAL}/session.json"
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The stderr should include "Error"
            The file "${DECKRD_LOCAL}/session.json" should be empty file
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

          It "[Error] T-LIB-SMIG-19: when jq_read of the migration filter fails, returns 1 with an error line, the content is unchanged and no tmp remains"
            printf '{"lang":"go"}' > "${DECKRD_LOCAL}/session.json"
            # Fail only the migration filter; session_lang_migration_needed still needs the real jq
            # shellcheck disable=SC2329
            jq_read() {
              local arg
              for arg in "$@"; do
                [[ "$arg" == '(. + {prog: .lang}) | del(.lang)' ]] && return 1
              done
              (
                set -o pipefail
                "${jqexe:-jq}" "$@" | tr -d '\r'
              )
            }
            When call session_migrate_lang_to_prog "${DECKRD_LOCAL}/session.json"
            The status should equal 1
            The stderr should equal "Error: session_migrate_lang_to_prog: failed to write: ${DECKRD_LOCAL}/session.json"
            The contents of file "${DECKRD_LOCAL}/session.json" should equal '{"lang":"go"}'
            The result of function session_dir_entries should equal "session.json"
          End
        End
      End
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

    It "[Error] T-LIB-SLMN-11: an empty path returns 2"
      When call session_lang_migration_needed ""
      The status should equal 2
      The stderr should include "Error:"
    End
  End

  Describe "T-LIB-SSPR: session_set_prog"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Normal] T-LIB-SSPR-01: sets prog and keeps the other keys"
      printf '{"active":null,"prog":"typescript","modules":{}}' > "${DECKRD_LOCAL}/session.json"
      When call session_set_prog "${DECKRD_LOCAL}/session.json" go
      The status should equal 0
      The result of function session_json_sorted should equal '{"active":null,"modules":{},"prog":"go"}'
    End

    It "[Edge] T-LIB-SSPR-02: a missing file is a no-op and is not created"
      When call session_set_prog "${DECKRD_LOCAL}/session.json" go
      The status should equal 0
      The path "${DECKRD_LOCAL}/session.json" should not be exist
    End

    It "[Error] T-LIB-SSPR-03: a write failure returns 1 and keeps the file"
      printf '{"prog":"typescript"}' > "${DECKRD_LOCAL}/session.json"
      write_json_file() { return 1; }
      When call session_set_prog "${DECKRD_LOCAL}/session.json" go
      The status should equal 1
      The stderr should include "Error: session_set_prog"
      The result of function session_json_sorted should equal '{"prog":"typescript"}'
    End

    It "[Edge] T-LIB-SSPR-04: an empty language is stored as an empty string"
      printf '{"prog":"go"}' > "${DECKRD_LOCAL}/session.json"
      When call session_set_prog "${DECKRD_LOCAL}/session.json" ""
      The status should equal 0
      The result of function session_json_sorted should equal '{"prog":""}'
    End

    It "[Edge] T-LIB-SSPR-05: whitespace around the language is stored as given"
      printf '{}' > "${DECKRD_LOCAL}/session.json"
      When call session_set_prog "${DECKRD_LOCAL}/session.json" " go "
      The status should equal 0
      The result of function session_json_sorted should equal '{"prog":" go "}'
    End

    It "[Edge] T-LIB-SSPR-06: an empty path is a no-op"
      When call session_set_prog "" go
      The status should equal 0
    End

    It "[Error] T-LIB-SSPR-07: invalid JSON returns 1 and keeps the file"
      printf '{"prog":' > "${DECKRD_LOCAL}/session.json"
      When call session_set_prog "${DECKRD_LOCAL}/session.json" go
      The status should equal 1
      The stderr should include "Error: session_set_prog"
      The contents of file "${DECKRD_LOCAL}/session.json" should equal '{"prog":'
    End

    It "[Normal] T-LIB-SSPR-08: an old language key is deleted and the given value wins"
      printf '{"active":null,"language":"go"}' > "${DECKRD_LOCAL}/session.json"
      When call session_set_prog "${DECKRD_LOCAL}/session.json" rust
      The status should equal 0
      The result of function session_json_sorted should equal '{"active":null,"prog":"rust"}'
    End

    It "[Edge] T-LIB-SSPR-09: a null prog counts as absent, so a legacy lang python is deleted"
      printf '{"prog":null,"lang":"python"}' > "${DECKRD_LOCAL}/session.json"
      When call session_set_prog "${DECKRD_LOCAL}/session.json" go
      The status should equal 0
      The result of function session_json_sorted should equal '{"prog":"go"}'
    End

    It "[Edge] T-LIB-SSPR-10: an empty prog counts as absent, so a legacy lang python is deleted"
      printf '{"prog":"","lang":"python"}' > "${DECKRD_LOCAL}/session.json"
      When call session_set_prog "${DECKRD_LOCAL}/session.json" go
      The status should equal 0
      The result of function session_json_sorted should equal '{"prog":"go"}'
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
  End

  Describe "T-LIB-SSAM: session_set_ai_model"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Normal] T-LIB-SSAM-01: adds ai_model and keeps the other keys"
      printf '{"active":null,"prog":"go","modules":{}}' > "${DECKRD_LOCAL}/session.json"
      When call session_set_ai_model "${DECKRD_LOCAL}/session.json" opus
      The status should equal 0
      The result of function session_json_sorted should equal '{"active":null,"ai_model":"opus","modules":{},"prog":"go"}'
    End

    It "[Normal] T-LIB-SSAM-02: replaces an existing ai_model value"
      printf '{"active":"a/b","ai_model":"sonnet","prog":"go"}' > "${DECKRD_LOCAL}/session.json"
      When call session_set_ai_model "${DECKRD_LOCAL}/session.json" opus
      The status should equal 0
      The result of function session_json_sorted should equal '{"active":"a/b","ai_model":"opus","prog":"go"}'
    End

    Describe "Given: a session.json that is not a JSON object"
      Parameters
        "01" '{"ai_model": ' "invalid JSON"
        "02" '[1,2]' "a JSON array"
        "03" '"abc"' "a JSON string"
        "04" 'null' "JSON null"
      End

      It "[Error] T-LIB-SSAM-03-$1: $3 returns 1 and keeps the file"
        printf '%s' "$2" > "${DECKRD_LOCAL}/session.json"
        When call session_set_ai_model "${DECKRD_LOCAL}/session.json" opus
        The status should equal 1
        The stderr should include "Error: session_set_ai_model"
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "$2"
      End
    End

    It "[Edge] T-LIB-SSAM-07: a missing file is a no-op and is not created"
      When call session_set_ai_model "${DECKRD_LOCAL}/session.json" opus
      The status should equal 0
      The path "${DECKRD_LOCAL}/session.json" should not be exist
    End
  End

  Describe "T-LIB-SMLP: session_migrate_language_to_prog"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    _write_session() {
      printf '%s' "$1" > "${DECKRD_LOCAL}/session.json"
    }

    It "[Normal] T-LIB-SMLP-01: language becomes prog, other keys are kept"
      _write_session '{"active":"a/b","lang":"ja","language":"go"}'
      When call session_migrate_language_to_prog "${DECKRD_LOCAL}/session.json"
      The status should equal 0
      The result of function session_json_sorted should equal '{"active":"a/b","lang":"ja","prog":"go"}'
    End

    It "[Edge] T-LIB-SMLP-02: an existing prog wins and even an unsupported language is deleted without a warning"
      _write_session '{"prog":"rust","language":"ja"}'
      When call session_migrate_language_to_prog "${DECKRD_LOCAL}/session.json"
      The status should equal 0
      The stderr should equal ""
      The result of function session_json_sorted should equal '{"prog":"rust"}'
    End

    It "[Edge] T-LIB-SMLP-03: a file without language is left as it is"
      _write_session '{"prog":"go"}'
      When call session_migrate_language_to_prog "${DECKRD_LOCAL}/session.json"
      The status should equal 0
      The contents of file "${DECKRD_LOCAL}/session.json" should equal '{"prog":"go"}'
    End

    It "[Edge] T-LIB-SMLP-04: a missing file is a no-op and is not created"
      When call session_migrate_language_to_prog "${DECKRD_LOCAL}/session.json"
      The status should equal 0
      The path "${DECKRD_LOCAL}/session.json" should not be exist
    End

    It "[Error] T-LIB-SMLP-05: a file that is not a JSON object returns 1 and is kept"
      _write_session '[1]'
      When call session_migrate_language_to_prog "${DECKRD_LOCAL}/session.json"
      The status should equal 1
      The stderr should include "Error: session_migrate_language_to_prog"
      The contents of file "${DECKRD_LOCAL}/session.json" should equal '[1]'
    End

    It "[Error] T-LIB-SMLP-06: a write failure returns 1 and keeps the file"
      _write_session '{"language":"go"}'
      write_json_file() { return 1; }
      When call session_migrate_language_to_prog "${DECKRD_LOCAL}/session.json"
      The status should equal 1
      The stderr should include "Error: session_migrate_language_to_prog: failed to write"
      The contents of file "${DECKRD_LOCAL}/session.json" should equal '{"language":"go"}'
    End

    # A language that is not a non-empty string is dropped without becoming prog
    It "[Edge] T-LIB-SMLP-07: a null language is deleted and does not become prog"
      _write_session '{"active":null,"language":null}'
      When call session_migrate_language_to_prog "${DECKRD_LOCAL}/session.json"
      The status should equal 0
      The result of function session_json_sorted should equal '{"active":null}'
    End

    It "[Edge] T-LIB-SMLP-08: an empty language is deleted and does not become prog"
      _write_session '{"active":null,"language":""}'
      When call session_migrate_language_to_prog "${DECKRD_LOCAL}/session.json"
      The status should equal 0
      The result of function session_json_sorted should equal '{"active":null}'
    End

    It "[Edge] T-LIB-SMLP-09: a non-string language is deleted and does not become prog"
      _write_session '{"active":null,"language":5}'
      When call session_migrate_language_to_prog "${DECKRD_LOCAL}/session.json"
      The status should equal 0
      The result of function session_json_sorted should equal '{"active":null}'
    End

    It "[Edge] T-LIB-SMLP-10: a null prog counts as absent, so language becomes prog"
      _write_session '{"prog":null,"language":"go"}'
      When call session_migrate_language_to_prog "${DECKRD_LOCAL}/session.json"
      The status should equal 0
      The result of function session_json_sorted should equal '{"prog":"go"}'
    End

    It "[Edge] T-LIB-SMLP-11: an empty prog counts as absent, so language becomes prog"
      _write_session '{"prog":"","language":"go"}'
      When call session_migrate_language_to_prog "${DECKRD_LOCAL}/session.json"
      The status should equal 0
      The result of function session_json_sorted should equal '{"prog":"go"}'
    End

    It "[Normal] T-LIB-SMLP-12: the alias bash becomes prog shell"
      _write_session '{"active":null,"language":"bash"}'
      When call session_migrate_language_to_prog "${DECKRD_LOCAL}/session.json"
      The status should equal 0
      The result of function session_json_sorted should equal '{"active":null,"prog":"shell"}'
    End

    It "[Error] T-LIB-SMLP-13: an unsupported language leaves the file byte-identical and warns once"
      _write_session '{ "active":null,  "language":"ja" }'
      When call session_migrate_language_to_prog "${DECKRD_LOCAL}/session.json"
      The status should equal 0
      The stderr should equal "Warning: unsupported language 'ja' in ${DECKRD_LOCAL}/session.json is not carried over to prog"
      The contents of file "${DECKRD_LOCAL}/session.json" should equal '{ "active":null,  "language":"ja" }'
    End
  End

End
